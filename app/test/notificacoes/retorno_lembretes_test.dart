import 'dart:async';

import 'package:caneta_plus/dados/local/banco.dart';
import 'package:caneta_plus/dados/providers.dart';
import 'package:caneta_plus/dados/repositorios/conta_repositorio.dart';
import 'package:caneta_plus/dados/repositorios/registros_repositorio.dart';
import 'package:caneta_plus/dados/repositorios/retorno_local.dart';
import 'package:caneta_plus/dados/repositorios/tratamento_repositorio.dart';
import 'package:caneta_plus/dominio/modelos.dart';
import 'package:caneta_plus/notificacoes/lembretes.dart';
import 'package:caneta_plus/notificacoes/lembretes_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest.dart' as tzdados;
import 'package:timezone/timezone.dart' as tz;

import '../dados/repositorios/conta_falsa.dart';
import 'plugin_falso.dart';

/// Os lembretes de retorno sobrevivem a qualquer reagendamento: todos passam
/// por `reagendarComDadosDoAparelho`, que lê o retorno guardado.
void main() {
  late BancoLocal banco;
  late PluginFalso plugin;
  late ProviderContainer c;

  setUpAll(tzdados.initializeTimeZones);

  setUp(() async {
    banco = BancoLocal.emMemoria(pacienteAtual: () => 'u1');
    plugin = PluginFalso();
    c = ProviderContainer(
      overrides: [
        bancoLocalProvider.overrideWithValue(banco),
        usuarioAtualProvider.overrideWithValue(() => 'u1'),
        contaRepositorioProvider.overrideWithValue(
          ContaFalsa(EstadoConta.pronto),
        ),
        relogioProvider.overrideWithValue(() => DateTime(2026, 12, 1, 10)),
        pluginNotificacoesProvider.overrideWithValue(plugin),
        fusoHorarioProvider.overrideWithValue(
          () async => tz.getLocation('America/Sao_Paulo'),
        ),
      ],
    );
    await TratamentoLocal(banco).gravar('u1', {
      'id': 't1',
      'medicamento': 'Semaglutida',
      'dose_texto': '0,5 mg',
      'frequencia': 'semanal',
      'dia_semana': 4,
      'horario': '20:00',
      'inicio': '2026-10-01',
    });
  });

  tearDown(() async {
    c.dispose();
    await banco.close();
  });

  test(
    'registrar aplicação reagenda e mantém os lembretes de retorno',
    () async {
      await RetornoLocal(banco).gravar('u1', DateTime(2026, 12, 15));
      await c
          .read(registrosRepositorioProvider)
          .registrarAplicacao(
            em: DateTime(2026, 12, 1, 9),
            doseTexto: '0,5 mg',
            local: LocalAplicacao.abdomeEsq,
          );
      expect(plugin.chamadas, contains('cancelarTodos'));
      expect(plugin.ativos.keys, contains(IdsLembrete.retornoAntes));
      expect(plugin.ativos.keys, contains(IdsLembrete.retornoNoDia));
      expect(plugin.ativos[IdsLembrete.retornoNoDia]!.quando.day, 15);
      expect(plugin.aplicacoes, isNotEmpty);
    },
  );

  test('sem retorno guardado, só os lembretes de aplicação', () async {
    await c.read(reagendarLembretesProvider)();
    expect(plugin.ativos.keys, isNot(contains(IdsLembrete.retornoNoDia)));
    expect(plugin.aplicacoes, isNotEmpty);
  });

  test('o retorno é por paciente', () async {
    await RetornoLocal(banco).gravar('u2', DateTime(2026, 12, 15));
    await c.read(reagendarLembretesProvider)();
    expect(plugin.ativos.keys, isNot(contains(IdsLembrete.retornoNoDia)));
  });

  test('reagendamentos simultâneos rodam um de cada vez: o retorno gravado '
      'no meio nunca se perde', () async {
    final liberar = Completer<void>();
    var chamadasFuso = 0;
    Future<tz.Location> fuso() async {
      // A 1ª chamada fica parada até o teste liberar.
      if (chamadasFuso++ == 0) await liberar.future;
      return tz.getLocation('America/Sao_Paulo');
    }

    Future<void> reagendar() => reagendarComDadosDoAparelho(
      lembretes: Lembretes(
        plugin,
        fuso: fuso,
        agora: () => DateTime(2026, 12, 1, 10),
      ),
      banco: banco,
      tratamentos: TratamentoLocal(banco),
      pacienteId: 'u1',
    );

    final primeiro = reagendar(); // ainda sem retorno guardado
    await Future<void>.delayed(const Duration(milliseconds: 20));
    await RetornoLocal(banco).gravar('u1', DateTime(2026, 12, 15));
    final segundo = reagendar();
    await Future<void>.delayed(const Duration(milliseconds: 20));
    liberar.complete();
    await Future.wait([primeiro, segundo]);

    expect(plugin.ativos[IdsLembrete.retornoNoDia]?.quando.day, 15);
  });

  test('uma falha num reagendamento não trava os seguintes', () async {
    plugin.erro = StateError('plugin');
    final falho = reagendarComDadosDoAparelho(
      lembretes: c.read(lembretesProvider),
      banco: banco,
      tratamentos: TratamentoLocal(banco),
      pacienteId: 'u1',
    );
    await expectLater(falho, throwsStateError);
    plugin.erro = null;
    await c.read(reagendarLembretesProvider)();
    expect(plugin.aplicacoes, isNotEmpty);
  });
}
