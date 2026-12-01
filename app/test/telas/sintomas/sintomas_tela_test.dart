import 'package:caneta_plus/app.dart';
import 'package:caneta_plus/dados/local/banco.dart';
import 'package:caneta_plus/dados/providers.dart';
import 'package:caneta_plus/dados/repositorios/conta_repositorio.dart';
import 'package:caneta_plus/dados/repositorios/conteudo_repositorio.dart';
import 'package:caneta_plus/dominio/alarmes.dart';
import 'package:caneta_plus/telas/comum/abrir_link.dart';
import 'package:caneta_plus/telas/sintomas/sintomas_tela.dart';
import 'package:caneta_plus/tema/tema.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../dados/repositorios/conta_falsa.dart';
import '../../dados/repositorios/conteudo_falso.dart';

/// Terça, 01/12/2026, 10h.
final _agora = DateTime(2026, 12, 1, 10);

class _Ambiente {
  final banco = BancoLocal.emMemoria(pacienteAtual: () => 'u1');

  /// Sem internet: toda leitura do servidor falha.
  final remoto = ConteudoRemotoFalso()..erro = Exception('sem internet');
  final links = <Uri>[];
  var abreLink = true;
  var avisos = 0;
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
  final roteador = GoRouter(
    initialLocation: '/sintomas',
    routes: [
      GoRoute(path: '/sintomas', builder: (_, _) => const SintomasTela()),
      GoRoute(
        path: '/em-breve',
        builder: (_, _) => const Scaffold(body: Text('rota:/em-breve')),
      ),
    ],
  );
  await tester.pumpWidget(
    ProviderScope(
      // Nova chave: reabrir a tela recria os providers (como sair e voltar).
      key: UniqueKey(),
      overrides: [
        bancoLocalProvider.overrideWithValue(amb.banco),
        usuarioAtualProvider.overrideWithValue(() => 'u1'),
        contaRepositorioProvider.overrideWithValue(
          ContaFalsa(EstadoConta.pronto),
        ),
        relogioProvider.overrideWithValue(() => _agora),
        aposRegistroProvider.overrideWithValue(() => amb.avisos++),
        conteudoRemotoProvider.overrideWithValue(amb.remoto),
        abrirLinkProvider.overrideWithValue((uri) async {
          amb.links.add(uri);
          return amb.abreLink;
        }),
      ],
      child: MaterialApp.router(
        theme: temaCanetaPlus(usarGoogleFonts: false),
        locale: idiomaApp,
        supportedLocales: const [idiomaApp],
        localizationsDelegates: traducoesApp,
        routerConfig: roteador,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(escala)),
          child: child!,
        ),
      ),
    ),
  );
  await _esperarBanco(tester);
}

/// Desmonta a tela e deixa o drift fechar as consultas observadas.
Future<void> _fechar(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
}

void _teste(String nome, Future<void> Function(WidgetTester) corpo) =>
    testWidgets(nome, (tester) async {
      await corpo(tester);
      await _fechar(tester);
    });

Future<void> _tocar(WidgetTester tester, Finder alvo) async {
  await tester.scrollUntilVisible(alvo, 100);
  await tester.ensureVisible(alvo);
  await tester.pumpAndSettle();
  await tester.tap(alvo);
  await tester.pumpAndSettle();
}

Future<void> _salvar(WidgetTester tester) async {
  await _tocar(tester, find.text('Salvar registro'));
  await _esperarBanco(tester);
}

const _alarmeVomito = 'Vômitos que impedem beber líquidos';

