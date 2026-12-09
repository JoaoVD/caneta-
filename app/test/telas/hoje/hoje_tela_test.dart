import 'dart:async';
import 'dart:ui' show SemanticsAction;

import 'package:caneta_plus/app.dart';
import 'package:caneta_plus/dados/conexao.dart';
import 'package:caneta_plus/dados/local/banco.dart';
import 'package:caneta_plus/dados/providers.dart';
import 'package:caneta_plus/dados/repositorios/conta_repositorio.dart';
import 'package:caneta_plus/dados/repositorios/conteudo_repositorio.dart';
import 'package:caneta_plus/dados/repositorios/perfil_repositorio.dart';
import 'package:caneta_plus/dados/repositorios/sugestao_repositorio.dart';
import 'package:caneta_plus/dados/repositorios/tratamento_repositorio.dart';
import 'package:caneta_plus/dados/sync/historico.dart';
import 'package:caneta_plus/dominio/modelos.dart';
import 'package:caneta_plus/telas/caneta/registrar_aplicacao_folha.dart';
import 'package:caneta_plus/telas/comum/barra_navegacao.dart';
import 'package:caneta_plus/telas/comum/logo_caneta.dart';
import 'package:caneta_plus/telas/comum/marca_caneta.dart';
import 'package:caneta_plus/telas/hoje/hoje_tela.dart';
import 'package:caneta_plus/telas/hoje/o_que_comer_agora.dart';
import 'package:caneta_plus/tema/tema.dart';
import 'package:caneta_plus/tema/tokens.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../dados/historico_falso.dart';
import '../../dados/repositorios/conta_falsa.dart';
import '../../dados/repositorios/conteudo_falso.dart';
import '../../dominio/sugestao_test.dart' show respostaTeste;
import '../registro_ajuda.dart';

/// Quinta 20h desde quinta, 22/10/2026: hoje (terça, 01/12) é a semana 6.
Map<String, Object?> _tratamento({String inicio = '2026-10-22'}) => {
  'id': 't1',
  'medicamento': 'Semaglutida',
  'dose_texto': '0,5 mg',
  'frequencia': 'semanal',
  'dia_semana': 4,
  'horario': '20:00:00',
  'inicio': inicio,
};

class _Ambiente {
  final banco = BancoLocal.emMemoria(pacienteAtual: () => 'u1');
  final conexao = StreamController<List<ConnectivityResult>>.broadcast();
  var conexaoInicial = [ConnectivityResult.wifi];
  String? usuario = 'u1';
  final conta = ContaFalsa(EstadoConta.pronto);
  LerSugestao? lerSugestao;
  late GoRouter roteador;

  Future<void> preparar(
    WidgetTester tester, {
    String? nome = 'Marina Souza',
    String inicio = '2026-10-22',
    bool aplicouNaSemana = true,
    DateTime? ultimoPeso,
  }) => tester.runAsync(() async {
    await TratamentoLocal(banco).gravar('u1', _tratamento(inicio: inicio));
    if (nome != null) {
      await PerfilLocal(banco).atualizar('u1', (_) async => nome);
    }
    if (aplicouNaSemana) {
      await banco.salvarAplicacao(
        id: 'a1',
        aplicadaEm: DateTime(2026, 11, 26, 20, 5),
        doseTexto: '0,5 mg',
        local: LocalAplicacao.coxaDir,
      );
    }
    if (ultimoPeso != null) {
      await banco.salvarPeso(id: 'p1', medidoEm: ultimoPeso, pesoKg: 80);
    }
  });

  Future<void> abrir(
    WidgetTester tester, {
    double escala = 1,
    Size tamanho = const Size(390, 844),
  }) async {
    tester.view.physicalSize = tamanho;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    roteador = GoRouter(
      initialLocation: '/hoje',
      routes: [
        GoRoute(path: '/hoje', builder: (_, _) => const HojeTela()),
        for (final r in ['/sintomas', '/peso', '/agua', '/caneta', '/comer'])
          GoRoute(
            path: r,
            builder: (_, _) => Scaffold(body: Text('rota:$r')),
          ),
      ],
    );
    addTearDown(roteador.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          bancoLocalProvider.overrideWithValue(banco),
          usuarioAtualProvider.overrideWithValue(() => usuario),
          contaRepositorioProvider.overrideWithValue(conta),
          relogioProvider.overrideWithValue(() => agoraTeste),
          aposRegistroProvider.overrideWithValue(() {}),
          if (lerSugestao != null)
            lerSugestaoProvider.overrideWithValue(lerSugestao!),
          conteudoRemotoProvider.overrideWithValue(
            ConteudoRemotoFalso()..erro = Exception('sem internet'),
          ),
          conectividadeProvider.overrideWithValue(conexao.stream),
          verificarConexaoProvider.overrideWithValue(
            () async => conexaoInicial,
          ),
        ],
        child: MaterialApp.router(
          theme: temaCanetaPlus(),
          locale: idiomaApp,
          supportedLocales: const [idiomaApp],
          localizationsDelegates: traducoesApp,
          routerConfig: roteador,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(escala),
              alwaysUse24HourFormat: true,
            ),
            child: child!,
          ),
        ),
      ),
    );
    await esperarBanco(tester);
    await tester.pumpAndSettle();
  }
}

