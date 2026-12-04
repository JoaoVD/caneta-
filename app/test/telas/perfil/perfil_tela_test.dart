import 'package:caneta_plus/dados/repositorios/conta_repositorio.dart';
import 'package:caneta_plus/dados/repositorios/perfil_repositorio.dart';
import 'package:caneta_plus/telas/perfil/perfil_tela.dart';
import 'package:caneta_plus/tema/tema.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../dados/repositorios/conta_falsa.dart';
import '../registro_ajuda.dart';

Widget _app(ContaFalsa conta, {double escala = 1, String? nome}) =>
    ProviderScope(
      overrides: [
        contaRepositorioProvider.overrideWithValue(conta),
        if (nome != null)
          nomePerfilProvider.overrideWith((_) => Stream.value(nome)),
      ],
      child: MaterialApp.router(
        theme: temaCanetaPlus(),
        routerConfig: GoRouter(
          initialLocation: '/perfil',
          routes: [
            GoRoute(path: '/perfil', builder: (_, _) => const PerfilTela()),
            for (final r in ['/medicos', '/perfil/tratamento'])
              GoRoute(
                path: r,
                builder: (_, _) => Scaffold(body: Text('rota:$r')),
              ),
          ],
        ),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(escala)),
          child: child!,
        ),
      ),
    );

Future<void> _tocarSair(WidgetTester tester) async {
  final botao = find.text('Sair da conta');
  await tester.ensureVisible(botao);
  await tester.tap(botao);
  await tester.pumpAndSettle();
}

void main() {
  late ContaFalsa conta;

  setUp(() => conta = ContaFalsa(EstadoConta.pronto));

  testWidgets('Perfil mostra o nome da pessoa no cabeçalho', (tester) async {
    await tester.pumpWidget(_app(conta, nome: 'João Vitor'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'João Vitor'), findsOneWidget);
  });

  testWidgets('Perfil leva a Meus médicos', (tester) async {
    await tester.pumpWidget(_app(conta));
    expect(find.text('Perfil'), findsWidgets);
    await tester.tap(find.text('Meus médicos'));
    await tester.pumpAndSettle();
    expect(find.text('rota:/medicos'), findsOneWidget);
  });

  testWidgets('Perfil leva a Seu tratamento', (tester) async {
    await tester.pumpWidget(_app(conta));
    await tester.tap(find.text('Seu tratamento'));
    await tester.pumpAndSettle();
    expect(find.text('rota:/perfil/tratamento'), findsOneWidget);
  });

  group('sair da conta', () {
    testWidgets('com registros não enviados, avisa quantos serão perdidos; '
        'confirmar sai', (tester) async {
      conta.pendentes = 3;
      await tester.pumpWidget(_app(conta));
      await _tocarSair(tester);
      expect(find.text('Sair da conta?'), findsOneWidget);
      expect(
        find.text(
          'Você tem 3 registros ainda não enviados. Se sair agora, eles '
          'serão perdidos.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.widgetWithText(TextButton, 'Sair'));
      await tester.pumpAndSettle();
      expect(conta.chamadas, ['sair']);
    });

    testWidgets('um registro pendente: frase no singular', (tester) async {
      conta.pendentes = 1;
      await tester.pumpWidget(_app(conta));
      await _tocarSair(tester);
      expect(
        find.text(
          'Você tem 1 registro ainda não enviado. Se sair agora, ele será '
          'perdido.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('tudo enviado: não fala em perda; cancelar não sai', (
      tester,
    ) async {
      await tester.pumpWidget(_app(conta));
      await _tocarSair(tester);
      expect(find.text('Sair da conta?'), findsOneWidget);
      expect(find.textContaining('perdid'), findsNothing);
      expect(
        find.text('Seus registros continuam guardados na sua conta.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
      expect(conta.chamadas, isEmpty);
      expect(find.text('Sair da conta?'), findsNothing);
    });

    testWidgets('falha ao sair mostra a mensagem padrão', (tester) async {
      conta.erro = Exception('x');
      await tester.pumpWidget(_app(conta));
      await _tocarSair(tester);
      await tester.tap(find.widgetWithText(TextButton, 'Sair'));
      await tester.pumpAndSettle();
      expect(
        find.text('Não foi possível concluir. Tente de novo.'),
        findsOneWidget,
      );
    });
  });

  testWidgets('fonte a 200% em 320 px: sem estouro e alvos ≥ 44', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_app(conta, escala: 2));
    expect(tester.takeException(), isNull);
    await conferirAlvos(tester);
    await _tocarSair(tester);
    expect(tester.takeException(), isNull);
    await conferirAlvos(tester);
  });
}
