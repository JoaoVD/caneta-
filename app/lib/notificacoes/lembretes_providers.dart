import 'package:caneta_plus/dados/local/banco.dart';
import 'package:caneta_plus/dados/providers.dart';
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

/// Reagenda os lembretes com o tratamento guardado no aparelho, a última
/// aplicação registrada e o próximo retorno guardado ([RetornoLocal]). Sem
/// tratamento, só cancela.
Future<void> reagendarComDadosDoAparelho({
  required Lembretes lembretes,
  required BancoLocal banco,
  required TratamentoLocal tratamentos,
  required String? pacienteId,
}) async {
  final t = pacienteId == null ? null : await tratamentos.ler(pacienteId);
  if (t == null) {
    await lembretes.cancelarTodos();
    return;
  }
  final ultima = await banco.ultimaAplicacao();
  await lembretes.reagendar(
    t,
    ultimaAplicacao: ultima?.aplicadaEm,
    proximoRetorno: await RetornoLocal(banco).ler(pacienteId!),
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
      ),
);
