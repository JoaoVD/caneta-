import 'package:caneta_plus/dados/repositorios/onboarding_remoto.dart';
import 'package:caneta_plus/telas/onboarding/onboarding_controlador.dart';
import 'package:caneta_plus/telas/onboarding/onboarding_tela.dart';
import 'package:caneta_plus/telas/onboarding/passo_tratamento.dart';
import 'package:caneta_plus/tema/tema.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'onboarding_falsos.dart';

/// Avança o controlador (fora da tela) até [passo], gravando no cache.
Future<void> _prepararAte(AmbienteOnboarding amb, int passo) async {
  final c = ProviderContainer(overrides: amb.overrides);
  final ctl = c.read(onboardingProvider.notifier);
  await c.read(onboardingProvider.future);
  final etapas = <Future<void> Function()>[
    ctl.aceitarConsentimento,
    () => ctl.salvarDados(dadosValidos),
    () => ctl.salvarTratamento(tratamentoValido),
    () => ctl.salvarAlimentacao(alimentacaoValida),
    () => ctl.salvarTreino(treinoValido),
    ctl.pularMedico,
  ];
  for (var i = 0; i < passo - 1; i++) {
    await etapas[i]();
  }
  c.dispose();
  amb.remoto.chamadas.clear();
}

Future<void> _abrir(
  WidgetTester tester,
  AmbienteOnboarding amb, {
  double escala = 1,
  Size tamanho = const Size(390, 844),
}) async {
  tester.view.physicalSize = tamanho;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: amb.overrides,
      child: MaterialApp(
        theme: temaCanetaPlus(usarGoogleFonts: false),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(escala)),
          child: child!,
        ),
        home: const OnboardingTela(),
      ),
    ),
  );
  // O banco em memória responde fora do relógio falso dos testes de widget.
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 20)),
  );
  await tester.pumpAndSettle();
}

Future<void> _tocar(WidgetTester tester, Finder alvo) async {
  await tester.ensureVisible(alvo);
  await tester.pumpAndSettle();
  await tester.tap(alvo);
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 20)),
  );
  await tester.pumpAndSettle();
}

Future<void> _digitar(WidgetTester tester, String rotulo, String texto) async {
  final campo = find.byKey(ValueKey('campo:$rotulo'));
  await tester.ensureVisible(campo);
  await tester.enterText(campo, texto);
}

Finder _continuar() => find.widgetWithText(FilledButton, 'Continuar');

