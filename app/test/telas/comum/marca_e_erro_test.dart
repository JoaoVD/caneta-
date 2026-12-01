import 'dart:ui' as ui;

import 'package:caneta_plus/telas/comum/marca_caneta.dart';
import 'package:caneta_plus/telas/conta/campos_conta.dart';
import 'package:caneta_plus/tema/tema.dart';
import 'package:caneta_plus/tema/tokens.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _app(Widget filho) => MaterialApp(
  theme: temaCanetaPlus(usarGoogleFonts: false),
  home: Scaffold(body: Center(child: filho)),
);

void main() {
  testWidgets(
    'MensagemConta de erro mostra ícone e texto; aviso não tem ícone',
    (tester) async {
      await tester.pumpWidget(_app(const MensagemConta('Algo deu errado.')));
      expect(find.byIcon(Icons.error_outline), findsOneWidget);
      expect(find.text('Algo deu errado.'), findsOneWidget);
      await tester.pumpWidget(
        _app(const MensagemConta('Tudo certo.', erro: false)),
      );
      expect(find.byIcon(Icons.error_outline), findsNothing);
      expect(find.text('Tudo certo.'), findsOneWidget);
    },
  );

  testWidgets('erro de validação de campo também mostra ícone', (tester) async {
    final chave = GlobalKey<FormState>();
    await tester.pumpWidget(
      _app(
        Form(
          key: chave,
          child: CampoConta(
            rotulo: 'E-mail',
            controlador: TextEditingController(),
            validador: validarEmail,
          ),
        ),
      ),
    );
    expect(find.byIcon(Icons.error_outline), findsNothing);
    chave.currentState!.validate();
    await tester.pump();
    expect(find.byIcon(Icons.error_outline), findsOneWidget);
    expect(find.text('Informe um e-mail válido.'), findsOneWidget);
  });

  testWidgets('MarcaCaneta tem o rótulo e usa o pintor da marca', (
    tester,
  ) async {
    await tester.pumpWidget(_app(const MarcaCaneta(tamanho: 88)));
    expect(find.bySemanticsLabel('Ícone Caneta+'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (w) => w is CustomPaint && w.painter is MarcaCanetaPintor,
      ),
      findsOneWidget,
    );
  });

  testWidgets('MarcaCaneta desenha a geometria do SVG', (tester) async {
    final chave = GlobalKey();
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: RepaintBoundary(
            key: chave,
            child: const MarcaCaneta(tamanho: 132),
          ),
        ),
      ),
    );
    final bytes = await tester.runAsync(() async {
      final obj =
          chave.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final img = await obj.toImage();
      return (await img.toByteData(format: ui.ImageByteFormat.rawRgba))!;
    });
    Color px(int x, int y) {
      final i = (y * 132 + x) * 4;
      return Color.fromARGB(
        bytes!.getUint8(i + 3),
        bytes.getUint8(i),
        bytes.getUint8(i + 1),
        bytes.getUint8(i + 2),
      );
    }

    expect(px(0, 0).a, 0); // canto arredondado
    expect(px(10, 120), Cores.primary); // fundo
    expect(px(66, 66), Cores.card); // corpo da caneta
    expect(px(92, 37), Cores.accent); // cruz
  });
}
