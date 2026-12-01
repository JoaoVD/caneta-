import 'dart:async';
import 'dart:ui' show AppLifecycleState;

import 'package:caneta_plus/dados/repositorios/conta_repositorio.dart';
import 'package:caneta_plus/inicializacao.dart';
import 'package:caneta_plus/telas/onboarding/onboarding_controlador.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'telas/onboarding/onboarding_falsos.dart';

Future<void> _fluxo() => Future<void>.delayed(const Duration(milliseconds: 10));

void main() {
  late AmbienteOnboarding amb;
  late StreamController<List<ConnectivityResult>> conexao;
  late StreamController<AppLifecycleState> ciclo;
  late int rodadas;
  late ProviderContainer c;

  setUp(() {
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
}
