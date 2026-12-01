import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'dados/repositorios/conta_repositorio.dart';
import 'telas/boas_vindas/boas_vindas_tela.dart';
import 'telas/conta/criar_conta_tela.dart';
import 'telas/conta/entrar_tela.dart';

/// Tela provisória com o título da rota (as telas reais chegam nas próximas
/// tarefas).
class _TelaProvisoria extends StatelessWidget {
  const _TelaProvisoria(this.titulo);

  final String titulo;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(titulo)),
      body: Center(child: Text(titulo)),
    );
  }
}

GoRoute _rota(String caminho, String titulo) => GoRoute(
  path: caminho,
  builder: (context, estado) => _TelaProvisoria(titulo),
);

const _rotasPublicas = {'/boas-vindas', '/entrar', '/criar-conta'};

/// Para onde a conta manda quem está em [local]; `null` = pode ficar.
/// [estado] é `null` enquanto ainda não se sabe (carregando).
String? redirecionarPorConta(EstadoConta? estado, String local, int passo) {
  if (estado == null) return local == '/carregando' ? null : '/carregando';
  switch (estado) {
    case EstadoConta.deslogado:
      return _rotasPublicas.contains(local) ? null : '/boas-vindas';
    case EstadoConta.onboardingPendente:
      return local.startsWith('/onboarding/') ? null : '/onboarding/$passo';
    case EstadoConta.pronto:
      final deEntrada =
          _rotasPublicas.contains(local) ||
          local == '/carregando' ||
          local.startsWith('/onboarding/');
      return deEntrada ? '/hoje' : null;
  }
}

GoRouter rotas(Ref ref) {
  final conta = ValueNotifier<EstadoConta?>(null);
  ref.listen<AsyncValue<EstadoConta>>(estadoContaProvider, (_, novo) {
    conta.value = novo.value;
  }, fireImmediately: true);
  ref.onDispose(conta.dispose);

  return GoRouter(
    initialLocation: '/carregando',
    refreshListenable: conta,
    redirect: (context, estado) => redirecionarPorConta(
      conta.value,
      estado.matchedLocation,
      ref.read(passoOnboardingProvider),
    ),
    routes: [
      GoRoute(
        path: '/carregando',
        builder: (context, estado) =>
            const Scaffold(body: Center(child: CircularProgressIndicator())),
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
        builder: (context, estado) =>
            _TelaProvisoria('Onboarding ${estado.pathParameters['passo']}'),
      ),
      _rota('/hoje', 'Hoje'),
      _rota('/caneta', 'Caneta'),
      _rota('/sintomas', 'Sintomas'),
      _rota('/peso', 'Peso'),
      _rota('/agua', 'Água'),
      _rota('/medicos', 'Médicos'),
      _rota('/perfil', 'Perfil'),
      _rota('/em-breve', 'Em breve'),
    ],
  );
}

final rotasProvider = Provider<GoRouter>((ref) {
  final roteador = rotas(ref);
  ref.onDispose(roteador.dispose);
  return roteador;
});
