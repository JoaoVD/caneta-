import 'package:caneta_plus/telas/comum/botoes.dart';
import 'package:caneta_plus/tema/tema.dart';
import 'package:caneta_plus/tema/tokens.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(Widget botao, {double largura = 320, double escala = 1}) {
  return MaterialApp(
    theme: temaCanetaPlus(usarGoogleFonts: false),
    home: MediaQuery(
      data: MediaQueryData(
        size: Size(largura, 640),
        textScaler: TextScaler.linear(escala),
      ),
      child: Scaffold(
        body: Center(
          child: SizedBox(width: largura, child: botao),
        ),
      ),
    ),
  );
}

void main() {
  final botoes = <String, Widget Function()>{
    'BotaoPrincipal': () =>
        BotaoPrincipal(texto: 'Continuar', onPressed: () {}),
    'BotaoAcao': () => BotaoAcao(texto: 'Registrar', onPressed: () {}),
    'BotaoSecundario': () => BotaoSecundario(texto: 'Voltar', onPressed: () {}),
  };

  for (final e in botoes.entries) {
    testWidgets('${e.key} tem altura de pelo menos 44 (52 por padrão)', (
      tester,
    ) async {
      await tester.pumpWidget(_app(e.value()));
      final altura = tester.getSize(find.byType(FilledButton)).height;
      expect(altura, greaterThanOrEqualTo(44));
      expect(altura, 52);
    });

    testWidgets('${e.key} não estoura com fonte 200% em 320 px', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          e.key == 'BotaoAcao'
              ? BotaoAcao(
                  texto: 'Registrar minha aplicação de hoje',
                  onPressed: () {},
                )
              : e.value(),
          escala: 2,
        ),
      );
      expect(tester.takeException(), isNull);
      expect(
        tester.getSize(find.byType(FilledButton)).width,
        lessThanOrEqualTo(320),
      );
      expect(
        tester.getSize(find.byType(FilledButton)).height,
        greaterThanOrEqualTo(44),
      );
    });
  }

  testWidgets('BotaoAcao usa texto ink sobre accent', (tester) async {
    await tester.pumpWidget(_app(botoes['BotaoAcao']!()));
    final texto = tester.widget<Text>(find.text('Registrar'));
    expect(texto.style?.color, Cores.ink);
    final botao = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(botao.style?.backgroundColor?.resolve({}), Cores.accent);
  });

  testWidgets('BotaoPrincipal usa texto branco sobre primary', (tester) async {
    await tester.pumpWidget(_app(botoes['BotaoPrincipal']!()));
    expect(
      tester.widget<Text>(find.text('Continuar')).style?.color,
      Cores.card,
    );
    final botao = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(botao.style?.backgroundColor?.resolve({}), Cores.primary);
  });

  testWidgets('BotaoSecundario tem borda border-strong', (tester) async {
    await tester.pumpWidget(_app(botoes['BotaoSecundario']!()));
    final botao = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(botao.style?.side?.resolve({})?.color, Cores.borderStrong);
  });

  testWidgets('botão chama onPressed ao tocar', (tester) async {
    var toques = 0;
    await tester.pumpWidget(
      _app(BotaoPrincipal(texto: 'Ir', onPressed: () => toques++)),
    );
    await tester.tap(find.text('Ir'));
    expect(toques, 1);
  });
}
