import argparse
import csv
from dataclasses import dataclass
from pathlib import Path
from decimal import Decimal, ROUND_HALF_UP

from ingredientes_taco import ALIMENTOS
from sql_catalogo import booleano, gravar_novo, jsonb, lista, texto

TACO_URL = "https://nepa.unicamp.br/wp-content/uploads/sites/27/2023/10/taco_4_edicao_ampliada_e_revisada.pdf"
MANHA = ("cafe", "lanche_manha")
LANCHES = ("lanche_manha", "lanche", "ceia")
PRINCIPAIS = ("almoco", "jantar")


@dataclass(frozen=True)
class Ficha:
    codigo: str
    nome: str
    momentos: tuple[str, ...]
    ingredientes: dict[str, int]
    preparo: str
    minutos: int
    leve: bool = False

    @property
    def alergenos(self):
        return tuple(sorted({item for nome in self.ingredientes for item in ALIMENTOS[nome].alergenos}))

    @property
    def padroes(self):
        origens = {ALIMENTOS[nome].origem for nome in self.ingredientes}
        if "carne" in origens:
            return ("onivoro",)
        if "peixe" in origens:
            return ("onivoro", "pescetariano")
        if origens - {"vegetal"}:
            return ("onivoro", "pescetariano", "vegetariano")
        return ("onivoro", "pescetariano", "vegetariano", "vegano")

    @property
    def economica(self):
        return all(ALIMENTOS[nome].economico for nome in self.ingredientes)

    @property
    def proteina(self):
        total = sum(ALIMENTOS[nome].proteina_100g * gramas / 100 for nome, gramas in self.ingredientes.items())
        return int(total.quantize(Decimal("1"), rounding=ROUND_HALF_UP))


def pratos_principais():
    acompanhamentos = (
        ("arroz", "cenoura", "Arroz com cenoura", 90, 65),
        ("integral", "brocolis", "Arroz integral com brócolis", 90, 75),
        ("batata", "chuchu", "Batata e chuchu cozidos", 120, 65),
        ("doce", "abobrinha", "Batata-doce e abobrinha", 105, 70),
        ("mandioca", "beterraba", "Mandioca e beterraba", 100, 65),
        ("cuscuz", "couveflor", "Cuscuz de milho e couve-flor", 95, 75),
        ("arroz", "abobora", "Arroz e abóbora cabotiá", 90, 85),
        ("integral", "chuchu", "Arroz integral com chuchu", 90, 70),
        ("batata", "brocolis", "Batata e brócolis", 110, 75),
        ("cuscuz", "abobrinha", "Cuscuz com abobrinha", 95, 75),
    )
    complementos = (
        ("frango", "frango grelhado", 88, "Corte o frango já grelhado em tiras."),
        ("patinho", "patinho grelhado", 80, "Fatie o patinho grelhado contra as fibras."),
        ("sardinha", "sardinha", 85, "Separe a porção de sardinha da conserva."),
        ("atum", "atum", 85, "Separe a porção de atum da conserva e solte em lascas."),
        ("ovo", "ovo cozido", 100, "Descasque o ovo cozido e corte em quartos."),
        ("tofu", "tofu", 125, "Escorra o tofu, corte em cubos e aqueça em frigideira antiaderente."),
        ("carioca", "feijão carioca", 140, "Aqueça o feijão carioca já cozido."),
        ("fradinho", "feijão-fradinho", 140, "Aqueça o feijão-fradinho já cozido."),
        ("preto", "feijão preto", 140, "Aqueça o feijão preto já cozido."),
        ("lentilha", "lentilha", 140, "Aqueça a lentilha já cozida."),
    )
    substituicoes = {
        ("arroz", "cenoura", "lentilha"): ("beterraba", "Arroz com beterraba"),
        ("arroz", "cenoura", "ovo"): ("couveflor", "Arroz com couve-flor"),
        ("arroz", "abobora", "carioca"): ("abobrinha", "Arroz com abobrinha"),
    }
    for base, legume_original, titulo_original, gramas_base, gramas_legume in acompanhamentos:
        for principal, rotulo, gramas, instrucao in complementos:
            legume, titulo = substituicoes.get((base, legume_original, principal), (legume_original, titulo_original))
            leve = base in {"arroz", "batata"} and legume in {"cenoura", "chuchu", "abobora"} and principal in {"frango", "ovo", "tofu"}
            pesos = {base: gramas_base, legume: gramas_legume, principal: gramas}
            preparo = f"{instrucao} Aqueça {ALIMENTOS[base].nome} e {ALIMENTOS[legume].nome} e sirva no mesmo prato."
            if leve:
                pesos = {base: 70, legume: 45, principal: 55}
                preparo += " Separe a porção menor indicada nesta ficha."
            yield Ficha(f"br-{principal}-{base}-{legume}", f"{titulo} e {rotulo}", PRINCIPAIS, pesos, preparo, 15, leve)


