import 'package:caneta_plus/telas/comum/barra_navegacao.dart';
import 'package:caneta_plus/tema/tema.dart';
import 'package:caneta_plus/tema/tokens.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('mostra os 4 itens e destaca o atual', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: temaCanetaPlus(),
        home: const Scaffold(
          bottomNavigationBar: BarraNavegacao(indiceAtual: 1),
        ),
      ),
    );
    for (final r in ['Hoje', 'Caneta', 'Comer', 'Perfil']) {
      expect(find.text(r), findsOneWidget);
    }
    expect(find.byType(NavigationDestination), findsNWidgets(4));
    final barra = tester.widget<NavigationBar>(find.byType(NavigationBar));
    expect(barra.selectedIndex, 1);
    expect(
      tester.getSize(find.byType(NavigationDestination).first).height,
      greaterThanOrEqualTo(44),
    );
    final ativo = tester.widget<Icon>(find.byIcon(Icons.vaccines_outlined));
    expect(
      IconTheme.of(tester.element(find.byIcon(Icons.vaccines_outlined))).color,
      Cores.primary,
    );
    expect(ativo, isNotNull);
  });

  testWidgets('rótulos usam o labelSmall do tema', (tester) async {
    final tema = temaCanetaPlus();
    await tester.pumpWidget(
      MaterialApp(
        theme: tema,
        home: const Scaffold(
          bottomNavigationBar: BarraNavegacao(indiceAtual: 0),
        ),
      ),
    );
    final estilo = tester.widget<Text>(find.text('Caneta')).style!;
    expect(estilo.letterSpacing, tema.textTheme.labelSmall!.letterSpacing);
    expect(estilo.fontSize, tema.textTheme.labelSmall!.fontSize);
    expect(estilo.color, Cores.inkMuted);
    final ativo = tester.widget<Text>(find.text('Hoje')).style!;
    expect(ativo.color, Cores.primary);
  });
}
