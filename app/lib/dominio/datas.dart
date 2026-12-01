/// Auxiliares de data. O domínio trabalha em horário local; o app roda com o
/// fuso do aparelho. Valores UTC (ex.: vindos do banco) são convertidos com
/// `toLocal()` antes de olhar o dia.
DateTime soData(DateTime d) {
  final l = d.toLocal();
  return DateTime(l.year, l.month, l.day);
}

bool mesmoDia(DateTime a, DateTime b) {
  final la = a.toLocal();
  final lb = b.toLocal();
  return la.year == lb.year && la.month == lb.month && la.day == lb.day;
}

/// Dia da semana como no banco: 0 = domingo … 6 = sábado.
int diaSemanaBanco(DateTime d) => d.weekday % 7;

/// Mesma regra do Postgres: `(hoje - interval '18 years')::date`.
/// 29/02 vira 28/02 em ano não bissexto.
bool eMaiorDeIdade(DateTime nascimento, DateTime hoje) {
  final ano = hoje.year - 18;
  final ultimoDiaDoMes = DateTime(ano, hoje.month + 1, 0).day;
  final dia = hoje.day > ultimoDiaDoMes ? ultimoDiaDoMes : hoje.day;
  final limite = DateTime(ano, hoje.month, dia);
  return !soData(nascimento).isAfter(limite);
}

/// Dias de calendário locais de [desde] até [hoje] (0 = mesmo dia).
int diasDesde(DateTime desde, DateTime hoje) {
  final a = soData(desde);
  final b = soData(hoje);
  // Em UTC, para mudanças de horário não encurtarem um dia.
  return DateTime.utc(
    b.year,
    b.month,
    b.day,
  ).difference(DateTime.utc(a.year, a.month, a.day)).inDays;
}

/// Semana do tratamento em [hoje]: 1 no dia do [inicio] e nos 6 seguintes.
/// `null` antes do início.
int? semanaDoTratamento(DateTime inicio, DateTime hoje) {
  final dias = diasDesde(inicio, hoje);
  return dias < 0 ? null : dias ~/ 7 + 1;
}
