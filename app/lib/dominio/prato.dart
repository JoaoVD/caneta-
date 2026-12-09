/// Item reconhecido na foto do prato. A proteína por 100 g vem da TACO
/// quando o alimento é conhecido ([daTaco]); senão, da estimativa da IA.
class ItemPrato {
  const ItemPrato({
    required this.nome,
    required this.gramas,
    required this.proteinaPor100g,
    required this.daTaco,
  });

  factory ItemPrato.fromJson(Map<String, dynamic> j) => ItemPrato(
    nome: j['nome'] as String,
    gramas: (j['gramas'] as num).round(),
    proteinaPor100g: (j['proteina_100g'] as num).toDouble(),
    daTaco: j['fonte'] == 'taco',
  );

  final String nome;
  final int gramas;
  final double proteinaPor100g;
  final bool daTaco;

  /// Proteína em gramas, com uma casa decimal.
  double get proteina => (gramas * proteinaPor100g / 10).round() / 10;

  /// O mesmo item com outros gramas (0 a 2000).
  ItemPrato comGramas(int novos) => ItemPrato(
    nome: nome,
    gramas: novos.clamp(0, 2000),
    proteinaPor100g: proteinaPor100g,
    daTaco: daTaco,
  );
}

/// Resposta da função `analisar-prato`.
class AnalisePrato {
  const AnalisePrato({
    required this.eComida,
    required this.itens,
    required this.carboidrato,
    required this.gordura,
    required this.kcal,
    required this.premium,
    required this.restantes,
  });

  factory AnalisePrato.fromJson(Map<String, dynamic> j) => AnalisePrato(
    eComida: j['e_comida'] == true,
    itens: [
      for (final i in (j['itens'] as List? ?? const []))
        ItemPrato.fromJson(Map<String, dynamic>.from(i as Map)),
    ],
    carboidrato: (j['carboidrato_g'] as num? ?? 0).toDouble(),
    gordura: (j['gordura_g'] as num? ?? 0).toDouble(),
    kcal: (j['kcal'] as num? ?? 0).round(),
    premium: j['premium'] == true,
    restantes: j['restantes'] as int?,
  );

  final bool eComida;
  final List<ItemPrato> itens;
  final double carboidrato;
  final double gordura;
  final int kcal;
  final bool premium;

  /// Fotos grátis que ainda restam nesta semana; null no Premium.
  final int? restantes;
}

double proteinaTotal(List<ItemPrato> itens) =>
    (itens.fold(0.0, (s, i) => s + i.proteina) * 10).round() / 10;

/// Gramas inteiros para o registro da refeição (o banco aceita 0 a 150).
int proteinaParaRegistrar(List<ItemPrato> itens) =>
    proteinaTotal(itens).round().clamp(0, 150);
