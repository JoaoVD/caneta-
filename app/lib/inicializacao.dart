import 'package:caneta_plus/dados/repositorios/editar_tratamento.dart';
import 'package:caneta_plus/dados/repositorios/biblioteca_repositorio.dart';
import 'package:caneta_plus/dados/repositorios/privacidade_repositorio.dart';
import 'package:caneta_plus/dados/repositorios/relatorios_repositorio.dart';

import 'dart:async';

import 'package:caneta_plus/dados/repositorios/assinatura_repositorio.dart';

import 'dart:developer' as dev;

import 'package:caneta_plus/dados/conexao.dart';
import 'package:caneta_plus/dados/local/banco.dart';
import 'package:caneta_plus/dados/providers.dart';
import 'package:caneta_plus/dados/repositorios/conta_repositorio.dart';
import 'package:caneta_plus/dados/repositorios/conteudo_repositorio.dart';
import 'package:caneta_plus/dados/repositorios/onboarding_remoto.dart';
import 'package:caneta_plus/dados/repositorios/perfil_repositorio.dart';
import 'package:caneta_plus/dados/repositorios/lembretes_habitos_repositorio.dart';
import 'package:caneta_plus/dados/repositorios/tratamento_repositorio.dart';
import 'package:caneta_plus/dados/repositorios/rotina_repositorio.dart';
import 'package:caneta_plus/dados/repositorios/vinculos_repositorio.dart';
import 'package:caneta_plus/dados/sync/gatilhos.dart';
import 'package:caneta_plus/dados/sync/historico.dart';
import 'package:caneta_plus/dados/sync/remoto.dart';
import 'package:caneta_plus/dados/sync/sincronizador.dart';
import 'package:caneta_plus/notificacoes/lembretes_providers.dart';
import 'package:caneta_plus/notificacoes/plugin_local.dart';
import 'package:caneta_plus/telas/onboarding/onboarding_controlador.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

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

/// Lembretes conforme a conta: ao ficar `pronto` (ao abrir o app ou ao fim
/// do onboarding), atualiza o tratamento ativo do servidor (se houver
/// conexão; senão usa o guardado) e reagenda; a cada volta do segundo plano
/// com a conta pronta, reagenda de novo (a lista agendada nunca acaba
/// enquanto o app é usado); ao sair, cancela todos.
final lembretesDaContaProvider = Provider<void>((ref) {
  Future<void> seguro(String o, Future<void> Function() acao) async {
    try {
      await acao();
    } catch (e) {
      dev.log('Falha em $o: ${e.runtimeType}', name: 'caneta');
    }
  }

  ref.listen<EstadoConta?>(estadoContaProvider.select((e) => e.value), (
    antes,
    agora,
  ) {
    if (agora == EstadoConta.pronto && antes != EstadoConta.pronto) {
      unawaited(
        seguro('lembretes', () async {
          final id = ref.read(usuarioAtualProvider)();
          if (id != null) {
            await ref
                .read(tratamentoLocalProvider)
                .atualizar(
                  id,
                  ref.read(lerTratamentoAtivoProvider),
                  aindaAtual: () => ref.read(usuarioAtualProvider)() == id,
                );
          }
          await ref.read(reagendarLembretesProvider)();
        }),
      );
    } else if (agora == EstadoConta.deslogado) {
      unawaited(
        seguro('lembretes', () => ref.read(cancelarLembretesDaContaProvider)()),
      );
    }
  }, fireImmediately: true);

  ref.listen(validadeLembretesRefeicoesProvider, (_, depois) {
    if (depois is! AsyncData<DateTime?> ||
        depois.isLoading ||
        ref.read(estadoContaProvider).value != EstadoConta.pronto) {
      return;
    }
    final id = ref.read(usuarioAtualProvider)();
    if (id == null) return;
    unawaited(
      seguro('lembretes de refeições', () async {
        final preferencias = await ref
            .read(lembretesHabitosLocalProvider)
            .ler(id);
        if (ref.read(usuarioAtualProvider)() == id &&
            preferencias.refeicoes.ativo) {
          await ref.read(reagendarLembretesProvider)();
        }
      }),
    );
  });

  final voltas = ref.watch(cicloDeVidaProvider).listen((s) {
    if (s != AppLifecycleState.resumed) return;
    if (ref.read(estadoContaProvider).value != EstadoConta.pronto) return;
    ref.invalidate(validadeLembretesRefeicoesProvider);
    unawaited(
      seguro('lembretes', () => ref.read(reagendarLembretesProvider)()),
    );
  });
  ref.onDispose(voltas.cancel);
});

/// Leitura do histórico no servidor. Preenchido em `main`.
final historicoRemotoProvider = Provider<HistoricoRemoto>(
  (ref) => throw UnimplementedError('historicoRemotoProvider não configurado'),
);

/// Histórico recente (reinstalação, outro aparelho): quando a conta fica
/// `pronto` (ao abrir o app ou ao fim do onboarding), baixa do servidor as
/// aplicações, pesos, água e sintomas do paciente atual, mescla no aparelho
/// sem sobrescrever o que espera envio e reagenda os lembretes. Sem
/// internet, fica o que há no aparelho; nunca lança erro.
final historicoDaContaProvider = Provider<void>((ref) {
  ref.listen<EstadoConta?>(estadoContaProvider.select((e) => e.value), (
    antes,
    agora,
  ) {
    if (agora != EstadoConta.pronto || antes == EstadoConta.pronto) return;
    final id = ref.read(usuarioAtualProvider)();
    if (id == null) return;
    unawaited(() async {
      try {
        final baixar = BaixarHistorico(
          ref.read(bancoLocalProvider),
          ref.read(historicoRemotoProvider),
          agora: ref.read(relogioProvider),
        );
        final mesclou = await baixar(
          id,
          aindaAtual: () => ref.read(usuarioAtualProvider)() == id,
        );
        if (mesclou) await ref.read(reagendarLembretesProvider)();
      } catch (e) {
        dev.log('Falha no histórico: ${e.runtimeType}', name: 'caneta');
      }
    }());
  }, fireImmediately: true);
});

