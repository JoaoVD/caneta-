import 'dart:convert';

import 'package:caneta_plus/dados/repositorios/conteudo_repositorio.dart';
import 'package:caneta_plus/telas/agua/agua_tela.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../registro_ajuda.dart';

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
    rota: '/agua',
    tela: const AguaTela(),
    escala: escala,
    tamanho: tamanho,
  );

  Future<void> comPeso(WidgetTester tester, double kg) => tester.runAsync(
    () => amb.banco.salvarPeso(
      id: 'p1',
      medidoEm: DateTime(2026, 11, 30),
      pesoKg: kg,
    ),
  );

  Future<void> adicionar(WidgetTester tester, int ml) async {
    await tocar(tester, find.bySemanticsLabel('Adicionar $ml ml'));
    await tester.pump();
  }

  Future<List<int>> mlSalvos(WidgetTester tester) async =>
      (await tester.runAsync(
        () async =>
            (await amb.banco.observarAgua().first).map((a) => a.ml).toList(),
      ))!;

  testWidgets('parâmetros 35/1500/3500 e peso 70: meta de 2.500 ml', (
    tester,
  ) async {
    await comPeso(tester, 70);
    await abrir(tester);
    expect(find.text('Água'), findsOneWidget);
    expect(find.text('0 de 2.500 ml'), findsOneWidget);
    expect(find.text('Sugerida pelo seu peso mais recente.'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    await fecharRegistro(tester);
  });

  testWidgets('parâmetros do servidor guardados mudam a meta', (tester) async {
    await comPeso(tester, 70);
    await tester.runAsync(
      () => amb.banco.gravarCache(
        ConteudoRepositorio.chaveParametros,
        jsonEncode({'agua_ml_por_kg': 30, 'agua_ml_min': 1500}),
      ),
    );
    await abrir(tester);
    expect(find.text('0 de 2.100 ml'), findsOneWidget);
    await fecharRegistro(tester);
  });

  testWidgets('sem peso: meta de 1.500 ml', (tester) async {
    await abrir(tester);
    expect(find.text('0 de 1.500 ml'), findsOneWidget);
    expect(find.text('Sugerida até você registrar seu peso.'), findsOneWidget);
    await fecharRegistro(tester);
  });

  testWidgets('os toques somam no total do dia, um registro por toque', (
    tester,
  ) async {
    await comPeso(tester, 70);
    // Ontem não conta no total de hoje.
    await tester.runAsync(
      () => amb.banco.salvarAgua(
        id: 'ontem',
        registradoEm: DateTime(2026, 11, 30, 22),
        ml: 500,
      ),
    );
    final semantica = tester.ensureSemantics();
    await abrir(tester);
    await adicionar(tester, 200);
    await adicionar(tester, 250);
    await adicionar(tester, 500);
    expect(find.text('950 de 2.500 ml'), findsOneWidget);
    expect(await mlSalvos(tester), unorderedEquals([200, 250, 500, 500]));
    expect(amb.avisos, 3);
    semantica.dispose();
    await fecharRegistro(tester);
  });

  testWidgets('desfazer remove só o último toque', (tester) async {
    final semantica = tester.ensureSemantics();
    await abrir(tester);
    await adicionar(tester, 250);
    await adicionar(tester, 500);
    expect(find.text('750 de 1.500 ml'), findsOneWidget);
    // Só a barra do último toque fica na tela.
    await tester.pumpAndSettle();
    expect(find.text('500 ml registrados.'), findsOneWidget);
    expect(find.text('250 ml registrados.'), findsNothing);
    await tester.tap(find.text('Desfazer'));
    await tester.pump();
    await esperarBanco(tester);
    await tester.pumpAndSettle();
    expect(find.text('250 de 1.500 ml'), findsOneWidget);
    expect(await mlSalvos(tester), [250]);
    semantica.dispose();
    await fecharRegistro(tester);
  });

  testWidgets('depois de 5 s o desfazer some', (tester) async {
    final semantica = tester.ensureSemantics();
    await abrir(tester);
    await adicionar(tester, 250);
    expect(find.text('Desfazer'), findsOneWidget);
    // Os 5 s contam a partir da barra já na tela.
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 4));
    expect(find.text('Desfazer'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('Desfazer'), findsNothing);
    expect(await mlSalvos(tester), [250]);
    semantica.dispose();
    await fecharRegistro(tester);
  });

  testWidgets(
    'meta ajustada prevalece; "Usar meta sugerida" volta à calculada',
    (tester) async {
      await comPeso(tester, 70);
      await abrir(tester);
      await tocar(tester, find.text(TextosAgua.ajustar));
      await tester.pumpAndSettle();
      // Começa na meta atual (2.500) e sobe 250 duas vezes.
      expect(find.text('2.500 ml'), findsOneWidget);
      await tester.tap(find.byTooltip('Aumentar 250 ml'));
      await tester.tap(find.byTooltip('Aumentar 250 ml'));
      await tester.pump();
      expect(find.text('3.000 ml'), findsOneWidget);
      await tester.tap(find.text(TextosAgua.salvarMeta));
      await tester.pump();
      await esperarBanco(tester);
      await tester.pumpAndSettle();
      expect(find.text('0 de 3.000 ml'), findsOneWidget);
      expect(find.text('Meta ajustada por você.'), findsOneWidget);
      expect(
        await tester.runAsync(() => amb.banco.lerCache('meta_agua:u1')),
        '3000',
      );

      await tocar(tester, find.text(TextosAgua.usarSugerida));
      await tester.pumpAndSettle();
      expect(find.text('0 de 2.500 ml'), findsOneWidget);
      expect(find.text(TextosAgua.usarSugerida), findsNothing);
      await fecharRegistro(tester);
    },
  );

  testWidgets('leitor de tela: o desfazer não expira por tempo', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(accessibleNavigation: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final semantica = tester.ensureSemantics();
    await abrir(tester);
    await adicionar(tester, 250);
    await adicionar(tester, 500);
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 30));
    await tester.pumpAndSettle();
    expect(find.text('Desfazer'), findsOneWidget);
    await tester.tap(find.text('Desfazer'));
    await tester.pump();
    await esperarBanco(tester);
    await tester.pumpAndSettle();
    expect(await mlSalvos(tester), [250]);
    semantica.dispose();
    await fecharRegistro(tester);
  });

  testWidgets('desfazer funciona depois de voltar da tela', (tester) async {
    final semantica = tester.ensureSemantics();
    await abrir(tester);
    await adicionar(tester, 250);
    await adicionar(tester, 500);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Voltar'));
    await tester.pumpAndSettle();
    expect(find.text('rota:/hoje'), findsOneWidget);
    expect(find.text('Desfazer'), findsOneWidget);
    await tester.tap(find.text('Desfazer'));
    await tester.pump();
    await esperarBanco(tester);
    await tester.pumpAndSettle();
    expect(await mlSalvos(tester), [250]);
    expect(find.text('Registro desfeito.'), findsOneWidget);
    semantica.dispose();
    await fecharRegistro(tester);
  });

  testWidgets('dica sobre orientação do médico', (tester) async {
    await abrir(tester);
    expect(
      find.text(
        'Se o seu médico orientou outra quantidade de líquidos por dia, '
        'ajuste a meta.',
      ),
      findsOneWidget,
    );
    await fecharRegistro(tester);
  });

  testWidgets('meta ajustada: limites de 500 e 6.000 ml', (tester) async {
    await tester.runAsync(() => amb.banco.gravarCache('meta_agua:u1', '6000'));
    await abrir(tester);
    expect(find.text('0 de 6.000 ml'), findsOneWidget);
    await tocar(tester, find.text(TextosAgua.ajustar));
    await tester.pumpAndSettle();
    final aumentar = tester.widget<IconButton>(
      find.ancestor(
        of: find.byIcon(Icons.add),
        matching: find.byType(IconButton),
      ),
    );
    expect(aumentar.onPressed, isNull);
    await fecharRegistro(tester);
  });

  testWidgets('fonte a 200% em 320 px: sem estouro, rótulos e alvos ≥ 44', (
    tester,
  ) async {
    await comPeso(tester, 70);
    await tester.runAsync(() => amb.banco.gravarCache('meta_agua:u1', '3000'));
    final semantica = tester.ensureSemantics();
    await abrir(tester, escala: 2, tamanho: const Size(320, 640));
    expect(tester.takeException(), isNull);
    for (final ml in [200, 250, 500]) {
      final botao = find.bySemanticsLabel('Adicionar $ml ml');
      await tester.scrollUntilVisible(
        botao,
        100,
        scrollable: find.byType(Scrollable).first,
      );
      expect(botao, findsOneWidget);
    }
    await conferirAlvos(tester);
    await tester.scrollUntilVisible(
      find.text(TextosAgua.usarSugerida),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    await conferirAlvos(tester);
    expect(tester.takeException(), isNull);
    semantica.dispose();
    await fecharRegistro(tester);
  });
}
