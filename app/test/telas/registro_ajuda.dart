import 'package:caneta_plus/app.dart';
import 'package:caneta_plus/dados/local/banco.dart';
import 'package:caneta_plus/dados/providers.dart';
import 'package:caneta_plus/dados/repositorios/conta_repositorio.dart';
import 'package:caneta_plus/dados/repositorios/conteudo_repositorio.dart';
import 'package:caneta_plus/tema/tema.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../dados/repositorios/conta_falsa.dart';
import '../dados/repositorios/conteudo_falso.dart';

/// Terça, 01/12/2026, 10h.
final agoraTeste = DateTime(2026, 12, 1, 10);

/// Banco em memória do paciente `u1`, sem internet.
class AmbienteRegistro {
  final banco = BancoLocal.emMemoria(pacienteAtual: () => 'u1');
  final remoto = ConteudoRemotoFalso()..erro = Exception('sem internet');
  var avisos = 0;
}

/// O banco em memória responde fora do relógio falso dos testes de widget.
Future<void> esperarBanco(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 30)),
  );
  await tester.pump();
  await tester.pump();
}

/// Abre [tela] em [rota], vinda de `/hoje` (com voltar).
Future<void> abrirRegistro(
  WidgetTester tester,
  AmbienteRegistro amb, {
  required String rota,
  required Widget tela,
  double escala = 1,
  Size tamanho = const Size(390, 844),
  List<Override> extras = const [],
}) async {
  tester.view.physicalSize = tamanho;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final roteador = GoRouter(
    initialLocation: '/hoje',
    routes: [
      GoRoute(
        path: '/hoje',
        builder: (_, _) => const Scaffold(body: Text('rota:/hoje')),
      ),
      GoRoute(path: rota, builder: (_, _) => tela),
    ],
  );
  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        bancoLocalProvider.overrideWithValue(amb.banco),
        usuarioAtualProvider.overrideWithValue(() => 'u1'),
        contaRepositorioProvider.overrideWithValue(
          ContaFalsa(EstadoConta.pronto),
        ),
        relogioProvider.overrideWithValue(() => agoraTeste),
        aposRegistroProvider.overrideWithValue(() => amb.avisos++),
        conteudoRemotoProvider.overrideWithValue(amb.remoto),
        ...extras,
      ],
      child: MaterialApp.router(
        theme: temaCanetaPlus(usarGoogleFonts: false),
        locale: idiomaApp,
        supportedLocales: const [idiomaApp],
        localizationsDelegates: traducoesApp,
        routerConfig: roteador,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(escala)),
          child: child!,
        ),
      ),
    ),
  );
  roteador.push(rota);
  await tester.pumpAndSettle();
  await esperarBanco(tester);
  await tester.pumpAndSettle();
}

/// Desmonta a tela e deixa o drift fechar as consultas observadas.
Future<void> fecharRegistro(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
}

void testeRegistro(String nome, Future<void> Function(WidgetTester) corpo) =>
    testWidgets(nome, (tester) async {
      await corpo(tester);
      await fecharRegistro(tester);
    });

Future<void> tocar(WidgetTester tester, Finder alvo) async {
  await tester.scrollUntilVisible(
    alvo,
    100,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
  await tester.tap(alvo);
  await tester.pump();
  await esperarBanco(tester);
}

/// Todos os alvos de toque na tela têm pelo menos 44 x 44 (iOS).
Future<void> conferirAlvos(WidgetTester tester) async {
  final semantica = tester.ensureSemantics();
  await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
  semantica.dispose();
}
