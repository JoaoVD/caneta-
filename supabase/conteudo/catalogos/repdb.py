import argparse
import csv
import hashlib
import json
import re
from collections import defaultdict, deque
from pathlib import Path
from urllib.parse import urlsplit

from sql_catalogo import gravar_novo, lista, texto

COTAS = {"casa_sem_equipamento": 30, "casa_com_equipamento": 35, "academia": 35}
LOCAIS = set(COTAS)
NIVEIS = {"iniciante", "intermediario", "60_mais"}
LIMITES = {"joelho", "lombar", "ombro"}
GRUPOS = {"empurrar", "puxar", "pernas", "quadril", "tronco", "panturrilha"}
CODIGO = re.compile(r"[a-z0-9]+(?:-[a-z0-9]+)*\Z")
IMAGEM = re.compile(r"images/flat/[a-z0-9-]+\.webp\Z")
CASA = {"dumbbell", "resistance_band", "loop_band"}
APOIO_ESPECIALIZADO = re.compile(
    r"\b(?:bench|cable|machine|pull[- ]up bar|dip bars?|dip station|stability ball|"
    r"suspension trainer|power rack|parallettes|rings|plyo box|captain.s chair|elevated surface)\b", re.IGNORECASE,
)
FORA_DO_LOTE = re.compile(
    r"\b(?:neck|chin tuck|throw|slam|swing|jump|hop|turkish get[- ]?up)\b", re.IGNORECASE,
)
ORIGEM = ("fonte", "id", "nome_origem", "imagens_origem", "local_proposto", "nivel_origem")
EDITORIAL = ("nome_pt_br", "descricao_pt_br", "grupo", "locais", "niveis", "contraindicacoes",
             "series", "repeticoes", "descanso_s", "alternativa_codigo", "ilustracao_url")


def categoria(item):
    equipamento = item.get("equipment")
    nome = item.get("name_en", "")
    if FORA_DO_LOTE.search(nome):
        return None
    uso = " ".join((nome, item["id"].replace("-", " "), *item.get("instructions_en", ())))
    if APOIO_ESPECIALIZADO.search(uso):
        return "academia"
    if not equipamento:
        return "casa_sem_equipamento" if item.get("is_bodyweight") else None
    return "casa_com_equipamento" if equipamento in CASA else "academia"


def imagens(item):
    plano = item.get("images", {}).get("flat", {})
    return tuple(plano[chave] for chave in ("main", "start", "peak")
                 if isinstance(plano.get(chave), str) and IMAGEM.fullmatch(plano[chave]))


def selecionar(exercicios):
    itens = defaultdict(list)
    vistos = set()
    for item in exercicios:
        identificador = item.get("id", "")
        if not CODIGO.fullmatch(identificador) or identificador in vistos:
            raise ValueError("A fonte contém identificador duplicado ou inválido.")
        vistos.add(identificador)
        local = categoria(item)
        if (local and item.get("category") == "strength" and
                item.get("difficulty") in {"beginner", "intermediate"} and imagens(item)):
            itens[local].append(item)

    resultado = []
    for local, cota in COTAS.items():
        if len(itens[local]) < cota:
            raise ValueError(f"A fonte não preenche a cota de {local}.")
        grupos = defaultdict(deque)
        for item in sorted(itens[local], key=lambda a: (a["difficulty"] != "beginner", a["id"])):
            grupos[item.get("body_part", "outros")].append(item)
        ordenados = sorted(grupos)
        for _ in range(cota):
            grupo = ordenados.pop(0)
            item = grupos[grupo].popleft()
            if grupos[grupo]:
                ordenados.append(grupo)
            resultado.append({
                "fonte": "RepDB Free Tier",
                "id": item["id"],
                "nome_origem": item.get("name_en", ""),
                "imagens_origem": "|".join(imagens(item)),
                "local_proposto": local,
                "nivel_origem": item["difficulty"],
                **dict.fromkeys(EDITORIAL, ""),
            })
    return resultado


def ler_lista(valor, possiveis):
    valores = tuple(i.strip() for i in valor.split("|") if i.strip())
    if not valores or set(valores) - possiveis or len(set(valores)) != len(valores):
        raise ValueError("Opções editoriais ausentes, repetidas ou inválidas.")
    return valores


def inteiro(valor, maximo):
    if not valor.isascii() or not valor.isdigit() or not (1 <= int(valor) <= maximo):
        raise ValueError(f"Informe um inteiro entre 1 e {maximo}.")
    return str(int(valor))


def url_imagem(url, host):
    partes = urlsplit(url)
    if (partes.scheme != "https" or partes.netloc.lower() != host.lower() or
            not partes.path.endswith(".webp") or partes.query or partes.fragment or
            partes.username or partes.port is not None):
        raise ValueError("Use a URL HTTPS de uma ilustração WebP do domínio autorizado.")
    return url


def campos_revisao(ficha, host):
    codigo = "repdb-" + ficha["id"]
    nome = ficha["nome_pt_br"].strip()
    descricao = ficha["descricao_pt_br"].strip()
    repeticoes = ficha["repeticoes"].strip()
    if not (0 < len(nome) <= 120 and 0 < len(descricao) <= 1600 and 0 < len(repeticoes) <= 25):
        raise ValueError("Preencha nome, descrição em português e repetições.")
    grupo = ficha["grupo"].strip()
    if grupo not in GRUPOS:
        raise ValueError("Informe um grupo de movimento válido.")
    locais = ler_lista(ficha["locais"], LOCAIS)
    niveis = ler_lista(ficha["niveis"], NIVEIS)
    limite = ficha["contraindicacoes"].strip()
    contraindicacoes = () if limite == "nenhuma" else ler_lista(limite, LIMITES)
    alternativa = ficha["alternativa_codigo"].strip()
    if alternativa == codigo or not CODIGO.fullmatch(alternativa):
        raise ValueError("Informe o código de outra ficha como alternativa mais fácil.")
    return [
        texto(codigo), texto(nome), texto(grupo), texto(descricao),
        lista(locais, "public.local_treino"), lista(niveis, "public.nivel_treino"),
        lista(contraindicacoes), inteiro(ficha["series"].strip(), 20), texto(repeticoes),
        inteiro(ficha["descanso_s"].strip(), 900), texto(alternativa),
        texto(url_imagem(ficha["ilustracao_url"].strip(), host)), "'rascunho'",
    ]


