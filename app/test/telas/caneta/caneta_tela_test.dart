import 'package:caneta_plus/app.dart';
import 'package:caneta_plus/dados/local/banco.dart';
import 'package:caneta_plus/dados/providers.dart';
import 'package:caneta_plus/dados/repositorios/conta_repositorio.dart';
import 'package:caneta_plus/dados/repositorios/tratamento_repositorio.dart';
import 'package:caneta_plus/dominio/modelos.dart';
import 'package:caneta_plus/notificacoes/lembretes_providers.dart';
import 'package:caneta_plus/telas/caneta/caneta_tela.dart';
import 'package:caneta_plus/tema/tema.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:timezone/data/latest.dart' as tzdados;
import 'package:timezone/timezone.dart' as tz;

import '../../dados/repositorios/conta_falsa.dart';
import '../../notificacoes/plugin_falso.dart';

/// Quinta, 03/12/2026, 21h: a aplicação de hoje (20h) ainda não foi feita.
final _agora = DateTime(2026, 12, 3, 21);

const _tratamento = {
  'id': 't1',
  'medicamento': 'Semaglutida',
  'dose_texto': '0,5 mg',
  'frequencia': 'semanal',
  'dia_semana': 4,
  'horario': '20:00:00',
  'inicio': '2026-10-01',
};

class _Ambiente {
  _Ambiente() : banco = BancoLocal.emMemoria(pacienteAtual: () => 'u1');

  final BancoLocal banco;
  final plugin = PluginFalso();
  var avisos = 0;

  Future<void> preparar({bool comHistorico = true}) async {
    await TratamentoLocal(banco).gravar('u1', _tratamento);
    if (!comHistorico) return;
    final aplicacoes = [
      (DateTime(2026, 10, 29, 20, 5), LocalAplicacao.bracoDir),
      (DateTime(2026, 11, 5, 20, 10), LocalAplicacao.abdomeEsq),
      (DateTime(2026, 11, 13, 9), LocalAplicacao.bracoEsq), // atrasada
      (DateTime(2026, 11, 19, 22, 40), LocalAplicacao.coxaDir), // no dia
      (DateTime(2026, 11, 26, 20, 5), LocalAplicacao.abdomeDir),
    ];
    for (final (i, (em, local)) in aplicacoes.indexed) {
      await banco.salvarAplicacao(
        id: 'a$i',
        aplicadaEm: em,
        doseTexto: '0,5 mg',
        local: local,
      );
    }
  }
}

Future<void> _esperarBanco(WidgetTester tester) async {
  // O banco em memória responde fora do relógio falso dos testes de widget.
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 30)),
  );
  await tester.pumpAndSettle();
}

Future<void> _abrir(
  WidgetTester tester,
  _Ambiente amb, {
  double escala = 1,
  Size tamanho = const Size(390, 844),
}) async {
  tester.view.physicalSize = tamanho;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        bancoLocalProvider.overrideWithValue(amb.banco),
        usuarioAtualProvider.overrideWithValue(() => 'u1'),
        contaRepositorioProvider.overrideWithValue(
          ContaFalsa(EstadoConta.pronto),
        ),
        relogioProvider.overrideWithValue(() => _agora),
        aposRegistroProvider.overrideWithValue(() => amb.avisos++),
        pluginNotificacoesProvider.overrideWithValue(amb.plugin),
        fusoHorarioProvider.overrideWithValue(
          () async => tz.getLocation('America/Sao_Paulo'),
        ),
      ],
      child: MaterialApp(
        theme: temaCanetaPlus(usarGoogleFonts: false),
        locale: idiomaApp,
        supportedLocales: const [idiomaApp],
        localizationsDelegates: traducoesApp,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(escala),
            alwaysUse24HourFormat: true,
          ),
          child: child!,
        ),
        home: const CanetaTela(),
      ),
    ),
  );
  await _esperarBanco(tester);
}

/// Desmonta a tela e deixa o drift fechar as consultas observadas (ele usa um
/// timer ao cancelar), para nenhum timer ficar pendente no fim do teste.
Future<void> _fechar(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
}

void _teste(String nome, Future<void> Function(WidgetTester) corpo) =>
    testWidgets(nome, (tester) async {
      await corpo(tester);
      await _fechar(tester);
    });

