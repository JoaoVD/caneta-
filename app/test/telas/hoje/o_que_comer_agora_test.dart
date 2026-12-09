import 'dart:async';
import 'dart:convert';

import 'package:caneta_plus/dados/conexao.dart';
import 'package:caneta_plus/dados/repositorios/prato_repositorio.dart';
import 'package:caneta_plus/dados/repositorios/rotina_repositorio.dart';
import 'package:caneta_plus/dados/repositorios/sugestao_repositorio.dart';
import 'package:caneta_plus/dominio/rotina.dart';
import 'package:caneta_plus/dominio/sugestao.dart';
import 'package:caneta_plus/telas/hoje/comi_outra_coisa.dart';
import 'package:caneta_plus/telas/hoje/o_que_comer_agora.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../dominio/prato_test.dart' show analiseTeste;
import '../../dominio/sugestao_test.dart' show receitaTeste, respostaTeste;

import 'package:caneta_plus/dominio/prato.dart';

import '../registro_ajuda.dart';

/// Resposta do servidor no dia de `agoraTeste` (01/12, 10h).
JsonRotina _resposta({
  String estado = 'bem',
  bool premium = true,
  bool preferencias = true,
  bool restricaoDesconhecida = false,
  List<JsonRotina>? sugestoes,
}) => {
  ...respostaTeste(
    estado: estado,
    premium: premium,
    preferencias: preferencias,
    restricaoDesconhecida: restricaoDesconhecida,
    sugestoes: sugestoes,
  ),
  'dia': '2026-12-01',
};

class _Servidor {
  final pedidos = <String>[];
  Object? erro;
  JsonRotina Function(String estado) responder = (e) => _resposta(estado: e);

  Future<JsonRotina> ler(String estado) async {
    pedidos.add(estado);
    if (erro != null) throw erro!;
    return responder(estado);
  }
}