def gerar_sql(fichas, exercicios, host):
    selecionados = {ficha["id"]: ficha for ficha in selecionar(exercicios)}
    linhas, vistos = [], set()
    for ficha in fichas:
        identificador = ficha.get("id")
        original = selecionados.get(identificador)
        if not original or identificador in vistos or any(ficha.get(k) != original[k] for k in ORIGEM):
            raise ValueError("Seleção alterada. Use a mesma versão do arquivo original.")
        vistos.add(identificador)
        try:
            linhas.append("  (" + ", ".join(campos_revisao(ficha, host)) + ")")
        except (ValueError, KeyError) as erro:
            raise ValueError(f"Revise a ficha {identificador}. {erro}") from erro
    return inserir(linhas, atualizar=True)


def carregar_rascunhos(exercicios):
    linhas = []
    for ficha in selecionar(exercicios):
        campos = [
            texto("repdb-" + ficha["id"]), texto(ficha["nome_origem"]), texto("tronco"),
            texto("Ficha pendente de tradução, classificação e revisão profissional."),
            lista((ficha["local_proposto"],), "public.local_treino"),
            lista(("iniciante" if ficha["nivel_origem"] == "beginner" else "intermediario",), "public.nivel_treino"),
            lista(sorted(LIMITES)), "1", texto("A definir na revisão"), "1", "null", "null", "'rascunho'",
        ]
        linhas.append("  (" + ", ".join(campos) + ")")
    return inserir(linhas, atualizar=False)


def inserir(linhas, atualizar):
    if not linhas:
        raise ValueError("Nenhuma ficha para importar.")
    conflito = "on conflict (codigo) do nothing"
    if atualizar:
        campos = ("nome", "grupo", "descricao", "locais", "niveis", "contraindicacoes",
                  "series", "repeticoes", "descanso_s", "alternativa_codigo", "ilustracao_url")
        conflito = ("on conflict (codigo) do update set\n  "
                    + ",\n  ".join(f"{campo} = excluded.{campo}" for campo in campos)
                    + "\nwhere exercicios.status = 'rascunho'")
    return (
        "-- RepDB Free Tier. Uso pelo aplicativo com atribuição. Não redistribuir.\n"
        "begin;\ninsert into public.exercicios (codigo, nome, grupo, descricao, locais, niveis,\n"
        "  contraindicacoes, series, repeticoes, descanso_s, alternativa_codigo, ilustracao_url, status) values\n"
        + ",\n".join(linhas) + "\n" + conflito + ";\ncommit;\n"
    )


def ler_fonte(arquivo):
    bruto = Path(arquivo).read_bytes()
    conteudo = json.loads(bruto)
    if conteudo.get("schema_version") != 3 or not isinstance(conteudo.get("exercises"), list):
        raise ValueError("Esperado o exercises.json original da RepDB Free, esquema 3.")
    return conteudo["exercises"], hashlib.sha256(bruto).hexdigest()


def gerar_csv(saida, fichas, hash_fonte):
    with Path(saida).open("x", encoding="utf-8-sig", newline="") as arquivo:
        escritor = csv.DictWriter(arquivo, fieldnames=("sha256_fonte", *ORIGEM, *EDITORIAL))
        escritor.writeheader()
        escritor.writerows(dict(ficha, sha256_fonte=hash_fonte) for ficha in fichas)


def ler_csv(arquivo, hash_fonte):
    with Path(arquivo).open(encoding="utf-8-sig", newline="") as csv_revisao:
        leitor = csv.DictReader(csv_revisao)
        if leitor.fieldnames != ["sha256_fonte", *ORIGEM, *EDITORIAL]:
            raise ValueError("Cabeçalho da planilha de revisão alterado.")
        fichas = list(leitor)
    if any(ficha.pop("sha256_fonte") != hash_fonte for ficha in fichas):
        raise ValueError("O CSV foi gerado com outro arquivo da RepDB.")
    return fichas


def main():
    parser = argparse.ArgumentParser(description="Prepara o catálogo privado de exercícios da RepDB.")
    comandos = parser.add_subparsers(dest="comando", required=True)
    for nome in ("selecionar", "rascunhos", "sql"):
        comando = comandos.add_parser(nome)
        comando.add_argument("fonte", help="exercises.json original da RepDB Free")
        comando.add_argument("saida", help="caminho privado de um arquivo novo")
        if nome == "sql":
            comando.add_argument("--revisao", required=True, help="CSV preenchido por profissional")
            comando.add_argument("--host", required=True, help="domínio que serve as imagens do app")
    args = parser.parse_args()
    try:
        exercicios, hash_fonte = ler_fonte(args.fonte)
        if args.comando == "selecionar":
            gerar_csv(args.saida, selecionar(exercicios), hash_fonte)
        elif args.comando == "rascunhos":
            gravar_novo(args.saida, carregar_rascunhos(exercicios))
        else:
            gravar_novo(args.saida, gerar_sql(ler_csv(args.revisao, hash_fonte), exercicios, args.host))
    except (OSError, TypeError, ValueError, KeyError) as erro:
        parser.exit(1, f"{erro}\n")


if __name__ == "__main__":
    main()