void main() {
  late _Ambiente amb;

  setUpAll(tzdados.initializeTimeZones);
  setUp(() async {
    amb = _Ambiente();
  });
  tearDown(() => amb.banco.close());

  _teste('textos aprovados, próxima aplicação, adesão 5 de 6 e selos', (
    tester,
  ) async {
    await tester.runAsync(amb.preparar);
    await _abrir(tester, amb);

    for (final t in [
      'Semaglutida · 0,5 mg · semanal',
      'Minha caneta',
      'Hoje',
      'PRÓXIMA APLICAÇÃO',
      'Quinta, 20h',
      'ADESÃO',
      '5 de 6',
      'Registrar aplicação',
      'RODÍZIO DO LOCAL',
      'toque para escolher',
      'Alternar o local ajuda a evitar irritação na pele.',
      'HISTÓRICO',
      'Qui, 26 nov · 20h05',
      'Abdome direito · 0,5 mg',
      'Mudou a dose? Atualize em Perfil › Tratamento conforme a nova receita.',
    ]) {
      await tester.scrollUntilVisible(find.text(t), 100);
      expect(find.text(t), findsOneWidget, reason: t);
    }
    // Selos com texto nos três casos.
    expect(find.text('No horário'), findsNWidgets(3));
    expect(find.text('No dia'), findsOneWidget);
    expect(find.text('Atrasada'), findsOneWidget);
    // Rodízio: última foi abdome direito; sugerido é a coxa esquerda.
    await tester.scrollUntilVisible(find.text('Coxa esq.\nsugerido'), -100);
    expect(find.text('Abdome dir.\núltima'), findsOneWidget);
  });

  _teste('grade do rodízio: rótulos para leitor de tela e alvos ≥ 44', (
    tester,
  ) async {
    final semantica = tester.ensureSemantics();
    await tester.runAsync(amb.preparar);
    await _abrir(tester, amb);
    expect(find.bySemanticsLabel('Coxa esquerda, sugerido'), findsOneWidget);
    expect(find.bySemanticsLabel('Abdome direito, última'), findsOneWidget);
    expect(find.bySemanticsLabel('Braço esquerdo'), findsOneWidget);
    for (final l in LocalAplicacao.values) {
      final tamanho = tester.getSize(
        find.byKey(ValueKey('local:${l.valorBanco}')),
      );
      expect(tamanho.height, greaterThanOrEqualTo(44), reason: l.name);
      expect(tamanho.width, greaterThanOrEqualTo(44), reason: l.name);
    }
    semantica.dispose();
  });

  _teste('registrar: folha com agora, local sugerido e a dose da '
      'receita; salvar mostra no histórico, enfileira e reagenda', (
    tester,
  ) async {
    await tester.runAsync(amb.preparar);
    await _abrir(tester, amb);
    await tester.tap(find.text('Registrar aplicação'));
    await tester.pumpAndSettle();

    expect(find.text('Qui, 3 dez'), findsOneWidget);
    expect(find.text('21h00'), findsOneWidget);
    final chip = tester.widget<ChoiceChip>(
      find.widgetWithText(ChoiceChip, 'Coxa esq. · sugerido'),
    );
    expect(chip.selected, isTrue);
    final dose = tester.widget<TextField>(
      find.descendant(
        of: find.byKey(const ValueKey('campo:Dose')),
        matching: find.byType(TextField),
      ),
    );
    expect(dose.controller!.text, '0,5 mg');

    await tester.ensureVisible(find.widgetWithText(FilledButton, 'Registrar'));
    await tester.tap(find.widgetWithText(FilledButton, 'Registrar'));
    await _esperarBanco(tester);

    expect(find.text('Qui, 3 dez · 21h00'), findsOneWidget);
    expect(find.text('Coxa esquerda · 0,5 mg'), findsOneWidget);
    expect(find.text('6 de 6'), findsOneWidget);
    final fila = await tester.runAsync(amb.banco.filaOrdenada);
    expect(fila, hasLength(6));
    expect(amb.avisos, 1);
    expect(amb.plugin.chamadas, contains('cancelarTodos'));
    expect(amb.plugin.aplicacoes.first.quando.day, 10);
  });

  _teste('tocar num local da grade abre a folha com ele escolhido', (
    tester,
  ) async {
    await tester.runAsync(amb.preparar);
    await _abrir(tester, amb);
    await tester.tap(find.byKey(const ValueKey('local:braco_dir')));
    await tester.pumpAndSettle();
    final chip = tester.widget<ChoiceChip>(
      find.widgetWithText(ChoiceChip, 'Braço dir.'),
    );
    expect(chip.selected, isTrue);
  });

  _teste('folha: os seletores de data e hora abrem em português', (
    tester,
  ) async {
    await tester.runAsync(amb.preparar);
    await _abrir(tester, amb);
    await tester.tap(find.text('Registrar aplicação'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Qui, 3 dez'));
    await tester.pumpAndSettle();
    expect(find.text('Cancelar'), findsOneWidget);
    expect(find.textContaining('dezembro'), findsWidgets);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('21h00'));
    await tester.pumpAndSettle();
    expect(find.text('Cancelar'), findsOneWidget);
    expect(find.text('PM'), findsNothing);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
  });

  _teste('dose apagada não registra', (tester) async {
    await tester.runAsync(amb.preparar);
    await _abrir(tester, amb);
    await tester.tap(find.text('Registrar aplicação'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('campo:Dose')), ' ');
    await tester.ensureVisible(find.widgetWithText(FilledButton, 'Registrar'));
    await tester.tap(find.widgetWithText(FilledButton, 'Registrar'));
    await _esperarBanco(tester);
    expect(find.text('Copie a dose da sua receita.'), findsOneWidget);
    expect(await tester.runAsync(amb.banco.contarFila), 5);
  });

  _teste('sem histórico: adesão e rodízio começam do zero', (tester) async {
    await tester.runAsync(() => amb.preparar(comHistorico: false));
    await _abrir(tester, amb);
    expect(find.text('0 de 6'), findsOneWidget);
    expect(find.text('Abdome esq.\nsugerido'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Nenhuma aplicação registrada ainda.'),
      100,
    );
  });

  _teste('fonte a 200% em 320 px: sem estouro de layout', (tester) async {
    await tester.runAsync(amb.preparar);
    await _abrir(tester, amb, escala: 2, tamanho: const Size(320, 640));
    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(find.text('Atrasada'), 200);
    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(find.textContaining('Mudou a dose?'), 200);
    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(find.text('Registrar aplicação'), -200);
    await tester.tap(find.text('Registrar aplicação'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