/// Sinais de alarme e parâmetros: ao entrar na conta (ou abrir o app já
/// logado), busca a versão do servidor e guarda no aparelho. Sem internet,
/// fica a cópia guardada (ou a embutida); nunca lança erro.
final conteudoDaContaProvider = Provider<void>((ref) {
  ref.listen<EstadoConta?>(estadoContaProvider.select((e) => e.value), (
    antes,
    agora,
  ) {
    final logado = agora != null && agora != EstadoConta.deslogado;
    final estavaLogado = antes != null && antes != EstadoConta.deslogado;
    if (logado && !estavaLogado) {
      unawaited(ref.read(conteudoRepositorioProvider).atualizar());
    }
  }, fireImmediately: true);
});

/// Nome do perfil (saudação da tela Hoje): ao entrar na conta (ou abrir o
/// app já logado), lê `perfis` uma vez e guarda no aparelho. Sem internet,
/// fica o guardado (ou nenhum); nunca lança erro.
final perfilDaContaProvider = Provider<void>((ref) {
  ref.listen<EstadoConta?>(estadoContaProvider.select((e) => e.value), (
    antes,
    agora,
  ) {
    final logado = agora != null && agora != EstadoConta.deslogado;
    final estavaLogado = antes != null && antes != EstadoConta.deslogado;
    final id = ref.read(usuarioAtualProvider)();
    if (logado && !estavaLogado && id != null) {
      unawaited(
        ref
            .read(perfilLocalProvider)
            .atualizar(
              id,
              ref.read(lerNomePerfilProvider),
              aindaAtual: () => ref.read(usuarioAtualProvider)() == id,
            ),
      );
    }
  }, fireImmediately: true);
});

/// Médicos vinculados: quando a conta fica `pronto` (ao abrir o app ou ao
/// fim do onboarding), ao retomar ou recuperar conexão, busca o retorno e guarda no
/// aparelho; um retorno novo reagenda os lembretes. Sem internet, fica a
/// lista guardada; nunca lança erro.
final medicosDaContaProvider = Provider<void>((ref) {
  void atualizar() {
    if (ref.read(estadoContaProvider).value == EstadoConta.pronto) {
      unawaited(ref.read(vinculosRepositorioProvider).atualizar());
    }
  }

  ref.listen<EstadoConta?>(estadoContaProvider.select((e) => e.value), (
    antes,
    agora,
  ) {
    if (agora == EstadoConta.pronto && antes != EstadoConta.pronto) {
      atualizar();
    }
  }, fireImmediately: true);

  ref.listen(semConexaoProvider, (antes, agora) {
    if (antes?.value == true && agora.value == false) atualizar();
  });
  final voltas = ref.watch(cicloDeVidaProvider).listen((estado) {
    if (estado == AppLifecycleState.resumed) atualizar();
  });
  ref.onDispose(voltas.cancel);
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
    privacidadeRepositorioProvider.overrideWithValue(
      PrivacidadeRepositorio(cliente),
    ),
    lerArtigosProvider.overrideWithValue(lerArtigosSupabase(cliente)),
    encerrarTratamentoRemotoProvider.overrideWithValue((id) async {
      final paciente = usuario();
      if (paciente == null) throw StateError('Conta indisponível');
      await cliente.rpc('encerrar_tratamento_registrado', params: {'p_id': id});
      if (usuario() != paciente) return;
      await container.read(tratamentoLocalProvider).limpar(paciente);
      await container.read(reagendarLembretesProvider)();
    }),
    onboardingRemotoProvider.overrideWithValue(
      OnboardingRemotoSupabase(cliente),
    ),
    vinculosRemotoProvider.overrideWithValue(VinculosRemotoSupabase(cliente)),
    rodadaSyncProvider.overrideWithValue(sincronizador.sincronizar),
    pluginNotificacoesProvider.overrideWithValue(PluginNotificacoesLocal()),
    fusoHorarioProvider.overrideWithValue(fusoDoAparelho),
    lerTratamentoAtivoProvider.overrideWithValue(
      lerTratamentoAtivoSupabase(cliente),
    ),
    conteudoRemotoProvider.overrideWithValue(ConteudoRemotoSupabase(cliente)),
    historicoRemotoProvider.overrideWithValue(HistoricoRemotoSupabase(cliente)),
    lerNomePerfilProvider.overrideWithValue(lerNomePerfilSupabase(cliente)),
    assinaturaRepositorioProvider.overrideWithValue(
      AssinaturaRepositorio(cliente),
    ),
    lerRotinaProvider.overrideWithValue(lerRotinaSupabase(cliente)),
    relatoriosRepositorioProvider.overrideWithValue(
      RelatoriosRepositorio(cliente),
    ),
    aposRegistroProvider.overrideWith(
      (ref) =>
          () => ref.read(gatilhosSyncProvider).aposRegistro(),
    ),
  ];
  container = ProviderContainer(overrides: overrides);
  container.read(gatilhosSyncProvider);
  container.read(lembretesDaContaProvider);
  container.read(conteudoDaContaProvider);
  container.read(perfilDaContaProvider);
  container.read(medicosDaContaProvider);
  container.read(historicoDaContaProvider);
  return container;
}