void main() {
  late _Ambiente amb;

  setUp(() => amb = _Ambiente());
  tearDown(() => amb.banco.close());

  _teste('textos aprovados, legenda e a lista de sinais de alarme', (
    tester,
  ) async {
    await _abrir(tester, amb);
    for (final t in [
      'terça, 1 de dezembro',
      'Como você está?',
      '0 = nada · 1 = leve · 2 = moderado · 3 = forte',
      'Náusea',
      'Vômito',
      'Intestino preso',
      'Azia',
      'Cansaço',
      'Tontura',
      'Falta de apetite',
      'Diarreia',
      'Sinais de alarme',
      'Dor forte na barriga que não passa',
      _alarmeVomito,
      'Dor forte com febre ou pele amarelada',
      'Marcou algum? Procure atendimento médico agora. Seu médico vinculado '
          'também será avisado.',
      'Salvar registro',
    ]) {
      await tester.scrollUntilVisible(find.text(t), 100);
      expect(find.text(t), findsOneWidget, reason: t);
    }
    expect(find.text(textoAlarme), findsNothing);
    expect(find.text('Ligar 192'), findsNothing);
    expect(find.textContaining('dose'), findsNothing);
    expect(find.textContaining('modo dia de náusea'), findsNothing);
  });

  _teste('sem internet e sem cache: marcar um alarme mostra o aviso na hora '
      'e o registro fica na fila', (tester) async {
    await _abrir(tester, amb);
    expect(
      await tester.runAsync(
        () => amb.banco.lerCache(ConteudoRepositorio.chaveSinais),
      ),
      isNull,
    );

    await _tocar(tester, find.text(_alarmeVomito));
    // Antes de salvar: aviso com o texto exato e o botão de ligar.
    expect(find.text(textoAlarme), findsOneWidget);
    expect(find.text('Ligar 192'), findsOneWidget);
    expect(find.byIcon(Icons.warning_amber_rounded), findsWidgets);
    expect(await tester.runAsync(() => amb.banco.contarFila()), 0);

    await _salvar(tester);
    expect(find.text('Registro salvo.'), findsOneWidget);
    expect(find.text(textoAlarme), findsOneWidget);
    final (fila, sintomas) = (await tester.runAsync(
      () async => (
        await amb.banco.filaOrdenada(),
        await amb.banco.observarSintomas().first,
      ),
    ))!;
    expect(fila.single.tabela, NomeTabela.sintomas);
    expect(fila.single.registroId, sintomas.single.id);
    expect(sintomas.single.alarmes, ['vomitos_sem_hidratar']);
    expect(sintomas.single.dia, DateTime(2026, 12, 1));
    expect(amb.avisos, 1, reason: 'salvar dispara a sincronização');
  });

  _teste('desmarcar todos os alarmes tira o aviso', (tester) async {
    await _abrir(tester, amb);
    await _tocar(tester, find.text(_alarmeVomito));
    expect(find.text(textoAlarme), findsOneWidget);
    await _tocar(tester, find.text(_alarmeVomito));
    expect(find.text(textoAlarme), findsNothing);
    expect(find.text('Ligar 192'), findsNothing);
  });

  _teste('Ligar 192 abre o telefone com tel:192', (tester) async {
    await _abrir(tester, amb);
    await _tocar(tester, find.text('Dor forte na barriga que não passa'));
    await _tocar(tester, find.text('Ligar 192'));
    expect(amb.links, [Uri.parse('tel:192')]);
  });

  _teste('sem app de telefone: avisa para ligar 192', (tester) async {
    amb.abreLink = false;
    await _abrir(tester, amb);
    await _tocar(tester, find.text('Dor forte na barriga que não passa'));
    await _tocar(tester, find.text('Ligar 192'));
    expect(
      find.text('Não foi possível abrir o telefone. Ligue para o 192.'),
      findsOneWidget,
    );
  });

  _teste('náusea 2 mostra o cartão do modo dia de náusea, que leva a '
      '"Em breve"; náusea 1 não', (tester) async {
    await _abrir(tester, amb);
    await _tocar(tester, find.byKey(const ValueKey('nausea:1')));
    expect(find.textContaining('modo dia de náusea'), findsNothing);

    await _tocar(tester, find.byKey(const ValueKey('nausea:2')));
    const cartao =
        'Náusea moderada hoje. Quer trocar o cardápio pelo modo dia de '
        'náusea?';
    expect(find.text(cartao), findsOneWidget);
    await _tocar(tester, find.byKey(const ValueKey('nausea:3')));
    expect(
      find.text(
        'Náusea forte hoje. Quer trocar o cardápio pelo modo dia de náusea?',
      ),
      findsOneWidget,
    );
    await _tocar(tester, find.textContaining('modo dia de náusea'));
    expect(find.text('rota:/em-breve'), findsOneWidget);
  });

  _teste('leitores de tela anunciam a intensidade e qual está escolhida', (
    tester,
  ) async {
    final semantica = tester.ensureSemantics();
    await _abrir(tester, amb);
    expect(find.bySemanticsLabel('Náusea: 2 de 3'), findsOneWidget);
    expect(find.bySemanticsLabel('Intestino preso: 0 de 3'), findsOneWidget);
    expect(
      tester.getSemantics(find.bySemanticsLabel('Náusea: 2 de 3')),
      isSemantics(isButton: true, isSelected: false, hasTapAction: true),
    );
    await _tocar(tester, find.byKey(const ValueKey('nausea:2')));
    expect(
      tester.getSemantics(find.bySemanticsLabel('Náusea: 2 de 3')),
      isSemantics(isButton: true, isSelected: true, hasTapAction: true),
    );
    semantica.dispose();
  });

  _teste('salvar duas vezes no mesmo dia substitui (uma linha só) e a tela '
      'abre com o registro de hoje', (tester) async {
    await _abrir(tester, amb);
    await _tocar(tester, find.byKey(const ValueKey('nausea:2')));
    await _salvar(tester);

    // Reabre: o registro de hoje volta preenchido.
    await _fechar(tester);
    await _abrir(tester, amb);
    expect(
      find.text(
        'Náusea moderada hoje. Quer trocar o cardápio pelo modo '
        'dia de náusea?',
      ),
      findsOneWidget,
    );
    await _tocar(tester, find.byKey(const ValueKey('nausea:3')));
    await _tocar(tester, find.byKey(const ValueKey('azia:1')));
    await _salvar(tester);

    final (fila, sintomas) = (await tester.runAsync(
      () async => (
        await amb.banco.filaOrdenada(),
        await amb.banco.observarSintomas().first,
      ),
    ))!;
    expect(sintomas, hasLength(1));
    expect(sintomas.single.nausea, 3);
    expect(sintomas.single.azia, 1);
    expect(sintomas.single.vomito, isNull);
    expect(fila, hasLength(1));
  });

  _teste('nada marcado: salvar fica desativado', (tester) async {
    await _abrir(tester, amb);
    await tester.scrollUntilVisible(find.text('Salvar registro'), 100);
    final botao = tester.widget<FilledButton>(
      find.ancestor(
        of: find.text('Salvar registro'),
        matching: find.byType(FilledButton),
      ),
    );
    expect(botao.onPressed, isNull);
  });

  _teste('fonte a 200% em 320 px: sem estouro e botões ≥ 44', (tester) async {
    await _abrir(tester, amb, escala: 2, tamanho: const Size(320, 640));
    expect(tester.takeException(), isNull);
    for (final chave in ['nausea:0', 'nausea:3', 'diarreia:3']) {
      final alvo = find.byKey(ValueKey(chave));
      await tester.scrollUntilVisible(alvo, 100);
      final tamanho = tester.getSize(alvo);
      expect(tamanho.width, greaterThanOrEqualTo(44), reason: chave);
      expect(tamanho.height, greaterThanOrEqualTo(44), reason: chave);
    }
    await _tocar(tester, find.text(_alarmeVomito));
    await tester.scrollUntilVisible(find.text('Ligar 192'), 100);
    expect(tester.getSize(find.text('Ligar 192')).height, greaterThan(0));
    expect(
      tester
          .getSize(
            find.ancestor(
              of: find.text('Ligar 192'),
              matching: find.byType(FilledButton),
            ),
          )
          .height,
      greaterThanOrEqualTo(44),
    );
    await tester.scrollUntilVisible(find.text('Salvar registro'), 100);
    expect(tester.takeException(), isNull);
  });
}
