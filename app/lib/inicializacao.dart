import 'dart:async';

import 'package:caneta_plus/dados/local/banco.dart';
import 'package:caneta_plus/dados/providers.dart';
import 'package:caneta_plus/dados/repositorios/conta_repositorio.dart';
import 'package:caneta_plus/dados/repositorios/onboarding_remoto.dart';
import 'package:caneta_plus/dados/sync/gatilhos.dart';
import 'package:caneta_plus/dados/sync/remoto.dart';
import 'package:caneta_plus/dados/sync/sincronizador.dart';
import 'package:caneta_plus/telas/onboarding/onboarding_controlador.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Mudanças de conexão (testes injetam um stream).
final conectividadeProvider = Provider<Stream<List<ConnectivityResult>>>(
  (ref) => Connectivity().onConnectivityChanged,
);

/// Ciclo de vida do app (abrir, voltar do segundo plano).
final cicloDeVidaProvider = Provider<Stream<AppLifecycleState>>((ref) {
  final saida = StreamController<AppLifecycleState>.broadcast();
  final ouvinte = AppLifecycleListener(onStateChange: saida.add);
  ref.onDispose(() {
    ouvinte.dispose();
    saida.close();
  });
  return saida.stream;
});

/// Uma rodada do `Sincronizador` do app. Preenchido em `main`.
final rodadaSyncProvider = Provider<Future<void> Function()>(
  (ref) => throw UnimplementedError('rodadaSyncProvider não configurado'),
);

/// Envio liberado só depois do consentimento de uso do app (LGPD): conta
/// `pronto` ou onboarding já passou do passo 1.
final syncLiberadoProvider = Provider<bool>((ref) {
  final estado = ref.watch(estadoContaProvider).value;
  if (estado == EstadoConta.pronto) return true;
  if (estado != EstadoConta.onboardingPendente) return false;
  return (ref.watch(onboardingProvider).value?.passo ?? 1) > 1;
});

/// Sincroniza se liberado; senão não faz nada (a fila espera).
final sincronizarAppProvider = Provider<Future<void> Function()>(
  (ref) => () async {
    if (!ref.read(syncLiberadoProvider)) return;
    await ref.read(rodadaSyncProvider)();
  },
);

/// Os gatilhos do app (abrir, voltar, conexão, registro novo e liberação),
/// todos passando pela trava de [syncLiberadoProvider].
final gatilhosSyncProvider = Provider<GatilhosSync>((ref) {
  final gatilhos = GatilhosSync(
    conectividade: ref.watch(conectividadeProvider),
    ciclo: ref.watch(cicloDeVidaProvider),
    sincronizar: ref.read(sincronizarAppProvider),
  )..iniciar();
  ref.listen<bool>(syncLiberadoProvider, (antes, agora) {
    if (agora && antes != true) gatilhos.aposRegistro();
  });
  ref.onDispose(gatilhos.parar);
  return gatilhos;
});

/// Monta o container do app: um [BancoLocal], um [Sincronizador] e a conta
/// no Supabase, com a sincronização ligada.
ProviderContainer criarContainerDoApp(SupabaseClient cliente) {
  String? usuario() => cliente.auth.currentUser?.id;
  final banco = BancoLocal.arquivo(pacienteAtual: () => usuario() ?? '');
  final sincronizador = Sincronizador(
    banco,
    RemotoSupabase(cliente),
    pacienteAtual: () => usuario() ?? '',
  );
  late final ProviderContainer container;
  final conta = ContaRepositorioSupabase(
    cliente,
    banco,
    sincronizar: () => container.read(sincronizarAppProvider)(),
  );
  final overrides = <Override>[
    bancoLocalProvider.overrideWithValue(banco),
    usuarioAtualProvider.overrideWithValue(usuario),
    contaRepositorioProvider.overrideWithValue(conta),
    onboardingRemotoProvider.overrideWithValue(
      OnboardingRemotoSupabase(cliente),
    ),
    vincularMedicoProvider.overrideWithValue(vincularMedicoSupabase(cliente)),
    rodadaSyncProvider.overrideWithValue(sincronizador.sincronizar),
    aposRegistroProvider.overrideWith(
      (ref) =>
          () => ref.read(gatilhosSyncProvider).aposRegistro(),
    ),
  ];
  container = ProviderContainer(overrides: overrides);
  container.read(gatilhosSyncProvider);
  return container;
}
