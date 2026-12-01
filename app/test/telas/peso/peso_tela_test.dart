import 'package:caneta_plus/telas/peso/peso_tela.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../registro_ajuda.dart';

const _erroPeso = 'Informe um peso entre 30 e 400 kg.';
const _erroCintura = 'Informe uma cintura entre 40 e 250 cm.';

final _campoPeso = find.byKey(const ValueKey('peso'));
final _campoCintura = find.byKey(const ValueKey('cintura'));

void main() {
  late AmbienteRegistro amb;

  setUp(() => amb = AmbienteRegistro());
  tearDown(() => amb.banco.close());

  Future<void> abrir(
    WidgetTester tester, {
    double escala = 1,
    Size tamanho = const Size(390, 844),
  }) => abrirRegistro(
    tester,
    amb,
    rota: '/peso',
    tela: const PesoTela(),
    escala: escala,
    tamanho: tamanho,
  );

  Future<void> registrar(
    WidgetTester tester,
    String peso, {
    String cintura = '',
  }) async {
    await tester.enterText(_campoPeso, peso);
    await tester.enterText(_campoCintura, cintura);
    await tocar(tester, find.text(TextosPeso.salvar));
    await tester.pumpAndSettle();
  }

  Future<List<double>> pesosSalvos() async =>
      (await amb.banco.observarPesos().first).map((p) => p.pesoKg).toList();

  testeRegistro('título, campos, data de hoje e voltar', (tester) async {
    await abrir(tester);
    expect(find.text('Peso'), findsOneWidget);
    expect(find.text('Peso (kg)'), findsOneWidget);
    expect(find.text('Cintura (cm, opcional)'), findsOneWidget);
    expect(find.text('Data: hoje'), findsOneWidget);
    expect(find.text('Nenhum peso registrado ainda.'), findsOneWidget);
    await tester.tap(find.byTooltip('Voltar'));
    await tester.pumpAndSettle();
    expect(find.text('rota:/hoje'), findsOneWidget);
  });

  testeRegistro('"84,6" é aceito e salvo com a data de hoje', (tester) async {
    await abrir(tester);
    await registrar(tester, '84,6', cintura: '92');
    await tester.runAsync(() async {
      final p = (await amb.banco.observarPesos().first).single;
      expect(p.pesoKg, 84.6);
      expect(p.cinturaCm, 92);
      expect(p.medidoEm, DateTime(2026, 12, 1));
    });
    expect(find.text('Peso salvo.'), findsOneWidget);
    expect(find.text(_erroPeso), findsNothing);
    expect(amb.avisos, 1);
  });

  testeRegistro('"84.6" também é aceito', (tester) async {
    await abrir(tester);
    await registrar(tester, '84.6');
    await tester.runAsync(() async => expect(await pesosSalvos(), [84.6]));
  });

  testeRegistro('"500" é recusado com a mensagem e nada é salvo', (
    tester,
  ) async {
    await abrir(tester);
    await registrar(tester, '500');
    expect(find.text(_erroPeso), findsOneWidget);
    expect(find.byIcon(Icons.error_outline), findsOneWidget);
    await tester.runAsync(() async => expect(await pesosSalvos(), isEmpty));
    expect(amb.avisos, 0);
  });

  testeRegistro('cintura fora de 40–250 é recusada', (tester) async {
    await abrir(tester);
    await registrar(tester, '84,6', cintura: '300');
    expect(find.text(_erroCintura), findsOneWidget);
    expect(find.text(_erroPeso), findsNothing);
    await tester.runAsync(() async => expect(await pesosSalvos(), isEmpty));
  });

  testeRegistro('registrar de novo no mesmo dia substitui', (tester) async {
    await abrir(tester);
    await registrar(tester, '84,6');
    await registrar(tester, '84,2');
    await tester.runAsync(() async => expect(await pesosSalvos(), [84.2]));
  });

  testeRegistro('gráfico com rótulo do primeiro e do último peso', (
    tester,
  ) async {
    await tester.runAsync(() async {
      await amb.banco.salvarPeso(
        id: 'a',
        medidoEm: DateTime(2026, 9, 8),
        pesoKg: 84.6,
      );
      await amb.banco.salvarPeso(
        id: 'b',
        medidoEm: DateTime(2026, 10, 20),
        pesoKg: 82,
      );
      await amb.banco.salvarPeso(
        id: 'c',
        medidoEm: DateTime(2026, 12, 1),
        pesoKg: 80.2,
      );
      // Fora das 12 semanas.
      await amb.banco.salvarPeso(
        id: 'd',
        medidoEm: DateTime(2026, 8, 1),
        pesoKg: 90,
      );
    });
    await abrir(tester);
    const resumo = 'Peso de 84,6 kg em 08/09 a 80,2 kg em 01/12';
    await tester.scrollUntilVisible(
      find.text('08/09 · 84,6 kg'),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    final semantica = tester.ensureSemantics();
    await tester.pump();
    expect(find.bySemanticsLabel(resumo), findsOneWidget);
    semantica.dispose();
    expect(find.text('Últimas 12 semanas'), findsOneWidget);
    expect(find.text('01/12 · 80,2 kg'), findsOneWidget);
    expect(find.text('20/10 · 82,0 kg'), findsOneWidget);
    expect(find.textContaining('90,0 kg'), findsNothing);
  });

  testeRegistro('fonte a 200% em 320 px: sem estouro e alvos ≥ 44', (
    tester,
  ) async {
    await tester.runAsync(
      () => amb.banco.salvarPeso(
        id: 'a',
        medidoEm: DateTime(2026, 11, 20),
        pesoKg: 84.6,
        cinturaCm: 92.5,
      ),
    );
    await abrir(tester, escala: 2, tamanho: const Size(320, 640));
    expect(tester.takeException(), isNull);
    await conferirAlvos(tester);
    await tester.scrollUntilVisible(
      find.text(TextosPeso.salvar),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    await conferirAlvos(tester);
    expect(tester.takeException(), isNull);
  });
}
