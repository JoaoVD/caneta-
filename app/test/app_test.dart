import 'package:caneta_plus/app.dart';
import 'package:caneta_plus/rotas.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('app em português do Brasil: seletores de data e hora em pt-BR '
      'e relógio de 24 h', (tester) async {
    final roteador = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, _) => Scaffold(
            body: Column(
              children: [
                TextButton(
                  onPressed: () => showDatePicker(
                    context: context,
                    initialDate: DateTime(2026, 12, 3),
                    firstDate: DateTime(2026),
                    lastDate: DateTime(2026, 12, 31),
                  ),
                  child: const Text('data'),
                ),
                TextButton(
                  onPressed: () => showTimePicker(
                    context: context,
                    initialTime: const TimeOfDay(hour: 20, minute: 5),
                  ),
                  child: const Text('hora'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
    addTearDown(roteador.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [rotasProvider.overrideWithValue(roteador)],
        child: const CanetaPlusApp(usarGoogleFonts: false),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('data'));
    await tester.pumpAndSettle();
    expect(find.text('Cancelar'), findsOneWidget);
    expect(find.textContaining('dezembro'), findsWidgets);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('hora'));
    await tester.pumpAndSettle();
    expect(find.text('Cancelar'), findsOneWidget);
    // 24 h: "20", sem AM/PM.
    expect(find.text('20'), findsOneWidget);
    expect(find.text('PM'), findsNothing);
  });
}
