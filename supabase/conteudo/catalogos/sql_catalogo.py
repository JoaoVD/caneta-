import json
from pathlib import Path


def texto(valor):
    if valor is None:
        return "null"
    if "\x00" in valor:
        raise ValueError("Texto contém um caractere nulo.")
    return "E'" + valor.replace("\\", "\\\\").replace("'", "''") + "'"


def lista(valores, tipo="text"):
    return "array[" + ", ".join(texto(valor) for valor in valores) + f"]::{tipo}[]"


def jsonb(valor):
    return texto(json.dumps(valor, ensure_ascii=False)) + "::jsonb"


def booleano(valor):
    return "true" if valor else "false"


def gravar_novo(caminho, conteudo):
    with Path(caminho).open("x", encoding="utf-8", newline="") as arquivo:
        arquivo.write(conteudo)