void main() {
  late _Ambiente amb;

  setUp(() => amb = _Ambiente());
  tearDown(() async {
    await amb.conexao.close();
    await amb.banco.close();
  });

  Finder textoRico(String t) => find.textContaining(t, findRichText: true);

  group('saudação', () {
    testeRegistro('marca "C" + selo, como no mock, lida como "Caneta+"', (
      tester,
    ) async {
      final semantica = tester.ensureSemantics();
      await amb.preparar(tester);
      await amb.abrir(tester);
      expect(find.bySemanticsLabel('Caneta+'), findsOneWidget);
      expect(find.byType(MarcaCaneta), findsNothing);
      final selo = find.byWidgetPredicate(
        (w) => w is CustomPaint && w.painter is SeloCanetaPintor,
      );
      expect(selo, findsOneWidget);
      expect(tester.getSize(selo), const Size(20, 20));
      // Fundo accent com raio sm (escala 20/30) e a cruz em ink.
      expect(
        tester.renderObject(selo),
        paints
          ..rrect(
            rrect: RRect.fromLTRBR(0, 0, 30, 30, const Radius.circular(9)),
            color: Cores.accent,
          )
          ..rrect(color: Cores.ink)
          ..rrect(color: Cores.ink),
      );
      semantica.dispose();
    });

    testeRegistro('primeiro nome e "dia, data · semana N"', (tester) async {
      await amb.preparar(tester);
      await amb.abrir(tester);
      expect(find.text('Oi, Marina'), findsOneWidget);
      expect(find.text('terça, 1 de dezembro · semana 6'), findsOneWidget);
    });

    testeRegistro('sem nome guardado: saudação sem nome', (tester) async {
      await amb.preparar(tester, nome: null);
      await amb.abrir(tester);
      expect(find.text('Oi!'), findsOneWidget);
      expect(find.textContaining('Oi,'), findsNothing);
    });

    testeRegistro('antes do início: sem semana', (tester) async {
      await amb.preparar(tester, inicio: '2026-12-05', aplicouNaSemana: false);
      await amb.abrir(tester);
      expect(find.text('terça, 1 de dezembro'), findsOneWidget);
      expect(find.textContaining(RegExp(r'semana \d')), findsNothing);
    });
  });

  group('próxima aplicação', () {
    testeRegistro('em dia: dia e hora previstos e local sugerido', (
      tester,
    ) async {
      await amb.preparar(tester);
      await amb.abrir(tester);
      expect(find.text('PRÓXIMA APLICAÇÃO'), findsOneWidget);
      expect(find.text('Quinta, 20h'), findsOneWidget);
      // Depois de coxa direita, o rodízio sugere braço esquerdo.
      expect(find.text('Sugestão de local: braço esquerdo'), findsOneWidget);
      expect(find.text('Aplicação atrasada'), findsNothing);
      expect(find.text('Registrar agora'), findsNothing);
    });

    testeRegistro('atrasada: "Aplicação atrasada" e "Registrar agora" abre o '
        'registro da Caneta', (tester) async {
      await amb.preparar(tester, aplicouNaSemana: false);
      await amb.abrir(tester);
      expect(find.text('Aplicação atrasada'), findsOneWidget);
      expect(find.text('Prevista para quinta, 20h'), findsOneWidget);
      await tocar(tester, find.text('Registrar agora'));
      await tester.pumpAndSettle();
      expect(find.byType(RegistrarAplicacaoFolha), findsOneWidget);
    });
  });

  testeRegistro('reinstalação: a aplicação de ontem baixada do servidor '
      'tira o atraso e segue o rodízio', (tester) async {
    await amb.preparar(tester, aplicouNaSemana: false);
    final remoto = HistoricoRemotoFalso()
      ..linhas[NomeTabela.aplicacoes] = [
        {
          'id': 'a1',
          'paciente_id': 'u1',
          'aplicada_em': DateTime(2026, 11, 30, 20).toUtc().toIso8601String(),
          'dose_texto': '0,5 mg',
          'local': 'coxa_dir',
        },
      ];
    await tester.runAsync(
      () => BaixarHistorico(amb.banco, remoto, agora: () => agoraTeste)('u1'),
    );
    await amb.abrir(tester);
    expect(find.text('Aplicação atrasada'), findsNothing);
    expect(find.text('Quinta, 20h'), findsOneWidget);
    expect(find.text('Sugestão de local: braço esquerdo'), findsOneWidget);
  });

  group('água', () {
    testeRegistro('"+ 250 ml" soma no cartão e pode ser desfeito', (
      tester,
    ) async {
      await amb.preparar(tester);
      await tester.runAsync(
        () =>
            amb.banco.salvarAgua(id: 'w1', registradoEm: agoraTeste, ml: 1000),
      );
      await amb.abrir(tester);
      expect(find.text('ÁGUA'), findsOneWidget);
      // Sem peso: meta mínima de 1.500 ml.
      expect(textoRico('1,0 de 1,5 L'), findsOneWidget);
      expect(find.bySemanticsLabel('Água: 1.000 de 1.500 ml'), findsOneWidget);

      await tocar(tester, find.text('+ 250 ml'));
      await tester.pump();
      // Uma casa, para baixo: 1.250 ml aparece como 1,2 L.
      expect(textoRico('1,2 de 1,5 L'), findsOneWidget);
      expect(find.bySemanticsLabel('Água: 1.250 de 1.500 ml'), findsOneWidget);
      expect(find.text('250 ml registrados.'), findsOneWidget);

      await tester.pumpAndSettle();
      await tester.tap(find.text('Desfazer'));
      await tester.pump();
      await esperarBanco(tester);
      await tester.pumpAndSettle();
      expect(find.text('Registro desfeito.'), findsOneWidget);
      expect(textoRico('1,0 de 1,5 L'), findsOneWidget);
    });

    testeRegistro('meta em litros arredondada para cima; total para baixo', (
      tester,
    ) async {
      await amb.preparar(tester);
      await tester.runAsync(() async {
        await amb.banco.gravarCache('meta_agua:u1', '2750');
        await amb.banco.salvarAgua(
          id: 'w1',
          registradoEm: agoraTeste,
          ml: 2750,
        );
      });
      await amb.abrir(tester);
      expect(textoRico('2,7 de 2,8 L'), findsOneWidget);
    });

    testeRegistro('com leitor de tela, o cartão também abre Água', (
      tester,
    ) async {
      final semantica = tester.ensureSemantics();
      await amb.preparar(tester);
      await amb.abrir(tester);
      final cartao = find.bySemanticsLabel(RegExp('^Água: '));
      expect(
        tester
            .getSemantics(cartao)
            .getSemanticsData()
            .hasAction(SemanticsAction.tap),
        isTrue,
      );
      tester.semantics.tap(find.semantics.byLabel(RegExp('^Água: ')));
      await tester.pumpAndSettle();
      expect(find.text('rota:/agua'), findsOneWidget);
      semantica.dispose();
    });

    testeRegistro('ao sair da conta ou trocar de paciente, o desfazer da '
        'água some e não apaga mais nada', (tester) async {
      await amb.preparar(tester);
      await amb.abrir(tester);
      await tocar(tester, find.text('+ 250 ml'));
      await tester.pumpAndSettle();
      expect(find.text('Desfazer'), findsOneWidget);

      amb.usuario = 'u2';
      amb.conta.emitir(EstadoConta.pronto);
      amb.usuario = null;
      amb.conta.emitir(EstadoConta.deslogado);
      await tester.pump();
      await tester.pumpAndSettle();
      expect(find.text('Desfazer'), findsNothing);
      final ml = await tester.runAsync(
        () async => (await amb.banco.observarAgua(paciente: 'u1').first)
            .map((a) => a.ml)
            .toList(),
      );
      expect(ml, [250]);
    });

    testeRegistro('o cartão abre Água com voltar', (tester) async {
      await amb.preparar(tester);
      await amb.abrir(tester);
      await tocar(tester, find.bySemanticsLabel(RegExp('^Água: ')));
      await tester.pumpAndSettle();
      expect(find.text('rota:/agua'), findsOneWidget);
      expect(amb.roteador.canPop(), isTrue);
    });
  });

  group('sintomas', () {
    testeRegistro('"Como você está hoje?" abre Sintomas com push e o voltar '
        'retorna a Hoje', (tester) async {
      await amb.preparar(tester);
      await amb.abrir(tester);
      expect(find.text('Registre sintomas em 10 segundos'), findsOneWidget);
      await tocar(tester, find.text('Como você está hoje?'));
      await tester.pumpAndSettle();
      expect(find.text('rota:/sintomas'), findsOneWidget);
      expect(amb.roteador.canPop(), isTrue);
      amb.roteador.pop();
      await tester.pumpAndSettle();
      expect(find.text('Como você está hoje?'), findsOneWidget);
    });
  });

  group('lembrete de peso', () {
    testeRegistro('7 dias desde o último peso: aparece e abre Peso', (
      tester,
    ) async {
      await amb.preparar(tester, ultimoPeso: DateTime(2026, 11, 24, 8));
      await amb.abrir(tester);
      expect(find.text(TextosHoje.pesoTitulo), findsOneWidget);
      await tocar(tester, find.text(TextosHoje.pesoTitulo));
      await tester.pumpAndSettle();
      expect(find.text('rota:/peso'), findsOneWidget);
      expect(amb.roteador.canPop(), isTrue);
    });

    testeRegistro('6 dias: não aparece', (tester) async {
      await amb.preparar(tester, ultimoPeso: DateTime(2026, 11, 25, 8));
      await amb.abrir(tester);
      expect(find.text(TextosHoje.pesoTitulo), findsNothing);
    });

    testeRegistro('nenhum peso registrado: aparece', (tester) async {
      await amb.preparar(tester);
      await amb.abrir(tester);
      expect(find.text(TextosHoje.pesoTitulo), findsOneWidget);
    });
  });

  group('sem conexão', () {
    const aviso = 'Sem conexão — seus registros serão enviados depois';

    testeRegistro('fila pendente e sem conexão: aviso; conexão volta: some', (
      tester,
    ) async {
      amb.conexaoInicial = [ConnectivityResult.none];
      await amb.preparar(tester); // a aplicação fica na fila
      await amb.abrir(tester);
      expect(find.text(aviso), findsOneWidget);

      amb.conexao.add([ConnectivityResult.wifi]);
      await esperarBanco(tester);
      expect(find.text(aviso), findsNothing);
    });

    testeRegistro('fila pendente com conexão: sem aviso', (tester) async {
      await amb.preparar(tester);
      await amb.abrir(tester);
      expect(find.text(aviso), findsNothing);
    });

    testeRegistro('sem conexão e fila vazia: sem aviso', (tester) async {
      amb.conexaoInicial = [ConnectivityResult.none];
      await amb.preparar(tester);
      await tester.runAsync(() async {
        for (final i in await amb.banco.filaOrdenada()) {
          await amb.banco.removerItem(i.id);
        }
      });
      await amb.abrir(tester);
      expect(find.text(aviso), findsNothing);
    });
  });

  testeRegistro('barra de navegação com Hoje selecionado; sem proteína '
      'nem almoço', (tester) async {
    await amb.preparar(tester);
    await amb.abrir(tester);
    final barra = tester.widget<BarraNavegacao>(find.byType(BarraNavegacao));
    expect(barra.indiceAtual, 0);
    for (final fora in ['PROTEÍNA', 'Comi', 'Começar']) {
      expect(find.textContaining(fora), findsNothing, reason: fora);
    }
  });

  testeRegistro('320 px com fonte a 200%: sem estouro e alvos ≥ 44', (
    tester,
  ) async {
    amb.conexaoInicial = [ConnectivityResult.none];
    await amb.preparar(tester, aplicouNaSemana: false);
    await amb.abrir(tester, escala: 2, tamanho: const Size(320, 640));
    expect(tester.takeException(), isNull);
    // Todos os cartões cabem rolando, sem estourar.
    for (final t in [
      'Aplicação atrasada',
      'Registrar agora',
      '+ 250 ml',
      'Como você está hoje?',
      TextosHoje.pesoTitulo,
    ]) {
      await tester.scrollUntilVisible(
        find.text(t),
        100,
        scrollable: find.byType(Scrollable).first,
      );
      expect(tester.takeException(), isNull, reason: t);
    }
    await conferirAlvos(tester);
  });

  testeRegistro('"O que eu como agora?" fica no topo, antes da aplicação', (
    tester,
  ) async {
    amb.lerSugestao = (estado) async => {
      ...respostaTeste(estado: estado),
      'dia': '2026-12-01',
    };
    await amb.preparar(tester);
    await amb.abrir(tester);
    final comer = tester.getTopLeft(find.text(TextosComerAgora.comoEsta));
    final aplicacao = tester.getTopLeft(find.text(TextosHoje.proxima));
    expect(comer.dy, lessThan(aplicacao.dy));
    expect(find.text('Receita frango'), findsOneWidget);
  });
}
