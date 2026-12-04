import 'package:caneta_plus/dados/repositorios/conta_repositorio.dart';
import 'package:caneta_plus/dados/repositorios/lembretes_habitos_repositorio.dart';
import 'package:caneta_plus/notificacoes/lembretes.dart';
import 'package:caneta_plus/telas/perfil/lembretes_tela.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../onboarding/onboarding_falsos.dart';

void main() {
  late AmbienteOnboarding ambiente;
  late ProviderContainer container;

  Future<void> abrir(WidgetTester tester, {DateTime? validade}) async {
    ambiente = AmbienteOnboarding();
    ambiente.conta.emitir(EstadoConta.pronto);
    container = ProviderContainer(
      overrides: [
        ...ambiente.overrides,
        validadeLembretesRefeicoesProvider.overrideWith((_) async => validade),
      ],
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: LembretesTela()),
      ),
    );
    await tester.pumpAndSettle();
  }

  tearDown(() async {
    container.dispose();
    await ambiente.banco.close();
  });

  testWidgets('gratuito liga lembretes de água e vê a opção de assinar', (
    tester,
  ) async {
    await abrir(tester);
    expect(find.widgetWithText(SwitchListTile, 'Água'), findsOneWidget);
    expect(find.widgetWithText(SwitchListTile, 'Refeições'), findsNothing);
    expect(find.text('Ver planos'), findsOneWidget);
    await tester.tap(find.widgetWithText(SwitchListTile, 'Água'));
    await tester.pumpAndSettle();
    expect(
      ambiente.notificacoes.ativos.values.where(
        (n) => n.titulo == TextosLembrete.aguaTitulo,
      ),
      hasLength(4),
    );
  });

  testWidgets(
    'Premium vê as duas opções e conserva as categorias independentes',
    (tester) async {
      await abrir(tester, validade: DateTime(2026, 12, 2, 12));
      expect(find.widgetWithText(SwitchListTile, 'Água'), findsOneWidget);
      expect(find.widgetWithText(SwitchListTile, 'Refeições'), findsOneWidget);
      expect(find.text('Ver planos'), findsNothing);
    },
  );

  testWidgets('notificação de teste não altera os horários', (tester) async {
    await abrir(tester);
    await tester.tap(find.text('Enviar notificação de teste'));
    await tester.pumpAndSettle();
    expect(ambiente.notificacoes.chamadas, contains('mostrarTeste'));
    expect(ambiente.notificacoes.ativos, isEmpty);
  });

  testWidgets('permissão negada conserva o lembrete desligado', (tester) async {
    await abrir(tester);
    ambiente.notificacoes.permitir = false;
    await tester.tap(find.widgetWithText(SwitchListTile, 'Água'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Permita as notificações'), findsOneWidget);
    expect(
      tester
          .widget<SwitchListTile>(find.widgetWithText(SwitchListTile, 'Água'))
          .value,
      isFalse,
    );
    expect(ambiente.notificacoes.ativos, isEmpty);
  });
}
