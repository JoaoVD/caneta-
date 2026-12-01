import 'datas.dart';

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

/// Meta do dia: a ajustada pelo paciente, se houver; senão a sugerida.
class MetaAgua {
  const MetaAgua({
    required this.ml,
    required this.sugerida,
    required this.ajustada,
    required this.semPeso,
  });

  final int ml;

  /// Calculada pelo peso (ou o mínimo, sem peso).
  final int sugerida;
  final bool ajustada;
  final bool semPeso;
}

/// Limites da meta ajustada pelo paciente.
const metaAjustadaMinMl = 500;
const metaAjustadaMaxMl = 6000;
const metaAjustadaPassoMl = 250;

bool metaAjustadaValida(int ml) =>
    ml >= metaAjustadaMinMl &&
    ml <= metaAjustadaMaxMl &&
    ml % metaAjustadaPassoMl == 0;

/// [ml] no passo de 250 mais próximo, dentro dos limites do ajuste.
int metaParaAjuste(int ml) =>
    ((ml / metaAjustadaPassoMl).round() * metaAjustadaPassoMl).clamp(
      metaAjustadaMinMl,
      metaAjustadaMaxMl,
    );

/// Valores do seed do servidor; usados quando os parâmetros recebidos não
/// fazem sentido.
const parametrosAguaPadrao = <String, double>{
  'agua_ml_por_kg': 35,
  'agua_ml_min': 1500,
  'agua_ml_max': 3500,
};

bool _parametrosValidos(Map<String, double> p) {
  final (porKg, min, max) = (
    p['agua_ml_por_kg'],
    p['agua_ml_min'],
    p['agua_ml_max'],
  );
  if (porKg == null || min == null || max == null) return false;
  if (!porKg.isFinite || !min.isFinite || !max.isFinite) return false;
  return porKg > 0 && min > 0 && max >= min;
}

/// [parametros] com `agua_ml_por_kg`, `agua_ml_min` e `agua_ml_max`; se
/// faltam ou são inválidos (min > max, não positivos), valem os
/// [parametrosAguaPadrao]. Sem peso, a sugerida é o mínimo. Uma
/// [ajustadaMl] inválida é ignorada.
MetaAgua calcularMetaAgua({
  required double? pesoKg,
  required Map<String, double> parametros,
  int? ajustadaMl,
}) {
  if (!_parametrosValidos(parametros)) parametros = parametrosAguaPadrao;
  final minMl = parametros['agua_ml_min']!.round();
  final sugerida = pesoKg == null
      ? minMl
      : metaAguaMl(
          pesoKg: pesoKg,
          mlPorKg: parametros['agua_ml_por_kg']!,
          minMl: minMl,
          maxMl: parametros['agua_ml_max']!.round(),
        );
  final ajustada = ajustadaMl != null && metaAjustadaValida(ajustadaMl);
  return MetaAgua(
    ml: ajustada ? ajustadaMl : sugerida,
    sugerida: sugerida,
    ajustada: ajustada,
    semPeso: pesoKg == null,
  );
}

/// Soma dos registros feitos no dia local de [hoje].
int totalAguaDoDia(Iterable<({DateTime em, int ml})> registros, DateTime hoje) {
  var total = 0;
  for (final r in registros) {
    if (mesmoDia(r.em, hoje)) total += r.ml;
  }
  return total;
}
