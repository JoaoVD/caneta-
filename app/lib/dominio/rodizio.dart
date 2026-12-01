import 'modelos.dart';

/// Rodízio fixo; retorna o local seguinte ao último usado.
LocalAplicacao proximoLocal(List<LocalAplicacao> historicoMaisRecentePrimeiro) {
  const ordem = LocalAplicacao.values;
  if (historicoMaisRecentePrimeiro.isEmpty) return ordem.first;
  final i = ordem.indexOf(historicoMaisRecentePrimeiro.first);
  return ordem[(i + 1) % ordem.length];
}
