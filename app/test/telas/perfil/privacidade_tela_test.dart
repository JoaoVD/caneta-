import 'package:caneta_plus/dados/repositorios/prato_repositorio.dart';
import 'package:caneta_plus/telas/perfil/privacidade_tela.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('retira o aceite da foto do prato', (tester) async {
    var revogacoes = 0;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          revogarEnvioDaFotoProvider.overrideWithValue(() async {
            revogacoes++;
          }),
        ],
        child: const MaterialApp(home: PrivacidadeTela()),
      ),
    );
    await tester.tap(find.text('Retirar aceite da foto do prato'));
    await tester.pumpAndSettle();
    expect(revogacoes, 1);
    expect(
      find.text('Pronto. Na próxima foto, vamos pedir o seu aceite de novo.'),
      findsOneWidget,
    );
  });

  testWidgets('sem conexão com o servidor, a opção fica desligada', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: PrivacidadeTela())),
    );
    final opcao = tester.widget<ListTile>(
      find.widgetWithText(ListTile, 'Retirar aceite da foto do prato'),
    );
    expect(opcao.enabled, isFalse);
  });
}
