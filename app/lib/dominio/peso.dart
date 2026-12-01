import 'datas.dart';
import 'formatos.dart';

/// Um peso para o gráfico: dia (meia-noite local) e valor em kg.
typedef PontoPeso = ({DateTime dia, double kg});

final _decimalUmaCasa = RegExp(r'^\d{1,3}([.,]\d)?$');

/// Número com no máximo uma casa decimal ("84,6" ou "84.6"); senão null.
double? _lerUmaCasa(String texto) {
  final t = texto.trim();
  if (!_decimalUmaCasa.hasMatch(t)) return null;
  return double.parse(t.replaceAll(',', '.'));
}

double? _naFaixa(double? v, double min, double max) =>
    v == null || v < min || v > max ? null : v;

/// Peso digitado: 30–400 kg, uma casa decimal, vírgula ou ponto; senão null.
double? lerPeso(String texto) => _naFaixa(_lerUmaCasa(texto), 30, 400);

/// Cintura digitada: 40–250 cm, inteiro ou uma casa decimal; senão null.
double? lerCintura(String texto) => _naFaixa(_lerUmaCasa(texto), 40, 250);

/// Pesos das últimas 12 semanas até [hoje] (inclusive), do mais antigo ao
/// mais recente.
List<PontoPeso> pesosDasUltimas12Semanas(
  Iterable<PontoPeso> pesos,
  DateTime hoje,
) {
  final h = soData(hoje);
  final inicio = DateTime(h.year, h.month, h.day - 84);
  return [
    for (final p in pesos)
      if (!soData(p.dia).isBefore(inicio) && !soData(p.dia).isAfter(h)) p,
  ]..sort((a, b) => a.dia.compareTo(b.dia));
}

/// Rótulo acessível do gráfico: primeiro e último valor (null sem pontos).
String? resumoGraficoPeso(List<PontoPeso> pontos) {
  if (pontos.isEmpty) return null;
  String ponto(PontoPeso p) =>
      '${formatarKg(p.kg)} em ${formatarDiaMes(p.dia)}';
  if (pontos.length == 1) return 'Peso de ${ponto(pontos.single)}';
  return 'Peso de ${ponto(pontos.first)} a ${ponto(pontos.last)}';
}
