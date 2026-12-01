import 'package:caneta_plus/dados/local/banco.dart';
import 'package:caneta_plus/dominio/datas.dart';
import 'package:drift/drift.dart';

/// Linhas que vieram do servidor entram já enviadas (`sincronizado`) e sem
/// passar pela fila. Nunca sobrescrevem um registro com envio pendente
/// (edição ou exclusão ainda não enviada): o do aparelho é o mais novo.
extension MesclaServidor on BancoLocal {
  Future<bool> _pendente(String tabela, String id) =>
      registroTemPendencia(tabela, id);

  Future<void> mesclarAplicacao(AplicacoesCompanion linha) async {
    if (await _pendente(NomeTabela.aplicacoes, linha.id.value)) return;
    await into(
      aplicacoes,
    ).insertOnConflictUpdate(linha.copyWith(sincronizado: const Value(true)));
  }

  Future<void> mesclarAgua(AguaCompanion linha) async {
    if (await _pendente(NomeTabela.agua, linha.id.value)) return;
    await into(
      agua,
    ).insertOnConflictUpdate(linha.copyWith(sincronizado: const Value(true)));
  }

  /// Um sintoma por paciente e dia: se o aparelho tem outro id no mesmo
  /// dia, o pendente fica; o já enviado dá lugar ao do servidor.
  Future<void> mesclarSintoma(SintomasCompanion linha) async {
    final id = linha.id.value;
    if (await _pendente(NomeTabela.sintomas, id)) return;
    final doDia =
        await (select(sintomas)..where(
              (s) =>
                  s.pacienteId.equals(linha.pacienteId.value) &
                  s.dia.equals(soData(linha.dia.value)) &
                  s.id.equals(id).not(),
            ))
            .get();
    for (final local in doDia) {
      if (await _pendente(NomeTabela.sintomas, local.id)) return;
    }
    await (delete(
      sintomas,
    )..where((s) => s.id.isIn([for (final l in doDia) l.id]))).go();
    await into(
      sintomas,
    ).insertOnConflictUpdate(linha.copyWith(sincronizado: const Value(true)));
  }

  /// Um peso por paciente e dia, com a mesma regra dos sintomas.
  Future<void> mesclarPeso(PesosCompanion linha) async {
    final id = linha.id.value;
    if (await _pendente(NomeTabela.pesos, id)) return;
    final doDia =
        await (select(pesos)..where(
              (p) =>
                  p.pacienteId.equals(linha.pacienteId.value) &
                  p.medidoEm.equals(soData(linha.medidoEm.value)) &
                  p.id.equals(id).not(),
            ))
            .get();
    for (final local in doDia) {
      if (await _pendente(NomeTabela.pesos, local.id)) return;
    }
    await (delete(
      pesos,
    )..where((p) => p.id.isIn([for (final l in doDia) l.id]))).go();
    await into(
      pesos,
    ).insertOnConflictUpdate(linha.copyWith(sincronizado: const Value(true)));
  }
}
