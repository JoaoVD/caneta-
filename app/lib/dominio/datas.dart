/// Auxiliares de data. Todos os DateTime do domínio são horário local.
DateTime soData(DateTime d) => DateTime(d.year, d.month, d.day);

bool mesmoDia(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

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
