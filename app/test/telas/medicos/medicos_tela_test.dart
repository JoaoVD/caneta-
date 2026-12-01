import 'dart:io';

import 'package:caneta_plus/dados/repositorios/vinculos_repositorio.dart';
import 'package:caneta_plus/notificacoes/lembretes_providers.dart';
import 'package:caneta_plus/telas/medicos/medicos_tela.dart';
import 'package:caneta_plus/tema/tokens.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../dados/repositorios/vinculos_falso.dart';
import '../registro_ajuda.dart';

const _consentimento =
    'Ao vincular, este médico poderá ver seus registros de aplicações, '
    'sintomas, peso e água desde o início do tratamento. Você pode '
    'desvincular quando quiser.';

final _campoCodigo = find.byKey(const ValueKey('campo:Código do médico'));

void main() {
  late AmbienteRegistro amb;
  late VinculosRemotoFalso remoto;
  late int reagendamentos;

  setUp(() {
    amb = AmbienteRegistro();
    remoto = VinculosRemotoFalso()
      ..porCodigo['DR-ANA-4821'] = medicoTeste('m1', 'Ana Ribeiro');
    reagendamentos = 0;
  });
  tearDown(() => amb.banco.close());

  Future<void> abrir(
    WidgetTester tester, {
    double escala = 1,
    Size tamanho = const Size(390, 844),
  }) => abrirRegistro(
    tester,
    amb,
    rota: '/medicos',
    tela: const MedicosTela(),
    escala: escala,
    tamanho: tamanho,
    extras: [
      vinculosRemotoProvider.overrideWithValue(remoto),
      reagendarLembretesProvider.overrideWithValue(
        () async => reagendamentos++,
      ),
    ],
  );

  Future<void> abrirFolha(WidgetTester tester) async {
    await tocar(tester, find.text('Adicionar médico'));
    await tester.pumpAndSettle();
  }

  Future<void> vincular(
    WidgetTester tester,
    String codigo, {
    bool autorizar = true,
  }) async {
    await abrirFolha(tester);
    await tester.enterText(_campoCodigo, codigo);
    if (autorizar) {
      await tester.ensureVisible(find.byType(Checkbox));
      await tester.tap(find.byType(Checkbox));
      await tester.pump();
    }
    await tester.ensureVisible(find.text('Vincular'));
    await tester.tap(find.text('Vincular'));
    await tester.pump();
    await esperarBanco(tester);
    await tester.pumpAndSettle();
  }

  testeRegistro('título, lista vazia e voltar', (tester) async {
    await abrir(tester);
    expect(find.text('Meus médicos'), findsOneWidget);
    expect(find.text('Nenhum médico vinculado ainda.'), findsOneWidget);
    expect(remoto.listagens, 1, reason: 'atualiza ao abrir');
    await tester.tap(find.byTooltip('Voltar'));
    await tester.pumpAndSettle();
    expect(find.text('rota:/hoje'), findsOneWidget);
  });

  testeRegistro('folha mostra o texto de consentimento e exige o código e a '
      'autorização', (tester) async {
    await abrir(tester);
    await abrirFolha(tester);
    expect(find.text(_consentimento), findsOneWidget);
    expect(
      find.text('Autorizo o compartilhamento com este médico.'),
      findsOneWidget,
    );
    await tester.ensureVisible(find.text('Vincular'));
    await tester.tap(find.text('Vincular'));
    await tester.pumpAndSettle();
    expect(find.text('Informe o código do médico.'), findsOneWidget);
    expect(find.text('Marque a caixa para vincular.'), findsOneWidget);
    expect(remoto.vinculos, isEmpty);
  });

  testeRegistro('sem marcar a autorização, nada é enviado', (tester) async {
    await abrir(tester);
    await vincular(tester, 'DR-ANA-4821', autorizar: false);
    expect(find.text('Marque a caixa para vincular.'), findsOneWidget);
    expect(remoto.vinculos, isEmpty);
  });

  testeRegistro('vincular com sucesso fecha a folha e mostra o médico', (
    tester,
  ) async {
    await abrir(tester);
    await vincular(tester, 'DR-ANA-4821');
    expect(remoto.vinculos, [('DR-ANA-4821', 'compartilhar-2026-11-30')]);
    expect(_campoCodigo, findsNothing);
    expect(find.text('Ana Ribeiro'), findsOneWidget);
    expect(find.text('Endocrinologia'), findsOneWidget);
    expect(find.text('Nenhum retorno marcado'), findsOneWidget);
    expect(find.text('Médico vinculado.'), findsOneWidget);
  });

  testeRegistro('vinculou mas a lista não atualizou: avisa que é a última '
      'lista salva', (tester) async {
    await abrir(tester);
    remoto.erroListar = const SocketException('sem rede');
    await vincular(tester, 'DR-ANA-4821');
    expect(remoto.vinculos, hasLength(1));
    expect(_campoCodigo, findsNothing);
    expect(find.text('Médico vinculado.'), findsOneWidget);
    expect(
      find.text('Não foi possível atualizar. Esta é a última lista salva.'),
      findsOneWidget,
    );
  });

  testeRegistro('médico pendente: "Aguardando verificação" no lugar do '
      'retorno, e pode desvincular', (tester) async {
    remoto.ativos.addAll([
      medicoTeste('m1', 'Ana Ribeiro', status: 'pendente'),
      medicoTeste('m2', 'Bruno Lima', status: 'recusado'),
    ]);
    await abrir(tester);
    expect(find.text('Aguardando verificação'), findsOneWidget);
    expect(find.text('CRM não verificado'), findsOneWidget);
    expect(find.textContaining('retorno'), findsNothing);
    expect(find.byIcon(Icons.hourglass_empty), findsNWidgets(2));
    await tocar(tester, find.bySemanticsLabel('Desvincular Ana Ribeiro'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Desvincular'),
      ),
    );
    await tester.pump();
    await esperarBanco(tester);
    await tester.pumpAndSettle();
    expect(remoto.desvinculados, ['m1']);
    expect(find.text('Ana Ribeiro'), findsNothing);
  });

  testeRegistro('confirmação de desvincular não usa a cor de alarme', (
    tester,
  ) async {
    remoto.ativos.add(medicoTeste('m1', 'Ana Ribeiro'));
    await abrir(tester);
    await tocar(tester, find.bySemanticsLabel('Desvincular Ana Ribeiro'));
    await tester.pumpAndSettle();
    final botoes = tester.widgetList<TextButton>(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextButton),
      ),
    );
    for (final b in botoes) {
      final cor = b.style?.foregroundColor?.resolve({});
      expect(cor, isNot(Cores.danger));
    }
    final confirmar = tester.widget<TextButton>(
      find.ancestor(
        of: find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Desvincular'),
        ),
        matching: find.byType(TextButton),
      ),
    );
    expect(confirmar.style?.foregroundColor?.resolve({}), Cores.primaryStrong);
  });

  for (final (nome, preparar, mensagem) in [
    (
      'código inválido',
      (VinculosRemotoFalso r) {},
      'Código inválido ou médico não verificado',
    ),
    (
      'já vinculado',
      (VinculosRemotoFalso r) => r.ativos.add(medicoTeste('m1', 'Ana Ribeiro')),
      'Médico já vinculado',
    ),
    (
      'limite de 3',
      (VinculosRemotoFalso r) => r.ativos.addAll([
        medicoTeste('a', 'Alice Souza'),
        medicoTeste('b', 'Bruno Lima'),
        medicoTeste('c', 'Carla Dias'),
      ]),
      'Limite de 3 médicos',
    ),
    (
      'sem conexão',
      (VinculosRemotoFalso r) =>
          r.erroVincular = const SocketException('sem rede'),
      'Sem conexão. Tente de novo quando estiver online.',
    ),
  ]) {
    testeRegistro('erro "$nome" aparece na folha com ícone', (tester) async {
      preparar(remoto);
      await abrir(tester);
      await vincular(
        tester,
        nome == 'código inválido' ? 'DR-XXX-0000' : 'DR-ANA-4821',
      );
      expect(find.text(mensagem), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.byIcon(Icons.error_outline),
        ),
        findsOneWidget,
      );
      expect(_campoCodigo, findsOneWidget, reason: 'a folha continua aberta');
    });
  }

  testeRegistro('mostra o próximo retorno e reagenda com a data nova', (
    tester,
  ) async {
    remoto.ativos.add(
      medicoTeste('m1', 'Ana Ribeiro', retorno: DateTime(2026, 12, 10)),
    );
    await abrir(tester);
    expect(
      find.text('Próximo retorno: quinta, 10 de dezembro'),
      findsOneWidget,
    );
    expect(reagendamentos, 1);
  });

  testeRegistro('desvincular pede confirmação com o nome do médico', (
    tester,
  ) async {
    remoto.ativos.addAll([
      medicoTeste('m1', 'Ana Ribeiro'),
      medicoTeste('m2', 'Bruno Lima', especialidade: 'Clínica médica'),
    ]);
    await abrir(tester);
    await tocar(tester, find.bySemanticsLabel('Desvincular Ana Ribeiro'));
    await tester.pumpAndSettle();
    expect(find.text('Desvincular Ana Ribeiro?'), findsOneWidget);

    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(remoto.desvinculados, isEmpty);
    expect(find.text('Ana Ribeiro'), findsOneWidget);

    await tocar(tester, find.bySemanticsLabel('Desvincular Ana Ribeiro'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Desvincular'),
      ),
    );
    await tester.pump();
    await esperarBanco(tester);
    await tester.pumpAndSettle();
    expect(remoto.desvinculados, ['m1']);
    expect(find.text('Ana Ribeiro'), findsNothing);
    expect(find.text('Bruno Lima'), findsOneWidget);
  });

  testeRegistro('erro ao desvincular aparece com ícone e mantém o médico', (
    tester,
  ) async {
    remoto.ativos.add(medicoTeste('m1', 'Ana Ribeiro'));
    await abrir(tester);
    remoto.erroDesvincular = const SocketException('sem rede');
    await tocar(tester, find.bySemanticsLabel('Desvincular Ana Ribeiro'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Desvincular'),
      ),
    );
    await tester.pump();
    await esperarBanco(tester);
    await tester.pumpAndSettle();
    expect(
      find.text('Sem conexão. Tente de novo quando estiver online.'),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.error_outline), findsOneWidget);
    expect(find.text('Ana Ribeiro'), findsOneWidget);
  });

  testeRegistro('offline: mostra a última lista salva e avisa', (tester) async {
    remoto.ativos.add(medicoTeste('m1', 'Ana Ribeiro'));
    await tester.runAsync(
      () => VinculosRepositorio(
        banco: amb.banco,
        remoto: remoto,
        pacienteId: 'u1',
        reagendar: () async {},
      ).atualizar(),
    );
    remoto.erroListar = const SocketException('sem rede');
    await abrir(tester);
    expect(find.text('Ana Ribeiro'), findsOneWidget);
    expect(
      find.text('Não foi possível atualizar. Esta é a última lista salva.'),
      findsOneWidget,
    );
  });

  testeRegistro('fonte a 200% em 320 px: sem estouro e alvos ≥ 44', (
    tester,
  ) async {
    remoto.ativos.addAll([
      medicoTeste(
        'm1',
        'Ana Beatriz Ribeiro de Albuquerque',
        retorno: DateTime(2026, 12, 10),
      ),
      medicoTeste('m2', 'Bruno Lima'),
    ]);
    await abrir(tester, escala: 2, tamanho: const Size(320, 640));
    expect(tester.takeException(), isNull);
    await conferirAlvos(tester);
    await abrirFolha(tester);
    expect(tester.takeException(), isNull);
    await conferirAlvos(tester);
    await tester.ensureVisible(find.text('Vincular'));
    await tester.pumpAndSettle();
    await conferirAlvos(tester);
    expect(tester.takeException(), isNull);
  });
}
