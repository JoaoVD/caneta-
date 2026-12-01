import 'dart:async';
import 'dart:ui' show AppLifecycleState;

import 'package:caneta_plus/dados/repositorios/conta_repositorio.dart';
import 'package:caneta_plus/dados/repositorios/conteudo_repositorio.dart';
import 'package:caneta_plus/dados/repositorios/perfil_repositorio.dart';
import 'package:caneta_plus/dados/repositorios/retorno_local.dart';
import 'package:caneta_plus/dados/repositorios/tratamento_repositorio.dart';
import 'package:caneta_plus/dados/conexao.dart';
import 'package:caneta_plus/inicializacao.dart';
import 'package:caneta_plus/notificacoes/lembretes.dart';
import 'package:caneta_plus/telas/onboarding/onboarding_controlador.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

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
  var leiturasPerfil = 0;
  Object? erroPerfil;

  setUp(() {
    leiturasPerfil = 0;
    erroPerfil = null;
    conteudo = ConteudoRemotoFalso();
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
        lerNomePerfilProvider.overrideWithValue(() async {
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
