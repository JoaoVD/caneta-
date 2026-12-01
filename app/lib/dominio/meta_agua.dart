/// Meta diária de água: peso x ml/kg, arredondada ao múltiplo de 100 mais
/// próximo e limitada a [minMl, maxMl].
int metaAguaMl({
  required double pesoKg,
  required double mlPorKg,
  required int minMl,
  required int maxMl,
}) {
  final arredondado = ((pesoKg * mlPorKg) / 100).round() * 100;
  return arredondado.clamp(minMl, maxMl);
}
