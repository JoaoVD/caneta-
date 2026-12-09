import 'dart:convert';
import 'dart:typed_data';

import 'package:caneta_plus/dados/repositorios/prato_repositorio.dart';
import 'package:caneta_plus/dados/repositorios/rotina_repositorio.dart';
import 'package:caneta_plus/dominio/prato.dart';
import 'package:caneta_plus/dominio/rotina.dart';
import 'package:caneta_plus/telas/prato/foto_prato_tela.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../dominio/prato_test.dart' show analiseTeste;
import '../registro_ajuda.dart';

/// PNG de 1 x 1 pixel.
final _png = Uint8List.fromList(
  base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
  ),
);

class _Funcao {
  var chamadas = 0;
  var aceites = 0;
  var consentido = true;
  Object? erro;
  Map<String, dynamic> resposta = analiseTeste();

  Future<AnalisePrato> analisar(FotoEscolhida foto) async {
    chamadas++;
    if (erro != null) throw erro!;
    return AnalisePrato.fromJson(resposta);
  }
}

void main() {
  late AmbienteRegistro amb;
  late _Funcao funcao;

  setUp(() {
    amb = AmbienteRegistro();
    funcao = _Funcao();
  });
  tearDown(() => amb.banco.close());

  Future<void> abrir(
    WidgetTester tester, {
    double escala = 1,
    Size tamanho = const Size(390, 844),
  }) => abrirRegistro(
    tester,
    amb,
    rota: '/prato',
    tela: FotoPratoTela(
      pedido: PedidoFotoPrato(
        foto: FotoEscolhida(_png, 'image/png'),
        momento: MomentoRefeicao.almoco,
        meta: 95,
      ),
    ),
    escala: escala,
    tamanho: tamanho,
    extras: [
      analisarPratoProvider.overrideWithValue(funcao.analisar),
      consentimentoFotoAtivoProvider.overrideWithValue(
        () async => funcao.consentido,
      ),
      aceitarEnvioDaFotoProvider.overrideWithValue(() async {
        funcao.aceites++;
        funcao.consentido = true;
        funcao.erro = null;
      }),
    ],
  );

  Future<JsonRotina> locais() async {
    final texto = await amb.banco.lerCache(
      chaveRotinaLocal('u1', '2026-11-30'),
    );
    return texto == null ? {} : jsonDecode(texto) as JsonRotina;
  }

  testeRegistro('mostra a proteína do prato, os itens e o que é estimativa', (
    tester,
  ) async {
    await abrir(tester);
    expect(funcao.chamadas, 1);
    expect(find.text(TextosPrato.titulo), findsOneWidget);
    expect(find.text(TextosPrato.proteinaRotulo), findsOneWidget);
    expect(find.text('Uns 40 g'), findsOneWidget);
    expect(find.text('Frango grelhado'), findsOneWidget);
    expect(find.text('Farofa'), findsOneWidget);
    expect(find.text('38,4 g'), findsOneWidget);
    // só o item fora da TACO é marcado como estimativa
    expect(find.text(TextosPrato.estimativa), findsOneWidget);
    expect(find.text('Restam 2 fotos grátis nesta semana.'), findsOneWidget);
    expect(find.text('290 kcal'), findsOneWidget);
  });

  testeRegistro('ajustar os gramas muda a proteína', (tester) async {
    await abrir(tester);
    await tocar(tester, find.byTooltip('Mais 10 g de Frango grelhado'));
    await tester.pumpAndSettle();
    expect(find.text('130 g'), findsOneWidget);
    expect(find.text('41,6 g'), findsOneWidget);
    expect(find.text('Uns 43 g'), findsOneWidget);
    await tocar(tester, find.byTooltip('Menos 10 g de Frango grelhado'));
    await tocar(tester, find.byTooltip('Menos 10 g de Frango grelhado'));
    await tester.pumpAndSettle();
    expect(find.text('110 g'), findsOneWidget);
  });

  testeRegistro('registrar grava a refeição com a proteína e volta', (
    tester,
  ) async {
    await abrir(tester);
    await tocar(tester, find.text(TextosPrato.registrar));
    await tester.pumpAndSettle();
    final linha = (await locais())['refeicao:2026-12-01:almoco'] as JsonRotina;
    expect(linha['resultado'], 'outra');
    expect(linha['proteina_g'], 40);
    expect(linha['meta_g'], 95);
    expect(amb.avisos, 1);
    expect(find.text('rota:/hoje'), findsOneWidget);
  });

  testeRegistro('foto sem comida: explica e não registra', (tester) async {
    funcao.resposta = analiseTeste(eComida: false, itens: []);
    await abrir(tester);
    expect(find.text(TextosPrato.semComida), findsOneWidget);
    expect(find.text(TextosPrato.registrar), findsNothing);
    await tocar(tester, find.text(TextosPrato.voltar));
    await tester.pumpAndSettle();
    expect(find.text('rota:/hoje'), findsOneWidget);
  });

  testeRegistro('primeira foto: pede o consentimento e depois analisa', (
    tester,
  ) async {
    funcao.erro = const ErroPrato(MotivoErroPrato.consentimento);
    await abrir(tester);
    expect(find.text(TextosPrato.consentimentoTexto), findsOneWidget);
    expect(find.text(TextosPrato.registrar), findsNothing);
    await tocar(tester, find.text(TextosPrato.consentimentoAceitar));
    await tester.pumpAndSettle();
    expect(funcao.aceites, 1);
    expect(funcao.chamadas, 2);
    expect(find.text('Uns 40 g'), findsOneWidget);
  });

  testeRegistro('sem aceite, a foto não sai do aparelho', (tester) async {
    funcao.consentido = false;
    await abrir(tester);
    expect(find.text(TextosPrato.consentimentoTexto), findsOneWidget);
    expect(funcao.chamadas, 0);
    await tocar(tester, find.text(TextosPrato.consentimentoAceitar));
    await tester.pumpAndSettle();
    expect(funcao.aceites, 1);
    expect(funcao.chamadas, 1);
    expect(find.text('Uns 40 g'), findsOneWidget);
  });

  testeRegistro('teto diário do Premium: explica sem oferecer o Premium', (
    tester,
  ) async {
    funcao.erro = const ErroPrato(MotivoErroPrato.limiteDiario);
    await abrir(tester);
    expect(find.text(TextosPrato.limiteDiario), findsOneWidget);
    expect(find.text(TextosPrato.verPremium), findsNothing);
  });

  testeRegistro('limite do gratuito: oferece o Premium', (tester) async {
    funcao.erro = const ErroPrato(MotivoErroPrato.limite);
    await abrir(tester);
    expect(find.text(TextosPrato.limite), findsOneWidget);
    expect(find.text(TextosPrato.verPremium), findsOneWidget);
    expect(find.text(TextosPrato.tentar), findsNothing);
  });

  testeRegistro('falha do modelo: tentar de novo chama outra vez', (
    tester,
  ) async {
    funcao.erro = const ErroPrato(MotivoErroPrato.modelo);
    await abrir(tester);
    expect(find.text(TextosPrato.erroModelo), findsOneWidget);
    funcao.erro = null;
    await tocar(tester, find.text(TextosPrato.tentar));
    await tester.pumpAndSettle();
    expect(funcao.chamadas, 2);
    expect(find.text('Uns 40 g'), findsOneWidget);
  });

  testeRegistro('sem conexão: mensagem própria', (tester) async {
    funcao.erro = const ErroPrato(MotivoErroPrato.conexao);
    await abrir(tester);
    expect(find.text(TextosPrato.semConexao), findsOneWidget);
  });

  testeRegistro('Premium: sem aviso de fotos restantes', (tester) async {
    funcao.resposta = analiseTeste(premium: true, restantes: null);
    await abrir(tester);
    expect(find.textContaining('grátis'), findsNothing);
  });

  testeRegistro('320 px com fonte a 200%: sem estouro e alvos ≥ 44', (
    tester,
  ) async {
    await abrir(tester, escala: 2, tamanho: const Size(320, 640));
    expect(tester.takeException(), isNull);
    await conferirAlvos(tester);
  });
}
