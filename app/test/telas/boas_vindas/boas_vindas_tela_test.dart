import 'package:caneta_plus/telas/boas_vindas/boas_vindas_tela.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../dados/repositorios/conta_falsa.dart';
import '../ajuda_app.dart';

Widget _app({double escala = 1}) => appDeTeste(
  tela: const BoasVindasTela(),
  rota: '/boas-vindas',
  conta: ContaFalsa(),
  escala: escala,
);

void _janela(WidgetTester tester, Size tamanho) {
  tester.view.physicalSize = tamanho;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  testWidgets('mostra exatamente os textos aprovados', (tester) async {
    _janela(tester, const Size(390, 1200));
    await tester.pumpWidget(_app());
    for (final t in [
      'Sua caneta, acompanhada de perto.',
      'O Caneta+ organiza sua rotina entre as consultas para você tirar o melhor do tratamento — e chegar no retorno com tudo anotado.',
      'Lembretes de aplicação',
      'No dia e horário certos, com rodízio do local.',
      'Proteína, água e treino de força',
      'Para perder gordura e preservar a musculatura.',
      'Relatório para o seu médico',
      'Ele acompanha sua evolução, se você autorizar.',
      'Começar',
      'Já tenho conta',
      'O Caneta+ não substitui o acompanhamento médico. Para maiores de 18 anos.',
    ]) {
      expect(find.text(t), findsOneWidget, reason: t);
    }
  });

  testWidgets('Começar leva a /criar-conta', (tester) async {
    _janela(tester, const Size(390, 1200));
    await tester.pumpWidget(_app());
    await tester.tap(find.text('Começar'));
    await tester.pumpAndSettle();
    expect(find.text('rota:/criar-conta'), findsOneWidget);
  });

  testWidgets('Já tenho conta leva a /entrar', (tester) async {
    _janela(tester, const Size(390, 1200));
    await tester.pumpWidget(_app());
    await tester.tap(find.text('Já tenho conta'));
    await tester.pumpAndSettle();
    expect(find.text('rota:/entrar'), findsOneWidget);
  });

  testWidgets('com fonte a 200% em 320 px nada estoura e os alvos têm 44+', (
    tester,
  ) async {
    _janela(tester, const Size(320, 640));
    await tester.pumpWidget(_app(escala: 2));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    // Rola até o fim: o aviso e os botões precisam estar acessíveis.
    await tester.scrollUntilVisible(
      find.text(
        'O Caneta+ não substitui o acompanhamento médico. Para maiores de 18 anos.',
      ),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(tester.takeException(), isNull);
    for (final t in ['Começar', 'Já tenho conta']) {
      final alvo = find.ancestor(
        of: find.text(t),
        matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
      );
      expect(tester.getSize(alvo).height, greaterThanOrEqualTo(44), reason: t);
      expect(tester.getSize(alvo).width, lessThanOrEqualTo(320));
    }
  });
}
