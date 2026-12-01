import 'package:caneta_plus/dados/repositorios/conta_repositorio.dart';
import 'package:caneta_plus/dados/repositorios/login_social.dart';
import 'package:caneta_plus/tema/tema.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Monta [tela] (o tamanho da janela vem de `tester.view`) em [rota] com um roteador mínimo; as outras rotas mostram
/// apenas o próprio caminho.
Widget appDeTeste({
  required Widget tela,
  required String rota,
  required ContaRepositorio conta,
  double escala = 1,
  bool googleConfigurado = true,
}) {
  final roteador = GoRouter(
    initialLocation: rota,
    routes: [
      GoRoute(path: rota, builder: (_, _) => tela),
      for (final r in ['/boas-vindas', '/entrar', '/criar-conta'])
        if (r != rota)
          GoRoute(
            path: r,
            builder: (_, _) => Scaffold(body: Text('rota:$r')),
          ),
    ],
  );
  return ProviderScope(
    overrides: [
      contaRepositorioProvider.overrideWithValue(conta),
      googleConfiguradoProvider.overrideWithValue(googleConfigurado),
    ],
    child: MaterialApp.router(
      theme: temaCanetaPlus(usarGoogleFonts: false),
      routerConfig: roteador,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(escala)),
        child: child!,
      ),
    ),
  );
}
