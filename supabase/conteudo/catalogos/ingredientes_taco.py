from dataclasses import dataclass
from decimal import Decimal


@dataclass(frozen=True)
class Alimento:
    nome: str
    item_taco: int
    proteina_100g: Decimal
    origem: str
    alergenos: tuple[str, ...]
    economico: bool


def alimento(nome, item, proteina, origem="vegetal", alergenos=(), economico=True):
    return Alimento(nome, item, Decimal(proteina), origem, alergenos, economico)


# NEPA-Unicamp, TACO 4ª edição, Tabela 1. O identificador é o número original
# da linha. Os pesos das fichas usam o mesmo estado de preparo da tabela.
# Custo é uma classificação editorial preliminar, a validar por região e época.
ALIMENTOS = {
    "arroz": alimento("arroz branco cozido", 3, "2.5"),
    "integral": alimento("arroz integral cozido", 1, "2.6"),
    "aveia": alimento("aveia em flocos", 7, "13.9", alergenos=("gluten",)),
    "pao": alimento("pão integral de trigo", 52, "9.4", alergenos=("gluten", "trigo")),
    "abobora": alimento("abóbora cabotiá cozida", 64, "1.4"),
    "abobrinha": alimento("abobrinha cozida", 70, "1.1"),
    "batata": alimento("batata inglesa cozida", 91, "1.2"),
    "doce": alimento("batata-doce cozida", 88, "0.6"),
    "beterraba": alimento("beterraba cozida", 97, "1.3"),
    "brocolis": alimento("brócolis cozido", 100, "2.1"),
    "cenoura": alimento("cenoura cozida", 109, "0.8"),
    "chuchu": alimento("chuchu cozido", 112, "0.4"),
    "couveflor": alimento("couve-flor cozida", 118, "1.9"),
    "mandioca": alimento("mandioca cozida", 129, "0.6"),
    "abacaxi": alimento("abacaxi", 164, "0.9"),
    "banana": alimento("banana-prata", 182, "1.3"),
    "goiaba": alimento("goiaba vermelha", 200, "1.1"),
    "laranja": alimento("laranja-pera", 214, "1.0"),
    "maca": alimento("maçã Fuji com casca", 222, "0.3"),
    "mamao": alimento("mamão Formosa", 225, "0.8"),
    "manga": alimento("manga Palmer", 229, "0.4"),
    "melancia": alimento("melancia", 235, "0.9"),
    "melao": alimento("melão", 236, "0.7"),
    "morango": alimento("morango", 239, "0.9", economico=False),
    "pera": alimento("pera Williams", 243, "0.6", economico=False),
    "uva": alimento("uva Itália", 256, "0.7", economico=False),
    "atum": alimento("atum em conserva em óleo", 277, "26.2", "peixe", ("peixe",), False),
    "sardinha": alimento("sardinha em conserva em óleo", 319, "15.9", "peixe", ("peixe",)),
    "patinho": alimento("patinho bovino grelhado", 377, "35.9", "carne", economico=False),
    "frango": alimento("peito de frango grelhado", 410, "32.0", "carne"),
    "iogurte": alimento("iogurte natural integral", 448, "4.1", "laticinio", ("lactose", "leite")),
    "ricota": alimento("ricota", 469, "12.6", "laticinio", ("lactose", "leite"), False),
    "ovo": alimento("ovo de galinha cozido", 488, "13.3", "ovo", ("ovo",)),
    "cuscuz": alimento("cuscuz de milho cozido", 533, "2.2"),
    "amendoim": alimento("amendoim torrado", 558, "22.5", alergenos=("amendoim",)),
    "carioca": alimento("feijão carioca cozido", 561, "4.8"),
    "fradinho": alimento("feijão-fradinho cozido", 563, "5.1"),
    "preto": alimento("feijão preto cozido", 567, "4.5"),
    "lentilha": alimento("lentilha cozida", 577, "6.3"),
    "tofu": alimento("tofu", 584, "6.6", alergenos=("soja",), economico=False),
    "caju": alimento("castanha-de-caju torrada", 588, "18.5", alergenos=("castanhas",), economico=False),
}
