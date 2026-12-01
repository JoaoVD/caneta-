import 'dart:async';
import 'dart:ui' show AppLifecycleState;

import 'package:caneta_plus/dados/repositorios/conta_repositorio.dart';
import 'package:caneta_plus/dados/repositorios/conteudo_repositorio.dart';
import 'package:caneta_plus/dados/repositorios/perfil_repositorio.dart';
import 'package:caneta_plus/dados/repositorios/retorno_local.dart';
import 'package:caneta_plus/dados/repositorios/tratamento_repositorio.dart';
import 'package:caneta_plus/dados/conexao.dart';
import 'package:caneta_plus/dados/local/banco.dart';
import 'package:caneta_plus/inicializacao.dart';
import 'package:caneta_plus/notificacoes/lembretes.dart';
import 'package:caneta_plus/telas/onboarding/onboarding_controlador.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'dados/historico_falso.dart';
import 'dados/repositorios/conteudo_falso.dart';
import 'dados/repositorios/vinculos_falso.dart';
import 'telas/onboarding/onboarding_falsos.dart';

Future<void> _fluxo() => Future<void>.delayed(const Duration(milliseconds: 10));

void main() {
  late AmbienteOnboarding amb;
  late StreamController<List<ConnectivityResult>> conexao;
  late StreamController<AppLifecycleState> ciclo;
  late int rodadas;
  late ProviderContainer c;
  late ConteudoRemotoFalso conteudo;
  late HistoricoRemotoFalso historico;
  var leiturasPerfil = 0;
  final idsPerfil = <String>[];
  Object? erroPerfil;

  setUp(() {
    leiturasPerfil = 0;
    erroPerfil = null;
    conteudo = ConteudoRemotoFalso();
    historico = HistoricoRemotoFalso();
    amb = AmbienteOnboarding();
    conexao = StreamController.broadcast();
    ciclo = StreamController.broadcast();
    rodadas = 0;
    c = ProviderContainer(
      overrides: [
        ...amb.overrides,
        conectividadeProvider.overrideWithValue(conexao.stream),
        cicloDeVidaProvider.overrideWithValue(ciclo.stream),
        rodadaSyncProvider.overrideWithValue(() async => rodadas++),
        conteudoRemotoProvider.overrideWithValue(conteudo),
        historicoRemotoProvider.overrideWithValue(historico),
        lerNomePerfilProvider.overrideWithValue((id) async {
          idsPerfil.add(id);
          leiturasPerfil++;
          if (erroPerfil != null) throw erroPerfil!;
          return 'Marina Souza';
        }),
      ],
    );
  });
  tearDown(() async {
    c.dispose();
    await amb.banco.close();
  });

  Future<void> emitir(EstadoConta e) async {
    c.listen(estadoContaProvider, (_, _) {});
    await _fluxo();
    amb.conta.emitir(e);
    await _fluxo();
  }

  test('deslogado: nada é enviado', () async {
    await emitir(EstadoConta.deslogado);
    expect(c.read(syncLiberadoProvider), isFalse);
    c.read(gatilhosSyncProvider);
    conexao.add([ConnectivityResult.wifi]);
    await _fluxo();
    expect(rodadas, 0);
  });

  test(
    'sem o consentimento de uso, nada é enviado; depois dele, envia',
    () async {
      await emitir(EstadoConta.onboardingPendente);
      await c.read(onboardingProvider.future);
      expect(c.read(syncLiberadoProvider), isFalse);
      c.read(gatilhosSyncProvider);
      ciclo.add(AppLifecycleState.resumed);
      conexao.add([ConnectivityResult.wifi]);
      await _fluxo();
      expect(rodadas, 0);

      await c.read(onboardingProvider.notifier).aceitarConsentimento();
      await _fluxo();
      expect(c.read(syncLiberadoProvider), isTrue);
      expect(rodadas, 1, reason: 'liberar dispara uma rodada');
      conexao.add([ConnectivityResult.mobile]);
      await _fluxo();
      expect(rodadas, 2);
    },
  );

  test('conta pronta: liberado', () async {
    await emitir(EstadoConta.pronto);
    expect(c.read(syncLiberadoProvider), isTrue);
    await c.read(sincronizarAppProvider)();
    expect(rodadas, 1);
  });

  group('lembretes da conta', () {
    const linha = {
      'id': 't1',
      'medicamento': 'Semaglutida',
      'dose_texto': '0,5 mg',
      'frequencia': 'semanal',
      'dia_semana': 6,
      'horario': '09:00:00',
      'inicio': '2026-10-01',
    };

    test('conta pronta ao abrir: atualiza o tratamento do servidor e '
        'reagenda', () async {
      amb.tratamentoNoServidor = linha;
      c.read(lembretesDaContaProvider);
      await emitir(EstadoConta.pronto);
      await _fluxo();
      expect((await TratamentoLocal(amb.banco).ler('u1'))?.diaSemana, 6);
      final a = amb.notificacoes.aplicacoes.first;
      expect((a.quando.weekday, a.quando.hour), (DateTime.saturday, 9));
    });

    test('lê o tratamento do paciente atual; se a conta mudar durante a '
        'leitura, não grava o tratamento no paciente novo', () async {
      amb.tratamentoNoServidor = linha;
      amb.aoLerTratamento = () => amb.usuario = 'u2';
      c.read(lembretesDaContaProvider);
      await emitir(EstadoConta.pronto);
      await _fluxo();
      expect(amb.idsTratamentoLidos, ['u1']);
      expect(await TratamentoLocal(amb.banco).ler('u1'), isNull);
      expect(await TratamentoLocal(amb.banco).ler('u2'), isNull);
    });

    test('offline: usa o tratamento já guardado', () async {
      await TratamentoLocal(amb.banco)
          .gravar('u1', {...linha, 'dia_semana': 4});
      amb.erroTratamentoServidor = Exception('offline');
      c.read(lembretesDaContaProvider);
      await emitir(EstadoConta.pronto);
      await _fluxo();
      final a = amb.notificacoes.aplicacoes.first;
      expect(a.quando.weekday, DateTime.thursday);
    });

    test('ao voltar do segundo plano com a conta pronta, reagenda', () async {
      amb.tratamentoNoServidor = linha;
      c.read(lembretesDaContaProvider);
      await emitir(EstadoConta.pronto);
      await _fluxo();
      await amb.notificacoes.cancelarTodos();
      ciclo.add(AppLifecycleState.resumed);
      await _fluxo();
      expect(amb.notificacoes.aplicacoes, isNotEmpty);
    });

    test('voltar do segundo plano sem conta pronta não agenda', () async {
      await TratamentoLocal(amb.banco).gravar('u1', linha);
      c.read(lembretesDaContaProvider);
      await emitir(EstadoConta.onboardingPendente);
      ciclo.add(AppLifecycleState.resumed);
      ciclo.add(AppLifecycleState.paused);
      await _fluxo();
      expect(amb.notificacoes.ativos, isEmpty);
    });

    test('ao sair da conta, cancela todos os lembretes', () async {
      amb.tratamentoNoServidor = linha;
      c.read(lembretesDaContaProvider);
      await emitir(EstadoConta.pronto);
      await _fluxo();
      expect(amb.notificacoes.ativos, isNotEmpty);
      amb.conta.emitir(EstadoConta.deslogado);
      await _fluxo();
      expect(amb.notificacoes.ativos, isEmpty);
    });
  });

  group('histórico do servidor', () {
    const linha = {
      'id': 't1',
      'medicamento': 'Semaglutida',
      'dose_texto': '0,5 mg',
      'frequencia': 'semanal',
      'dia_semana': 4,
      'horario': '20:00:00',
      'inicio': '2026-10-01',
    };

    test('conta pronta ao abrir: baixa o histórico do paciente atual e '
        'reagenda com ele', () async {
      amb.tratamentoNoServidor = linha;
      // Quinta, 26/11, 20h05: a da semana já foi aplicada (hoje: 30/11).
      historico.linhas[NomeTabela.aplicacoes] = [
        {
          'id': 'a1',
          'paciente_id': 'u1',
          'aplicada_em': DateTime(
            2026,
            11,
            26,
            20,
            5,
          ).toUtc().toIso8601String(),
          'dose_texto': '0,5 mg',
          'local': 'coxa_dir',
        },
      ];
      c.read(lembretesDaContaProvider);
      c.read(historicoDaContaProvider);
      await emitir(EstadoConta.pronto);
      await _fluxo();
      await _fluxo();
      expect(historico.pedidos.map((p) => p.paciente).toSet(), {'u1'});
      expect(await amb.banco.ultimaAplicacao(), isNotNull);
      expect(await amb.banco.contarFila(), 0);
      // Sem atraso: as 4 próximas a partir de 03/12.
      final dias = [for (final a in amb.notificacoes.aplicacoes) a.quando.day];
      expect(dias, [3, 10, 17, 24]);
    });

    test('sem conexão: nada quebra e os lembretes saem do guardado', () async {
      amb.tratamentoNoServidor = linha;
      historico.erro = Exception('offline');
      c.read(lembretesDaContaProvider);
      c.read(historicoDaContaProvider);
      await emitir(EstadoConta.pronto);
      await _fluxo();
      expect(historico.pedidos, isNotEmpty);
      expect(amb.notificacoes.aplicacoes, isNotEmpty);
    });

    test('cadastro pendente ou deslogado: não baixa', () async {
      c.read(historicoDaContaProvider);
      await emitir(EstadoConta.onboardingPendente);
      amb.conta.emitir(EstadoConta.deslogado);
      await _fluxo();
      expect(historico.pedidos, isEmpty);
    });
  });

  group('conteúdo (sinais de alarme e parâmetros)', () {
    test('ao entrar na conta, atualiza a cópia local do servidor', () async {
      conteudo.sinais = [
        {'codigo': 'x', 'texto': 'X', 'ordem': 1},
      ];
      conteudo.parametrosServidor = [
        {'chave': 'agua_ml_min', 'valor': 1000},
      ];
      c.read(conteudoDaContaProvider);
      await emitir(EstadoConta.pronto);
      await _fluxo();
      expect(conteudo.chamadas, 2);
      final repo = c.read(conteudoRepositorioProvider);
      expect((await repo.sinaisAlarmeSalvos()).single.codigo, 'x');
    });

    test('deslogado: não busca', () async {
      c.read(conteudoDaContaProvider);
      await emitir(EstadoConta.deslogado);
      await _fluxo();
      expect(conteudo.chamadas, 0);
    });

    test('offline: não lança e mantém a cópia embutida', () async {
      conteudo.erro = Exception('offline');
      c.read(conteudoDaContaProvider);
      await emitir(EstadoConta.onboardingPendente);
      await _fluxo();
      expect(conteudo.chamadas, 2);
      final repo = c.read(conteudoRepositorioProvider);
      expect(await repo.sinaisAlarmeSalvos(), hasLength(3));
    });
  });

  group('perfil (nome da saudação)', () {
    test('ao entrar na conta, guarda o nome do servidor', () async {
      c.read(perfilDaContaProvider);
      await emitir(EstadoConta.pronto);
      await _fluxo();
      expect(leiturasPerfil, 1);
      expect(idsPerfil.last, 'u1');
      final id = c.read(pacienteIdAtualProvider)!;
      expect(
        await c.read(perfilLocalProvider).observarNome(id).first,
        'Marina Souza',
      );
    });

    test('deslogado: não busca', () async {
      c.read(perfilDaContaProvider);
      await emitir(EstadoConta.deslogado);
      await _fluxo();
      expect(leiturasPerfil, 0);
    });

    test('offline: não lança', () async {
      erroPerfil = Exception('offline');
      c.read(perfilDaContaProvider);
      await emitir(EstadoConta.pronto);
      await _fluxo();
      expect(leiturasPerfil, 1);
    });
  });

  group('médicos vinculados', () {
    test('conta pronta ao abrir: atualiza a lista e o retorno, que entra '
        'nos lembretes', () async {
      amb.tratamentoNoServidor = {
        'id': 't1',
        'medicamento': 'Semaglutida',
        'dose_texto': '0,5 mg',
        'frequencia': 'semanal',
        'dia_semana': 4,
        'horario': '20:00:00',
        'inicio': '2026-10-01',
      };
      amb.vinculos.ativos.add(
        medicoTeste('m1', 'Ana Ribeiro', retorno: DateTime(2026, 12, 15)),
      );
      c.read(lembretesDaContaProvider);
      c.read(medicosDaContaProvider);
      await emitir(EstadoConta.pronto);
      await _fluxo();
      await _fluxo();
      expect(amb.vinculos.listagens, 1);
      expect(await RetornoLocal(amb.banco).ler('u1'), DateTime(2026, 12, 15));
      expect(amb.notificacoes.ativos[IdsLembrete.retornoNoDia]?.quando.day, 15);
    });

    test('deslogado ou cadastro pendente: não busca', () async {
      c.read(medicosDaContaProvider);
      await emitir(EstadoConta.onboardingPendente);
      amb.conta.emitir(EstadoConta.deslogado);
      await _fluxo();
      expect(amb.vinculos.listagens, 0);
    });

    test('offline: não lança', () async {
      amb.vinculos.erroListar = Exception('offline');
      c.read(medicosDaContaProvider);
      await emitir(EstadoConta.pronto);
      await _fluxo();
      expect(amb.vinculos.listagens, 1);
    });
  });
}
