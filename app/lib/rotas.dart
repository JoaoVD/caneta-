import 'telas/perfil/biblioteca_tela.dart';
import 'telas/perfil/lembretes_tela.dart';
import 'telas/perfil/privacidade_tela.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'dados/repositorios/conta_repositorio.dart';
import 'telas/caneta/caneta_tela.dart';
import 'telas/carregando/carregando_tela.dart';
import 'telas/agua/agua_tela.dart';
import 'telas/boas_vindas/boas_vindas_tela.dart';
import 'telas/conta/criar_conta_tela.dart';
import 'telas/conta/entrar_tela.dart';
import 'telas/hoje/hoje_tela.dart';
import 'telas/medicos/medicos_tela.dart';
import 'telas/onboarding/onboarding_controlador.dart';
import 'telas/onboarding/onboarding_tela.dart';
import 'telas/perfil/editar_tratamento_tela.dart';
import 'telas/perfil/perfil_tela.dart';
import 'telas/peso/peso_tela.dart';
import 'telas/sintomas/sintomas_tela.dart';
import 'telas/rotina/alimentacao_tela.dart';
import 'telas/rotina/treino_tela.dart';
import 'telas/relatorios/relatorios_tela.dart';
import 'telas/assinatura/assinatura_tela.dart';

const _rotasPublicas = {'/boas-vindas', '/entrar', '/criar-conta'};

/// Para onde a conta manda quem está em [local]; `null` = pode ficar.
/// [estado] é `null` enquanto ainda não se sabe (carregando). [passo] é o
/// passo salvo do onboarding; com [onboardingEmAndamento], mesmo a conta
/// `pronto` termina os passos que faltam (6 e 7).
String? redirecionarPorConta(
  EstadoConta? estado,
  String local,
  int passo, {
  bool onboardingEmAndamento = false,
}) {
  if (estado == null) return local == '/carregando' ? null : '/carregando';
  final noOnboarding = local.startsWith('/onboarding/');
  switch (estado) {
    case EstadoConta.deslogado:
      return _rotasPublicas.contains(local) ? null : '/boas-vindas';
    case EstadoConta.onboardingPendente:
      return noOnboarding ? null : '/onboarding/$passo';
    case EstadoConta.pronto:
      if (onboardingEmAndamento) {
        return noOnboarding ? null : '/onboarding/$passo';
      }
      final deEntrada =
          _rotasPublicas.contains(local) ||
          local == '/carregando' ||
          noOnboarding;
      return deEntrada ? '/hoje' : null;
  }
}

GoRouter rotas(Ref ref) {
  final conta = ValueNotifier<EstadoConta?>(null);
  ref.listen<AsyncValue<EstadoConta>>(estadoContaProvider, (_, novo) {
    conta.value = novo.value;
  }, fireImmediately: true);
  // O passo salvo e o fim do onboarding também mudam o destino.
  final onboarding = ValueNotifier<int>(0);
  ref.listen(onboardingProvider, (_, _) => onboarding.value++);
  ref.onDispose(conta.dispose);
  ref.onDispose(onboarding.dispose);

  return GoRouter(
    initialLocation: '/carregando',
    refreshListenable: Listenable.merge([conta, onboarding]),
    redirect: (context, estado) {
      final atual = conta.value;
      final local = estado.matchedLocation;
      // Logado: espera o passo salvo carregar antes de decidir o destino.
      if (atual != null &&
          atual != EstadoConta.deslogado &&
          !ref.read(onboardingProvider).hasValue) {
        return local == '/carregando' ? null : '/carregando';
      }
      return redirecionarPorConta(
        atual,
        local,
        ref.read(passoOnboardingProvider),
        onboardingEmAndamento: ref.read(onboardingEmAndamentoProvider),
      );
    },
    routes: [
      GoRoute(
        path: '/carregando',
        builder: (context, estado) => const CarregandoTela(),
      ),
      GoRoute(
        path: '/boas-vindas',
        builder: (context, estado) => const BoasVindasTela(),
      ),
      GoRoute(
        path: '/entrar',
        builder: (context, estado) => const EntrarTela(),
      ),
      GoRoute(
        path: '/criar-conta',
        builder: (context, estado) => const CriarContaTela(),
      ),
      GoRoute(
        path: '/onboarding/:passo',
        builder: (context, estado) => const OnboardingTela(),
      ),
      GoRoute(
        path: '/hoje',
        builder: (_, _) => const HojeTela(),
        routes: [
          GoRoute(path: 'caneta', builder: (_, _) => const CanetaTela()),
        ],
      ),
      GoRoute(path: '/caneta', redirect: (_, _) => '/hoje/caneta'),
      GoRoute(
        path: '/sintomas',
        builder: (context, estado) => const SintomasTela(),
      ),
      GoRoute(path: '/peso', builder: (context, estado) => const PesoTela()),
      GoRoute(path: '/agua', builder: (context, estado) => const AguaTela()),
      GoRoute(
        path: '/medicos',
        builder: (context, estado) => const MedicosTela(),
      ),
      GoRoute(
        path: '/perfil',
        builder: (context, estado) => const PerfilTela(),
      ),
      GoRoute(
        path: '/perfil/lembretes',
        builder: (_, _) => const LembretesTela(),
      ),
      GoRoute(
        path: '/perfil/privacidade',
        builder: (_, _) => const PrivacidadeTela(),
      ),
      GoRoute(path: '/biblioteca', builder: (_, _) => const BibliotecaTela()),
      GoRoute(path: '/assinatura', builder: (_, _) => const AssinaturaTela()),
      GoRoute(path: '/relatorios', builder: (_, _) => const RelatoriosTela()),
      GoRoute(
        path: '/perfil/tratamento',
        builder: (context, estado) => const EditarTratamentoTela(),
      ),
      GoRoute(
        path: '/comer',
        builder: (context, estado) => AlimentacaoTela(
          sugerirNausea: estado.uri.queryParameters['nausea'] == '1',
        ),
      ),
      GoRoute(
        path: '/treino',
        builder: (context, estado) => const TreinoTela(),
      ),
    ],
  );
}

final rotasProvider = Provider<GoRouter>((ref) {
  final roteador = rotas(ref);
  ref.onDispose(roteador.dispose);
  return roteador;
});