def cafes():
    frutas = ("banana", "maca", "mamao", "manga", "goiaba", "pera", "morango", "melao")
    bases = (
        ("cuscuz", "Cuscuz de milho com", 80, "Sirva o cuscuz já cozido ao lado da fruta picada."),
        ("aveia", "Mingau de aveia com", 35, "Cozinhe a aveia em água até engrossar e acrescente a fruta em pedaços."),
        ("iogurte", "Iogurte natural com", 145, "Junte a fruta em pedaços ao iogurte na hora de servir."),
        ("ricota", "Ricota fresca com", 70, "Esfarele a ricota e sirva com a fruta em pedaços."),
        ("pao", "Torrada integral com", 45, "Toste ligeiramente o pão integral e sirva com a fruta fatiada."),
    )
    for base, titulo, gramas, preparo in bases:
        for fruta_base in frutas:
            fruta = {("aveia", "banana"): "uva", ("iogurte", "maca"): "melancia"}.get((base, fruta_base), fruta_base)
            leve = base == "cuscuz" and fruta in {"banana", "mamao"}
            # As fichas de aveia são preparadas como mingau. Os valores
            # nutricionais usam os flocos secos, sem contar a água adicionada.
            yield Ficha(f"br-cafe-{base}-{fruta}", f"{titulo} {ALIMENTOS[fruta].nome}", MANHA,
                        {base: 55 if leve else gramas, fruta: 55 if leve else 80}, preparo,
                        12 if base == "aveia" else 8, leve)

    bases_salgadas = (("cuscuz", 75), ("doce", 100), ("batata", 100), ("pao", 50))
    recheios = (("ovo", 65), ("ricota", 55), ("tofu", 80), ("frango", 55), ("abobora", 75))
    for base, gramas_base in bases_salgadas:
        for recheio, gramas_recheio in recheios:
            preparo = f"Separe {ALIMENTOS[base].nome} e sirva com {ALIMENTOS[recheio].nome} em pedaços."
            if base == "pao":
                preparo = f"Toste ligeiramente o pão e cubra com {ALIMENTOS[recheio].nome} em pedaços."
            yield Ficha(f"br-salgado-{base}-{recheio}",
                        f"{ALIMENTOS[base].nome.capitalize()} com {ALIMENTOS[recheio].nome}",
                        MANHA + ("lanche",), {base: gramas_base, recheio: gramas_recheio}, preparo, 12)


