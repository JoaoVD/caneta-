import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Tela provisória com o título da rota (as telas reais chegam nas próximas
/// tarefas). Redirecionamentos por sessão entram na Task 5.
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

GoRouter rotas(Ref ref) {
  return GoRouter(
    initialLocation: '/boas-vindas',
    routes: [
      _rota('/boas-vindas', 'Boas-vindas'),
      _rota('/entrar', 'Entrar'),
      _rota('/criar-conta', 'Criar conta'),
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
