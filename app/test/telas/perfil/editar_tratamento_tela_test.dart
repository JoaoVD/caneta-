import 'package:caneta_plus/dados/repositorios/onboarding_remoto.dart';
import 'package:caneta_plus/dados/repositorios/tratamento_repositorio.dart';
import 'package:caneta_plus/notificacoes/lembretes.dart';
import 'package:caneta_plus/telas/perfil/editar_tratamento_tela.dart';
import 'package:caneta_plus/tema/tema.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:timezone/timezone.dart' as tz;

import '../onboarding/onboarding_falsos.dart';
import '../registro_ajuda.dart';

/// Quinta 20h desde 01/10/2026 (hoje no teste: segunda, 30/11/2026, 10h).
const _guardado = {
  'id': 't1',
  'medicamento': 'Semaglutida',
  'dose_texto': '0,5 mg',
  'frequencia': 'semanal',
  'dia_semana': 4,
  'horario': '20:00:00',
  'inicio': '2026-10-01',
};

Future<void> _esperar(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 30)),
  );
  await tester.pumpAndSettle();
}

Future<void> _abrir(
  WidgetTester tester,
  AmbienteOnboarding amb, {
  double escala = 1,
  Size tamanho = const Size(390, 844),
}) async {
  tester.view.physicalSize = tamanho;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final roteador = GoRouter(
    initialLocation: '/perfil',
    routes: [
      GoRoute(
        path: '/perfil',
        builder: (_, _) => const Scaffold(body: Text('rota:/perfil')),
      ),
      GoRoute(
        path: '/perfil/tratamento',
        builder: (_, _) => const EditarTratamentoTela(),
      ),
    ],
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: amb.overrides,
      child: MaterialApp.router(
        theme: temaCanetaPlus(),
        routerConfig: roteador,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(escala)),
          child: child!,
        ),
      ),
    ),
  );
  roteador.push('/perfil/tratamento');
  await tester.pumpAndSettle();
  await _esperar(tester);
}

Future<void> _tocar(WidgetTester tester, Finder alvo) async {
  // O foco no campo digitado rola a tela; espera antes de mirar.
  await tester.pumpAndSettle();
  await tester.ensureVisible(alvo);
  await tester.pumpAndSettle();
  await tester.tap(alvo);
  await _esperar(tester);
}

Future<void> _digitar(WidgetTester tester, String rotulo, String texto) async {
  final campo = find.byKey(ValueKey('campo:$rotulo'));
  await tester.ensureVisible(campo);
  await tester.enterText(campo, texto);
}

String _texto(WidgetTester tester, String rotulo) => tester
    .widget<TextFormField>(find.byKey(ValueKey('campo:$rotulo')))
    .controller!
    .text;

Finder _salvar() => find.widgetWithText(FilledButton, 'Salvar');

void main() {
  late AmbienteOnboarding amb;

  setUp(() async {
    amb = AmbienteOnboarding();
    await TratamentoLocal(amb.banco).gravar('u1', _guardado);
    // Lembrete antigo: quinta, 03/12, 20h.
    await amb.notificacoes.agendar(
      IdsLembrete.aplicacao(0),
      TextosLembrete.aplicacaoTitulo,
      TextosLembrete.aplicacaoCorpo,
      tz.TZDateTime(tz.getLocation('America/Sao_Paulo'), 2026, 12, 3, 20),
    );
  });
  tearDown(() => amb.banco.close());

  testWidgets('mesmos textos do passo 3, preenchidos com o tratamento '
      'guardado', (tester) async {
    await _abrir(tester, amb);
    for (final t in [
      'Seu tratamento',
      'Usamos isso só para lembrar você das aplicações. Nada aqui muda sua '
          'prescrição.',
      'Qual medicamento você usa?',
      'Dose atual prescrita',
      'Copie da sua receita. O app nunca sugere nem altera doses.',
      'Frequência',
      'Dia da aplicação',
      'Horário',
      'Quando você começou?',
      'Salvar',
    ]) {
      expect(find.text(t), findsOneWidget, reason: t);
    }
    expect(_texto(tester, 'Dose atual prescrita'), '0,5 mg');
    expect(_texto(tester, 'Horário'), '20:00');
    expect(_texto(tester, 'Quando você começou?'), '01/10/2026');
    bool marcado(String rotulo) => tester
        .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, rotulo))
        .selected;
    expect(marcado('Semaglutida'), isTrue);
    expect(marcado('Semanal'), isTrue);
    expect(marcado('Quinta-feira'), isTrue);
  });

  testWidgets('salvar grava o mesmo tratamento no servidor, atualiza o '
      'guardado e troca os lembretes (RF2)', (tester) async {
    await _abrir(tester, amb);
    await _digitar(tester, 'Dose atual prescrita', '1 mg');
    await _tocar(tester, find.text('Sábado'));
    await _digitar(tester, 'Horário', '09:00');
    await _tocar(tester, _salvar());

    final envio = amb.remoto.de('tratamento').single;
    expect(envio['id'], 't1', reason: 'mesmo tratamento, não um novo');
    expect(envio['paciente_id'], 'u1');
    expect(envio['dose_texto'], '1 mg');
    expect(envio['dia_semana'], 6);
    expect(envio['horario'], '09:00:00');
    expect(envio['encerrado_em'], isNull);

    final guardado = await tester.runAsync(
      () => TratamentoLocal(amb.banco).ler('u1'),
    );
    expect(guardado?.doseTexto, '1 mg');
    expect(guardado?.diaSemana, 6);

    final aplicacoes = amb.notificacoes.aplicacoes;
    expect(aplicacoes, isNotEmpty);
    for (final a in aplicacoes) {
      expect((a.quando.weekday, a.quando.hour), (DateTime.saturday, 9));
    }
    expect(amb.notificacoes.chamadas, contains('cancelarTodos'));

    expect(find.text('rota:/perfil'), findsOneWidget);
    expect(find.text('Tratamento atualizado.'), findsOneWidget);
  });

  testWidgets('sem conexão: mostra a mensagem padrão e não muda nada', (
    tester,
  ) async {
    amb.remoto.erros['tratamento'] = const ErroOnboarding.semConexao();
    await _abrir(tester, amb);
    await _digitar(tester, 'Dose atual prescrita', '1 mg');
    await _tocar(tester, _salvar());
    expect(
      find.text('Sem conexão. Tente de novo quando estiver online.'),
      findsOneWidget,
    );
    final guardado = await tester.runAsync(
      () => TratamentoLocal(amb.banco).ler('u1'),
    );
    expect(guardado?.doseTexto, '0,5 mg');
    expect(amb.notificacoes.chamadas, isNot(contains('cancelarTodos')));
    expect(find.text('rota:/perfil'), findsNothing);
  });

  testWidgets('sem tratamento guardado: explica que precisa de conexão', (
    tester,
  ) async {
    await tester.runAsync(
      () => amb.banco.apagarCache(TratamentoLocal.chave('u1')),
    );
    await _abrir(tester, amb);
    expect(
      find.text(
        'Seu tratamento ainda não foi carregado neste aparelho. Conecte-se à '
        'internet e abra o app de novo.',
      ),
      findsOneWidget,
    );
    expect(_salvar(), findsNothing);
  });

  testWidgets('fonte a 200% em 320 px: sem estouro e alvos ≥ 44', (
    tester,
  ) async {
    await _abrir(tester, amb, escala: 2, tamanho: const Size(320, 640));
    expect(tester.takeException(), isNull);
    await conferirAlvos(tester);
  });
}