void main() {
  late AmbienteRegistro amb;
  late _Servidor servidor;
  late StreamController<List<ConnectivityResult>> conexao;
  var redeInicial = [ConnectivityResult.wifi];

  setUp(() {
    amb = AmbienteRegistro();
    servidor = _Servidor();
    conexao = StreamController.broadcast();
    redeInicial = [ConnectivityResult.wifi];
  });
  tearDown(() async {
    await conexao.close();
    await amb.banco.close();
  });

  Future<void> abrir(
    WidgetTester tester, {
    double escala = 1,
    Size tamanho = const Size(390, 844),
    List<Override> mais = const [],
  }) => abrirRegistro(
    tester,
    amb,
    rota: '/comer-agora',
    tela: Scaffold(
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: const [CartaoOQueComerAgora()],
      ),
    ),
    escala: escala,
    tamanho: tamanho,
    extras: [
      lerSugestaoProvider.overrideWithValue(servidor.ler),
      conectividadeProvider.overrideWithValue(conexao.stream),
      verificarConexaoProvider.overrideWithValue(() async => redeInicial),
      ...mais,
    ],
  );

  Future<JsonRotina> locais() async {
    final texto = await tester0Banco(amb);
    return texto == null ? {} : jsonDecode(texto) as JsonRotina;
  }

  testeRegistro('mostra os estados, a ideia do momento e o porquê', (
    tester,
  ) async {
    await abrir(tester);
    for (final e in EstadoAgora.values) {
      expect(find.widgetWithText(ChoiceChip, e.rotulo), findsOneWidget);
    }
    expect(servidor.pedidos, ['bem']);
    expect(find.text('O QUE EU COMO AGORA? · ALMOÇO'), findsOneWidget);
    expect(find.text('Receita frango'), findsOneWidget);
    expect(find.text('+32 g de proteína'), findsOneWidget);
    expect(find.text(EstadoAgora.bem.porque), findsOneWidget);
    expect(find.text('0 de 95 g'), findsOneWidget);
    expect(find.text('Faltam 95 g de proteína hoje.'), findsOneWidget);
    // Premium: sem convite para assinar.
    expect(find.text(TextosComerAgora.maisIdeias), findsNothing);
  });

  testeRegistro('escolher "Com enjoo" pede as ideias leves e explica', (
    tester,
  ) async {
    servidor.responder = (e) => _resposta(
      estado: e,
      sugestoes: e == 'enjoo' ? [receitaTeste('sopa', 15, leve: true)] : null,
    );
    await abrir(tester);
    await tocar(tester, find.widgetWithText(ChoiceChip, 'Com enjoo'));
    await tester.pumpAndSettle();
    expect(servidor.pedidos, ['bem', 'enjoo']);
    expect(find.text('Receita sopa'), findsOneWidget);
    expect(find.text(EstadoAgora.enjoo.porque), findsOneWidget);
  });

  testeRegistro('"Outra ideia" passa para a próxima e volta ao começo', (
    tester,
  ) async {
    await abrir(tester);
    await tocar(tester, find.text(TextosComerAgora.outraIdeia));
    expect(find.text('Receita sopa'), findsOneWidget);
    await tocar(tester, find.text(TextosComerAgora.outraIdeia));
    expect(find.text('Receita frango'), findsOneWidget);
  });

  testeRegistro('"Comi isso" registra a sugestão e soma a proteína', (
    tester,
  ) async {
    await abrir(tester);
    await tocar(tester, find.text(TextosComerAgora.comiIsso));
    await tester.pumpAndSettle();
    final linha = (await locais())['refeicao:2026-12-01:almoco'] as JsonRotina;
    expect(linha['resultado'], 'sugerida');
    expect(linha['receita_codigo'], 'frango');
    expect(linha['proteina_g'], 32);
    expect(amb.avisos, 1);
    expect(find.text('Almoço registrado.'), findsOneWidget);
    expect(find.text('32 de 95 g'), findsOneWidget);
    expect(find.text('Faltam 63 g de proteína hoje.'), findsOneWidget);
  });

  testeRegistro('"Comi outra coisa" registra a proteína informada', (
    tester,
  ) async {
    await abrir(tester);
    await tocar(tester, find.text(TextosComerAgora.comiOutra));
    await tester.pumpAndSettle();
    // sem a análise de foto disponível, só há "Registrar sem foto"
    expect(find.text(TextosComiOutra.camera), findsNothing);
    await tester.tap(find.text(TextosComiOutra.semFoto));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '200');
    await tester.tap(find.text(TextosComiOutra.registrar));
    await tester.pumpAndSettle();
    expect(find.text(TextosComiOutra.outraInvalida), findsOneWidget);
    await tester.enterText(find.byType(TextField), '20');
    await tester.tap(find.text(TextosComiOutra.registrar));
    await tester.pumpAndSettle();
    await esperarBanco(tester);
    await tester.pumpAndSettle();
    final linha = (await locais())['refeicao:2026-12-01:almoco'] as JsonRotina;
    expect(linha['resultado'], 'outra');
    expect(linha['receita_codigo'], isNull);
    expect(linha['proteina_g'], 20);
    expect(find.text('20 de 95 g'), findsOneWidget);
  });

  testeRegistro('"Comi outra coisa" sem estimativa registra 0 g', (
    tester,
  ) async {
    await abrir(tester);
    await tocar(tester, find.text(TextosComerAgora.comiOutra));
    await tester.pumpAndSettle();
    // sem a análise de foto disponível, só há "Registrar sem foto"
    expect(find.text(TextosComiOutra.camera), findsNothing);
    await tester.tap(find.text(TextosComiOutra.semFoto));
    await tester.pumpAndSettle();
    await tester.tap(find.text(TextosComiOutra.semEstimativa));
    await tester.pumpAndSettle();
    await esperarBanco(tester);
    await tester.pumpAndSettle();
    final linha = (await locais())['refeicao:2026-12-01:almoco'] as JsonRotina;
    expect((linha['resultado'], linha['proteina_g']), ('outra', 0));
  });

  testeRegistro('"Comi outra coisa" com foto: câmera, galeria e aviso', (
    tester,
  ) async {
    final pedidas = <OrigemFoto>[];
    await abrir(
      tester,
      mais: [
        analisarPratoProvider.overrideWithValue(
          (_) async => AnalisePrato.fromJson(analiseTeste()),
        ),
        escolherFotoProvider.overrideWithValue((origem) async {
          pedidas.add(origem);
          return null; // a pessoa desistiu
        }),
      ],
    );
    await tocar(tester, find.text(TextosComerAgora.comiOutra));
    await tester.pumpAndSettle();
    expect(find.text(TextosComiOutra.fotoAviso), findsOneWidget);
    await tester.tap(find.text(TextosComiOutra.camera));
    await tester.pumpAndSettle();
    await tocar(tester, find.text(TextosComerAgora.comiOutra));
    await tester.pumpAndSettle();
    await tester.tap(find.text(TextosComiOutra.galeria));
    await tester.pumpAndSettle();
    expect(pedidas, [OrigemFoto.camera, OrigemFoto.galeria]);
    // desistir não registra nada
    expect(await tester0Banco(amb), isNull);
  });

  testeRegistro('câmera indisponível: explica como liberar', (tester) async {
    await abrir(
      tester,
      mais: [
        analisarPratoProvider.overrideWithValue(
          (_) async => AnalisePrato.fromJson(analiseTeste()),
        ),
        escolherFotoProvider.overrideWithValue(
          (_) async => throw Exception('sem permissão'),
        ),
      ],
    );
    await tocar(tester, find.text(TextosComerAgora.comiOutra));
    await tester.pumpAndSettle();
    await tester.tap(find.text(TextosComiOutra.camera));
    await tester.pumpAndSettle();
    expect(find.text(TextosComiOutra.fotoIndisponivel), findsOneWidget);
  });

  testeRegistro('gratuito: convite discreto para mais ideias', (tester) async {
    servidor.responder = (e) => _resposta(estado: e, premium: false);
    await abrir(tester);
    expect(find.text(TextosComerAgora.maisIdeias), findsOneWidget);
  });

  testeRegistro('sem preferências, restrição desconhecida ou sem ideias', (
    tester,
  ) async {
    servidor.responder = (e) => switch (e) {
      'bem' => _resposta(estado: e, preferencias: false),
      'enjoo' => _resposta(estado: e, restricaoDesconhecida: true),
      _ => _resposta(estado: e, sugestoes: []),
    };
    await abrir(tester);
    expect(find.text(TextosComerAgora.semPreferencias), findsOneWidget);
    expect(find.text(TextosComerAgora.comiIsso), findsNothing);
    await tocar(tester, find.widgetWithText(ChoiceChip, 'Com enjoo'));
    await tester.pumpAndSettle();
    expect(find.text(TextosComerAgora.restricao), findsOneWidget);
    await tocar(tester, find.widgetWithText(ChoiceChip, 'Sem fome'));
    await tester.pumpAndSettle();
    expect(find.text(TextosComerAgora.nenhuma), findsOneWidget);
    // A proteína do dia aparece mesmo sem ideia.
    expect(find.text('0 de 95 g'), findsOneWidget);
  });

  testeRegistro('sem conexão e nada guardado: avisa, sem erro técnico', (
    tester,
  ) async {
    redeInicial = [ConnectivityResult.none];
    servidor.erro = Exception('sem rede');
    await abrir(tester);
    expect(find.text(TextosComerAgora.semConexao), findsOneWidget);
    expect(find.text(TextosComerAgora.erro), findsNothing);
  });

  testeRegistro('erro do servidor: oferece tentar de novo', (tester) async {
    servidor.erro = Exception('500');
    await abrir(tester);
    expect(find.text(TextosComerAgora.erro), findsOneWidget);
    servidor.erro = null;
    await tocar(tester, find.text(TextosComerAgora.tentar));
    await tester.pumpAndSettle();
    expect(find.text('Receita frango'), findsOneWidget);
  });

  testeRegistro('320 px com fonte a 200%: sem estouro e alvos ≥ 44', (
    tester,
  ) async {
    await abrir(tester, escala: 2, tamanho: const Size(320, 640));
    expect(tester.takeException(), isNull);
    await conferirAlvos(tester);
  });
}

/// Cache local da semana de `agoraTeste` (segunda, 30/11).
Future<String?> tester0Banco(AmbienteRegistro amb) =>
    amb.banco.lerCache(chaveRotinaLocal('u1', '2026-11-30'));
