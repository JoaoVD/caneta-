import 'package:caneta_plus/dados/repositorios/rotina_repositorio.dart';
import 'package:caneta_plus/dominio/series_treino.dart';
import 'package:caneta_plus/telas/rotina/sessao_treino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _Registros extends Mock implements RegistrosRotina {}

void main() {
  testWidgets('edita as séries sugeridas e adiciona uma série sem carga', (
    tester,
  ) async {
    final registros = _Registros();
    final hoje = DateTime(2026, 12, 4);
    when(() => registros.treino(hoje, 'feito', series: any(named: 'series')))
        .thenAnswer((_) async {});
    await tester.pumpWidget(
      ProviderScope(
        overrides: [registrosRotinaProvider.overrideWithValue(registros)],
        child: MaterialApp(
          home: Scaffold(
            body: SessaoTreino(
              dia: hoje,
              sugestoes: const [
                {
                  'codigo': 'remada',
                  'nome': 'Remada',
                  'series': 1,
                  'repeticoes': '8–12',
                },
              ],
              realizadas: const [
                SerieRealizada(
                  exercicio: 'remada',
                  nome: 'Remada',
                  numero: 1,
                  repeticoes: 9,
                  cargaKg: 5,
                ),
              ],
            ),
          ),
        ),
      ),
    );
    expect(find.text('Sugestão · 1 × 8–12'), findsOneWidget);
    expect(find.text('5'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).at(0), '12,5');
    await tester.enterText(find.byType(TextFormField).at(1), '10');
    await tester.tap(find.text('Adicionar série'));
    await tester.pumpAndSettle();
    final repeticoes = find.byType(TextFormField).at(3);
    await tester.ensureVisible(repeticoes);
    await tester.enterText(repeticoes, '6');
    final salvar = find.text('Salvar como feito');
    await tester.ensureVisible(salvar);
    await tester.tap(salvar);
    await tester.pumpAndSettle();

    final salvas =
        verify(
              () => registros.treino(
                hoje,
                'feito',
                series: captureAny(named: 'series'),
              ),
            ).captured.single
            as List<SerieRealizada>;
    expect(salvas.map((s) => (s.numero, s.cargaKg, s.repeticoes)), [
      (1, 12.5, 10),
      (2, null, 6),
    ]);
  });
}
