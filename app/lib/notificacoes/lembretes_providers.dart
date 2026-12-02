import 'package:caneta_plus/dados/local/banco.dart';
import 'package:caneta_plus/dados/providers.dart';
import 'package:caneta_plus/dados/repositorios/lembretes_habitos_repositorio.dart';
import 'package:caneta_plus/dados/repositorios/retorno_local.dart';
import 'package:caneta_plus/dados/repositorios/tratamento_repositorio.dart';
import 'package:caneta_plus/notificacoes/lembretes.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/timezone.dart' as tz;

/// Plugin de notificações. Preenchido em `main`; testes usam um falso.
final pluginNotificacoesProvider = Provider<PluginNotificacoes>(
  (ref) =>
      throw UnimplementedError('pluginNotificacoesProvider não configurado'),
);

/// Fuso do aparelho. Preenchido em `main`; testes injetam um fixo.
final fusoHorarioProvider = Provider<Future<tz.Location> Function()>(
  (ref) => throw UnimplementedError('fusoHorarioProvider não configurado'),
);

final lembretesProvider = Provider<Lembretes>(
  (ref) => Lembretes(
    ref.watch(pluginNotificacoesProvider),
    fuso: ref.watch(fusoHorarioProvider),
    agora: ref.watch(relogioProvider),
  ),
);

/// Fim do último reagendamento pedido (nunca termina em erro): cada um
/// espera o anterior.
Future<void> _ultimoReagendamento = Future.value();

/// Reagenda os lembretes com o tratamento guardado no aparelho, a última
/// aplicação registrada e o próximo retorno guardado ([RetornoLocal]). Sem
/// tratamento, mantém os lembretes de retorno e hábitos. Um de cada vez:
/// um retorno gravado enquanto outro reagendamento roda nunca se perde.
Future<void> reagendarComDadosDoAparelho({
  required Lembretes lembretes,
  required BancoLocal banco,
  required TratamentoLocal tratamentos,
  required String? pacienteId,
  String? Function()? usuarioAtual,
}) {
  final vez = _ultimoReagendamento.then(
    (_) => _reagendar(lembretes, banco, tratamentos, pacienteId, usuarioAtual),
  );
  _ultimoReagendamento = vez.then<void>((_) {}, onError: (Object _) {});
  return vez;
}

Future<void> _reagendar(
  Lembretes lembretes,
  BancoLocal banco,
  TratamentoLocal tratamentos,
  String? pacienteId,
  String? Function()? usuarioAtual,
) async {
  if (pacienteId == null) {
    await lembretes.cancelarTodos();
    return;
  }
  final habitos = LembretesHabitosLocal(banco);
  final preferencia = await habitos.ler(pacienteId);
  final premiumAte = preferencia.refeicoes.ativo
      ? await habitos.lerPremiumAte(pacienteId)
      : null;
  final tratamento = await tratamentos.ler(pacienteId);
  final ultima = await banco.ultimaAplicacao();
  final retorno = await RetornoLocal(banco).ler(pacienteId);
  if (usuarioAtual != null && usuarioAtual() != pacienteId) return;
  await lembretes.reagendar(
    tratamento,
    ultimaAplicacao: ultima?.aplicadaEm,
    proximoRetorno: retorno,
    habitos: preferencia,
    premiumAte: premiumAte,
  );
}

/// Reagenda os lembretes com o que está no aparelho (tratamento em cache e
/// última aplicação). Chamado ao concluir o onboarding, ao registrar
/// aplicação, quando a conta fica pronta e quando o retorno muda.
final reagendarLembretesProvider = Provider<Future<void> Function()>(
  (ref) =>
      () => reagendarComDadosDoAparelho(
        lembretes: ref.read(lembretesProvider),
        banco: ref.read(bancoLocalProvider),
        tratamentos: ref.read(tratamentoLocalProvider),
        pacienteId: ref.read(usuarioAtualProvider)(),
        usuarioAtual: ref.read(usuarioAtualProvider),
      ),
);

/// Cancela na mesma fila para que um reagendamento iniciado antes da saída
/// termine antes da limpeza dos lembretes da conta.
final cancelarLembretesDaContaProvider = Provider<Future<void> Function()>(
  (ref) =>
      () => reagendarComDadosDoAparelho(
        lembretes: ref.read(lembretesProvider),
        banco: ref.read(bancoLocalProvider),
        tratamentos: ref.read(tratamentoLocalProvider),
        pacienteId: null,
      ),
);