def lanches():
    pares = (
        ("banana", "mamao"), ("banana", "maca"), ("banana", "pera"), ("banana", "morango"),
        ("mamao", "melao"), ("mamao", "goiaba"), ("mamao", "manga"), ("mamao", "pera"),
        ("maca", "laranja"), ("maca", "uva"), ("maca", "goiaba"), ("maca", "pera"),
        ("manga", "abacaxi"), ("manga", "melancia"), ("manga", "morango"), ("goiaba", "laranja"),
        ("uva", "melao"), ("melancia", "melao"), ("melancia", "morango"), ("pera", "uva"),
    )
    for um, dois in pares:
        leve = (um, dois) in {("banana", "mamao"), ("banana", "pera"), ("mamao", "melao")}
        yield Ficha(f"br-frutas-{um}-{dois}", f"{ALIMENTOS[um].nome.capitalize()} e {ALIMENTOS[dois].nome}",
                    LANCHES, {um: 55 if leve else 75, dois: 55 if leve else 75},
                    "Lave as frutas, retire cascas, sementes ou caroços conforme necessário e corte em pedaços. Sirva logo após o preparo.", 8, leve)
    for fruta in ("banana", "maca", "mamao", "manga", "pera"):
        for base, gramas in (("iogurte", 125), ("aveia", 20)):
            for crocante, peso in (("amendoim", 15), ("caju", 15)):
                nome = f"{ALIMENTOS[base].nome.capitalize()} com {ALIMENTOS[fruta].nome} e {ALIMENTOS[crocante].nome}"
                preparo = ("Misture a fruta picada ao iogurte." if base == "iogurte"
                           else "Aqueça a aveia com água, deixe engrossar e junte a fruta em pedaços.")
                preparo += f" Pique {ALIMENTOS[crocante].nome} e salpique na hora de servir."
                yield Ficha(f"br-lanche-{base}-{fruta}-{crocante}", nome, LANCHES,
                            {base: gramas, fruta: 75, crocante: peso}, preparo, 12 if base == "aveia" else 8)


def fichas():
    return [*pratos_principais(), *cafes(), *lanches()]


def gerar_sql():
    linhas = []
    for ficha in fichas():
        quantidades = ", ".join(f"{g} g de {ALIMENTOS[k].nome}" for k, g in ficha.ingredientes.items())
        valores = [
            texto(ficha.codigo), texto(ficha.nome), lista(ficha.momentos, "public.momento_refeicao"),
            lista(ficha.padroes, "public.padrao_alimentar"), lista(ficha.alergenos),
            booleano(ficha.economica), booleano(ficha.leve), texto(f"{sum(ficha.ingredientes.values())} g de ingredientes"),
            jsonb([ALIMENTOS[k].nome for k in ficha.ingredientes]),
            texto(f"{ficha.preparo} Ingredientes por porção: {quantidades}."), str(ficha.minutos), str(ficha.proteina), "'rascunho'",
        ]
        linhas.append("  (" + ", ".join(valores) + ")")
    return (
        f"-- Conteúdo editorial para revisão. Fonte nutricional: TACO, NEPA-Unicamp, 4ª ed.\n-- {TACO_URL}\n"
        "begin;\ninsert into public.receitas (codigo, nome, momentos, padroes, alergenos, economica,\n"
        "  leve, porcao, ingredientes, preparo, minutos, proteina_g, status) values\n"
        + ",\n".join(linhas) + "\non conflict (codigo) do nothing;\ncommit;\n"
    )


def exportar_csv(saida):
    with Path(saida).open("x", encoding="utf-8-sig", newline="") as arquivo:
        escritor = csv.writer(arquivo, delimiter=";")
        escritor.writerow(("codigo", "nome", "momentos", "padroes", "alergenos", "economica",
                           "leve", "minutos", "proteina_g", "ingredientes_por_porcao", "preparo", "fonte"))
        for ficha in fichas():
            ingredientes = " | ".join(
                f"{g} g de {ALIMENTOS[k].nome} (TACO {ALIMENTOS[k].item_taco})"
                for k, g in ficha.ingredientes.items()
            )
            escritor.writerow((ficha.codigo, ficha.nome, "|".join(ficha.momentos),
                               "|".join(ficha.padroes), "|".join(ficha.alergenos),
                               ficha.economica, ficha.leve, ficha.minutos, ficha.proteina,
                               ingredientes, ficha.preparo, TACO_URL))


if __name__ == "__main__":
    argumentos = argparse.ArgumentParser(description="Gera o SQL para importar 200 receitas em rascunho.")
    argumentos.add_argument("saida", help="Caminho de um arquivo SQL novo")
    argumentos.add_argument("--csv", action="store_true", help="exporta planilha editorial em vez do SQL")
    args = argumentos.parse_args()
    if args.csv:
        exportar_csv(args.saida)
    else:
        gravar_novo(args.saida, gerar_sql())
