import 'package:caneta_plus/telas/perfil/perfil_tela.dart';
import 'package:caneta_plus/tema/tema.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../registro_ajuda.dart';

Widget _app({double escala = 1}) => MaterialApp.router(
  theme: temaCanetaPlus(usarGoogleFonts: false),
  routerConfig: GoRouter(
    initialLocation: '/perfil',
    routes: [
      GoRoute(path: '/perfil', builder: (_, _) => const PerfilTela()),
      GoRoute(
        path: '/medicos',
        builder: (_, _) => const Scaffold(body: Text('rota:/medicos')),
      ),
    ],
  ),
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context)
        .copyWith(textScaler: TextScaler.linear(escala)),
    child: child!,
  ),
);

void main() {
  testWidgets('Perfil leva a Meus médicos', (tester) async {
    await tester.pumpWidget(_app());
    expect(find.text('Perfil'), findsWidgets);
    await tester.tap(find.text('Meus médicos'));
    await tester.pumpAndSettle();
    expect(find.text('rota:/medicos'), findsOneWidget);
  });

  testWidgets('fonte a 200% em 320 px: sem estouro e alvos ≥ 44', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_app(escala: 2));
    expect(tester.takeException(), isNull);
    await conferirAlvos(tester);
  });
}