void main() {
  late AmbienteOnboarding amb;

  setUp(() => amb = AmbienteOnboarding());
  tearDown(() => amb.banco.close());

  group('passo 1: consentimento', () {
    testWidgets('não avança sem marcar o consentimento', (tester) async {
      await _abrir(tester, amb);
      expect(find.text('Passo 1 de 7'), findsOneWidget);
      await _tocar(tester, _continuar());
      expect(find.text('Marque a caixa para continuar.'), findsOneWidget);
      expect(find.byIcon(Icons.error_outline), findsOneWidget);
      expect(amb.remoto.chamadas, isEmpty);
      expect(find.text('Passo 1 de 7'), findsOneWidget);
    });

    testWidgets('marcado: registra e vai ao passo 2', (tester) async {
      await _abrir(tester, amb);
      await _tocar(tester, find.byType(Checkbox));
      await _tocar(tester, _continuar());
      expect(amb.remoto.de('consentimento'), hasLength(1));
      expect(find.text('Passo 2 de 7'), findsOneWidget);
    });

    testWidgets('offline: mostra a mensagem e fica no passo 1', (tester) async {
      amb.remoto.erros['consentimento'] = const ErroOnboarding.semConexao();
      await _abrir(tester, amb);
      await _tocar(tester, find.byType(Checkbox));
      await _tocar(tester, _continuar());
      expect(
        find.text('Sem conexão. Tente de novo quando estiver online.'),
        findsOneWidget,
      );
      expect(find.text('Passo 1 de 7'), findsOneWidget);
    });
  });

  testWidgets('passo 2: menor de 18 vê o aviso e não avança', (tester) async {
    await _prepararAte(amb, 2);
    await _abrir(tester, amb);
    expect(find.text('Passo 2 de 7'), findsOneWidget);
    await _tocar(tester, find.text('Feminino'));
    await _digitar(tester, 'Data de nascimento', '01/12/2008');
    await _digitar(tester, 'Altura (cm)', '160');
    await _digitar(tester, 'Peso atual (kg)', '60,5');
    await _tocar(tester, _continuar());
    expect(find.text('O Caneta+ é para maiores de 18 anos.'), findsOneWidget);
    expect(amb.remoto.de('paciente'), isEmpty);
    expect(find.text('Passo 2 de 7'), findsOneWidget);
  });

  testWidgets('passo 2: peso e cintura com as regras do registro de peso', (
    tester,
  ) async {
    await _prepararAte(amb, 2);
    await _abrir(tester, amb);
    await _tocar(tester, find.text('Feminino'));
    await _digitar(tester, 'Data de nascimento', '01/12/1990');
    await _digitar(tester, 'Altura (cm)', '160');
    // Duas casas: o servidor arredondaria em silêncio; aqui é recusado.
    await _digitar(tester, 'Peso atual (kg)', '84,65');
    await _digitar(tester, 'Cintura (cm, opcional)', '300');
    await _tocar(tester, _continuar());
    expect(find.text('Informe um peso entre 30 e 400 kg.'), findsOneWidget);
    expect(find.text('Informe uma cintura entre 40 e 250 cm.'), findsOneWidget);
    expect(amb.remoto.de('paciente'), isEmpty);
  });

  group('passo 3: tratamento', () {
    testWidgets('textos iguais aos da tela aprovada e dose sem valor', (
      tester,
    ) async {
      await _prepararAte(amb, 3);
      await _abrir(tester, amb);
      for (final t in [
        'Passo 3 de 7',
        'Seu tratamento',
        'Usamos isso só para lembrar você das aplicações. Nada aqui muda sua '
            'prescrição.',
        'Qual medicamento você usa?',
        'Semaglutida',
        'Tirzepatida',
        'Liraglutida',
        'Outro',
        'Dose atual prescrita',
        'Copie da sua receita. O app nunca sugere nem altera doses.',
        'Frequência',
        'Semanal',
        'Diária',
        'Horário',
        'Quando você começou?',
        'Continuar',
      ]) {
        expect(find.text(t), findsOneWidget, reason: t);
      }
      final dose = tester.widget<TextFormField>(
        find.byKey(const ValueKey('campo:Dose atual prescrita')),
      );
      expect(dose.controller!.text, isEmpty);
      expect(find.byType(ChoiceChip), findsNWidgets(6));
      for (final chip in find.byType(ChoiceChip).evaluate()) {
        expect((chip.widget as ChoiceChip).selected, isFalse);
      }
      expect(find.text('Dia da aplicação'), findsNothing);
      await _tocar(tester, find.text('Semanal'));
      expect(find.text('Dia da aplicação'), findsOneWidget);
    });

    testWidgets('"Outro" mostra o campo do nome', (tester) async {
      await _prepararAte(amb, 3);
      await _abrir(tester, amb);
      expect(
        find.byKey(const ValueKey('campo:Nome do medicamento')),
        findsNothing,
      );
      await _tocar(tester, find.text('Outro'));
      expect(
        find.byKey(const ValueKey('campo:Nome do medicamento')),
        findsOneWidget,
      );
    });

    testWidgets('semanal exige dia; diária não', (tester) async {
      await _prepararAte(amb, 3);
      await _abrir(tester, amb);
      await _tocar(tester, find.text('Semaglutida'));
      await _digitar(tester, TextosTratamento.dose, '0,25 mg');
      await _tocar(tester, find.text('Semanal'));
      await _digitar(tester, 'Horário', '20:00');
      await _digitar(tester, 'Quando você começou?', '20/10/2026');
      await _tocar(tester, _continuar());
      expect(find.text('Escolha o dia da aplicação.'), findsOneWidget);
      expect(amb.remoto.de('tratamento'), isEmpty);

      await _tocar(tester, find.text('Diária'));
      await _tocar(tester, _continuar());
      final envio = amb.remoto.de('tratamento').single;
      expect(envio['frequencia'], 'diaria');
      expect(envio['dia_semana'], isNull);
      expect(envio['dose_texto'], '0,25 mg');
      expect(find.text('Passo 4 de 7'), findsOneWidget);
    });

    testWidgets('fonte a 200% em 320 px: sem estouro e alvos ≥ 44', (
      tester,
    ) async {
      await _prepararAte(amb, 3);
      await _abrir(tester, amb, escala: 2, tamanho: const Size(320, 640));
      expect(tester.takeException(), isNull);
      await _tocar(tester, find.text('Semanal'));
      expect(tester.takeException(), isNull);
      for (final alvo in [
        ...find.byType(ChoiceChip).evaluate(),
        ..._continuar().evaluate(),
      ]) {
        final tamanho = tester.getSize(find.byWidget(alvo.widget));
        expect(tamanho.height, greaterThanOrEqualTo(44));
        expect(tamanho.width, greaterThanOrEqualTo(44));
      }
      await tester.ensureVisible(_continuar());
      await tester.pumpAndSettle();
      expect(_continuar().hitTestable(), findsOneWidget);
    });
  });

  testWidgets('retoma no passo salvo com as respostas', (tester) async {
    await _prepararAte(amb, 4);
    amb.remoto.chamadas.clear();
    await _abrir(tester, amb);
    expect(find.text('Passo 4 de 7'), findsOneWidget);
    await _tocar(tester, find.bySemanticsLabel('Voltar'));
    expect(find.text('Passo 3 de 7'), findsOneWidget);
    final dose = tester.widget<TextFormField>(
      find.byKey(const ValueKey('campo:Dose atual prescrita')),
    );
    expect(dose.controller!.text, '2,5 mg');
  });

  group('passos 6 e 7', () {
    testWidgets('código com erro mostra a mensagem com ícone', (tester) async {
      await _prepararAte(amb, 6);
      await _abrir(tester, amb);
      await _tocar(tester, find.text('Tenho um código'));
      await _digitar(tester, 'Código do médico', 'XYZ999');
      await _tocar(tester, find.byType(Checkbox));
      await _tocar(tester, find.text('Vincular'));
      expect(
        find.text('Código inválido ou médico não verificado'),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.error_outline), findsOneWidget);
      expect(find.text('Passo 6 de 7'), findsOneWidget);
    });

    testWidgets('código exige a autorização de compartilhamento', (
      tester,
    ) async {
      await _prepararAte(amb, 6);
      await _abrir(tester, amb);
      await _tocar(tester, find.text('Tenho um código'));
      expect(
        find.text(
          'Ao vincular, este médico poderá ver seus registros de aplicações, '
          'sintomas, peso e água desde o início do tratamento. Você pode '
          'desvincular quando quiser.',
        ),
        findsOneWidget,
      );
      await _digitar(tester, 'Código do médico', 'ABC123');
      await _tocar(tester, find.text('Vincular'));
      expect(find.text('Marque a caixa para vincular.'), findsOneWidget);
      expect(amb.codigos, isEmpty);
      await _tocar(tester, find.byType(Checkbox));
      await _tocar(tester, find.text('Vincular'));
      expect(amb.codigos, ['ABC123']);
      expect(find.text('Passo 7 de 7'), findsOneWidget);
    });

    testWidgets('pular leva ao fim; "Ir para o início" conclui', (
      tester,
    ) async {
      await _prepararAte(amb, 6);
      await _abrir(tester, amb);
      await _tocar(tester, find.text('Pular'));
      expect(find.text('Passo 7 de 7'), findsOneWidget);
      await tester.ensureVisible(find.text('Ir para o início'));
      await tester.tap(find.text('Ir para o início'));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
      expect(amb.conta.chamadas, contains('reavaliar'));
      // Espera a conta ficar `pronto` (o roteador leva a /hoje).
      expect(find.bySemanticsLabel('Carregando'), findsOneWidget);
    });
  });
}
