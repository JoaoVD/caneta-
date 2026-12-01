import 'package:caneta_plus/dados/repositorios/conta_repositorio.dart';
import 'package:caneta_plus/rotas.dart';
import 'package:caneta_plus/tema/tema.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'dados/repositorios/conta_falsa.dart';

Future<void> _abrir(WidgetTester tester, ContaFalsa conta) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [contaRepositorioProvider.overrideWithValue(conta)],
      child: Consumer(
        builder: (context, ref, _) => MaterialApp.router(
          theme: temaCanetaPlus(usarGoogleFonts: false),
          routerConfig: ref.watch(rotasProvider),
        ),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  group('redirecionarPorConta', () {
    const rotasPublicas = ['/boas-vindas', '/entrar', '/criar-conta'];

    test('estado desconhecido espera em /carregando', () {
      expect(redirecionarPorConta(null, '/boas-vindas', 1), '/carregando');
      expect(redirecionarPorConta(null, '/hoje', 1), '/carregando');
      expect(redirecionarPorConta(null, '/carregando', 1), isNull);
    });

    test('deslogado só vê as telas públicas', () {
      for (final r in rotasPublicas) {
        expect(
          redirecionarPorConta(EstadoConta.deslogado, r, 1),
          isNull,
          reason: r,
        );
      }
      for (final r in ['/hoje', '/perfil', '/onboarding/2', '/carregando']) {
        expect(
          redirecionarPorConta(EstadoConta.deslogado, r, 1),
          '/boas-vindas',
          reason: r,
        );
      }
    });

    test('onboardingPendente vai para o passo salvo', () {
      for (final r in [...rotasPublicas, '/hoje', '/carregando', '/perfil']) {
        expect(
          redirecionarPorConta(EstadoConta.onboardingPendente, r, 3),
          '/onboarding/3',
          reason: r,
        );
      }
      expect(
        redirecionarPorConta(
          EstadoConta.onboardingPendente,
          '/onboarding/2',
          3,
        ),
        isNull,
      );
    });

    test('pronto vai para /hoje e sai das telas de entrada', () {
      for (final r in [...rotasPublicas, '/onboarding/1', '/carregando']) {
        expect(
          redirecionarPorConta(EstadoConta.pronto, r, 1),
          '/hoje',
          reason: r,
        );
      }
      for (final r in ['/hoje', '/caneta', '/perfil']) {
        expect(
          redirecionarPorConta(EstadoConta.pronto, r, 1),
          isNull,
          reason: r,
        );
      }
    });
  });

  group('roteador', () {
    testWidgets('espera o estado e mostra o carregando', (tester) async {
      await _abrir(tester, ContaFalsa());
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('cada estado de conta leva à tela certa', (tester) async {
      final conta = ContaFalsa();
      await _abrir(tester, conta);

      conta.emitir(EstadoConta.deslogado);
      await tester.pumpAndSettle();
      expect(find.text('Sua caneta, acompanhada de perto.'), findsOneWidget);

      conta.emitir(EstadoConta.onboardingPendente);
      await tester.pumpAndSettle();
      expect(find.text('Onboarding 1'), findsWidgets);

      conta.emitir(EstadoConta.pronto);
      await tester.pumpAndSettle();
      expect(find.text('Hoje'), findsWidgets);

      conta.emitir(EstadoConta.deslogado);
      await tester.pumpAndSettle();
      expect(find.text('Sua caneta, acompanhada de perto.'), findsOneWidget);
    });
  });
}
