import 'package:caneta_plus/dados/repositorios/conta_repositorio.dart';
import 'package:caneta_plus/telas/carregando/carregando_tela.dart';
import 'package:caneta_plus/tema/tema.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../dados/repositorios/conta_falsa.dart';

Widget _app(ContaFalsa conta) => ProviderScope(
  overrides: [contaRepositorioProvider.overrideWithValue(conta)],
  child: MaterialApp(
    theme: temaCanetaPlus(usarGoogleFonts: false),
    home: const CarregandoTela(),
  ),
);

void main() {
  testWidgets('mostra indicador rotulado e, após falha, aviso e botão', (
    tester,
  ) async {
    final conta = ContaFalsa();
    await tester.pumpWidget(_app(conta));
    expect(find.bySemanticsLabel('Carregando'), findsOneWidget);
    expect(find.text('Tentar de novo'), findsNothing);

    conta.emitirFalha(true);
    await tester.pump();
    expect(
      find.text('Sem conexão. Tente de novo quando estiver online.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Tentar de novo'));
    expect(conta.chamadas, ['reavaliar']);
  });
}
