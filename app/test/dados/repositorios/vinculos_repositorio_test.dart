import 'dart:io';

import 'package:caneta_plus/dados/local/banco.dart';
import 'package:caneta_plus/dados/repositorios/retorno_local.dart';
import 'package:caneta_plus/dados/repositorios/vinculos_repositorio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'vinculos_falso.dart';

/// Terça, 01/12/2026, 10h.
final _agora = DateTime(2026, 12, 1, 10);

void main() {
  late BancoLocal banco;
  late VinculosRemotoFalso remoto;
  late VinculosRepositorio repo;
  var reagendamentos = 0;

  VinculosRepositorio criar(String? paciente) => VinculosRepositorio(
    banco: banco,
    remoto: remoto,
    pacienteId: paciente,
    reagendar: () async => reagendamentos++,
    agora: () => _agora,
  );

  setUp(() {
    banco = BancoLocal.emMemoria(pacienteAtual: () => 'u1');
    remoto = VinculosRemotoFalso()
      ..porCodigo['DR-ANA-4821'] = medicoTeste('m1', 'Ana Ribeiro');
    reagendamentos = 0;
    repo = criar('u1');
  });
  tearDown(() => banco.close());

  Future<DateTime?> retornoGuardado([String p = 'u1']) =>
      RetornoLocal(banco).ler(p);

  test('vincular envia o código sem espaços e a versão '
      'compartilhar-2026-11-30, e o médico entra na lista', () async {
    expect(await repo.vincular('  DR-ANA-4821 '), isTrue);
    expect(remoto.vinculos, [('DR-ANA-4821', 'compartilhar-2026-11-30')]);
    expect(versaoConsentimentoCompartilhar, 'compartilhar-2026-11-30');
    final lista = await repo.medicos().first;
    expect(lista.single.nome, 'Ana Ribeiro');
    expect(lista.single.especialidade, 'Endocrinologia');
  });

  test('vincular deu certo mas a lista não atualizou: devolve false e '
      'mantém a lista guardada', () async {
    remoto.ativos.add(medicoTeste('m2', 'Bruno Lima'));
    await repo.atualizar();
    remoto.erroListar = const SocketException('sem rede');
    expect(await repo.vincular('DR-ANA-4821'), isFalse);
    expect(remoto.vinculos, hasLength(1));
    expect((await repo.medicos().first).map((m) => m.nome), ['Bruno Lima']);
  });

  test('médico pendente ou recusado aparece na lista com o status', () async {
    remoto.ativos.addAll([
      medicoTeste('m1', 'Ana'),
      medicoTeste('m2', 'Bruno', status: 'pendente'),
      medicoTeste('m3', 'Carla', status: 'recusado'),
    ]);
    await repo.atualizar();
    final lista = await repo.medicos().first;
    expect(lista.map((m) => (m.nome, m.status, m.verificado)), [
      ('Ana', 'verificado', true),
      ('Bruno', 'pendente', false),
      ('Carla', 'recusado', false),
    ]);
  });

  test('lista guardada antes do status (só verificados): lida como '
      'verificados', () async {
    await banco.gravarCache(
      'medicos:u1',
      '[{"medico_id":"m1","nome":"Ana","especialidade":"Endocrinologia",'
          '"proximo_retorno":"2026-12-10",'
          '"vinculado_em":"2026-11-30T12:00:00.000Z"}]',
    );
    final m = (await repo.medicos().first).single;
    expect(m.status, 'verificado');
    expect(m.verificado, isTrue);
    expect(m.proximoRetorno, DateTime(2026, 12, 10));
  });

  group('erros do vínculo viram mensagem para a tela', () {
    Future<String> mensagem(Future<void> Function() acao) async {
      try {
        await acao();
      } on ErroVinculo catch (e) {
        return e.mensagem;
      }
      fail('esperava ErroVinculo');
    }

    test('código inválido', () async {
      expect(
        await mensagem(() => repo.vincular('XYZ')),
        'Código inválido ou médico não verificado',
      );
    });

    test('já vinculado', () async {
      await repo.vincular('DR-ANA-4821');
      expect(
        await mensagem(() => repo.vincular('DR-ANA-4821')),
        'Médico já vinculado',
      );
    });

    test('limite de 3', () async {
      remoto.ativos.addAll([
        medicoTeste('a', 'A'),
        medicoTeste('b', 'B'),
        medicoTeste('c', 'C'),
      ]);
      expect(
        await mensagem(() => repo.vincular('DR-ANA-4821')),
        'Limite de 3 médicos',
      );
    });

    test('sem conexão', () async {
      remoto.erroVincular = const SocketException('sem rede');
      expect(
        await mensagem(() => repo.vincular('DR-ANA-4821')),
        'Sem conexão. Tente de novo quando estiver online.',
      );
    });

    test('qualquer outro erro: mensagem genérica, sem texto técnico', () async {
      remoto.erroVincular = erroDoBanco('apenas pacientes vinculam médicos');
      expect(
        await mensagem(() => repo.vincular('DR-ANA-4821')),
        'Não foi possível concluir. Tente de novo.',
      );
      remoto.erroDesvincular = StateError('x');
      expect(
        await mensagem(() => repo.desvincular('m1')),
        'Não foi possível concluir. Tente de novo.',
      );
    });
  });

  test('lista guardada por paciente (medicos:<pacienteId>) e mantida '
      'quando a atualização falha (offline)', () async {
    remoto.ativos.add(medicoTeste('m1', 'Ana Ribeiro'));
    expect(await repo.atualizar(), isTrue);
    expect(await banco.lerCache('medicos:u1'), isNotNull);
    remoto.erroListar = const SocketException('sem rede');
    expect(await repo.atualizar(), isFalse);
    expect((await repo.medicos().first).single.nome, 'Ana Ribeiro');
    expect(await criar('u2').medicos().first, isEmpty);
  });

  test('sem paciente: lista vazia e nada é chamado', () async {
    final semPaciente = criar(null);
    expect(await semPaciente.medicos().first, isEmpty);
    expect(await semPaciente.atualizar(), isFalse);
    expect(remoto.listagens, 0);
  });

  group('próximo retorno', () {
    test('guarda o retorno mais próximo (de hoje em diante) entre os '
        'médicos e reagenda uma vez', () async {
      remoto.ativos.addAll([
        medicoTeste('m1', 'Ana', retorno: DateTime(2026, 12, 20)),
        medicoTeste('m2', 'Bruno', retorno: DateTime(2026, 12, 10)),
        medicoTeste('m3', 'Carla', retorno: DateTime(2026, 11, 20)),
        medicoTeste('m4', 'Davi'),
      ]);
      await repo.atualizar();
      expect(await retornoGuardado(), DateTime(2026, 12, 10));
      expect(reagendamentos, 1);
    });

    test('retorno de médico não verificado é ignorado', () async {
      remoto.ativos.addAll([
        medicoTeste(
          'm1',
          'Ana',
          status: 'pendente',
          retorno: DateTime(2026, 12, 5),
        ),
        medicoTeste('m2', 'Bruno', retorno: DateTime(2026, 12, 12)),
      ]);
      await repo.atualizar();
      expect(await retornoGuardado(), DateTime(2026, 12, 12));
    });

    test('a mesma data de novo não reagenda', () async {
      remoto.ativos.add(
        medicoTeste('m1', 'Ana', retorno: DateTime(2026, 12, 1)),
      );
      await repo.atualizar();
      await repo.atualizar();
      expect(await retornoGuardado(), DateTime(2026, 12, 1));
      expect(reagendamentos, 1);
    });

    test('nova data reagenda; sem data, apaga e reagenda', () async {
      remoto.ativos.add(
        medicoTeste('m1', 'Ana', retorno: DateTime(2026, 12, 15)),
      );
      await repo.atualizar();
      remoto.ativos[0] = medicoTeste(
        'm1',
        'Ana',
        retorno: DateTime(2026, 12, 22),
      );
      await repo.atualizar();
      expect(await retornoGuardado(), DateTime(2026, 12, 22));
      expect(reagendamentos, 2);
      remoto.ativos[0] = medicoTeste('m1', 'Ana');
      await repo.atualizar();
      expect(await retornoGuardado(), isNull);
      expect(reagendamentos, 3);
    });

    test('sem retorno algum e nada guardado: não reagenda', () async {
      remoto.ativos.add(medicoTeste('m1', 'Ana'));
      await repo.atualizar();
      expect(reagendamentos, 0);
    });

    test('falha ao reagendar não impede atualizar a lista', () async {
      repo = VinculosRepositorio(
        banco: banco,
        remoto: remoto,
        pacienteId: 'u1',
        reagendar: () async => throw StateError('sem plugin'),
        agora: () => _agora,
      );
      remoto.ativos.add(
        medicoTeste('m1', 'Ana', retorno: DateTime(2026, 12, 15)),
      );
      expect(await repo.atualizar(), isTrue);
      expect((await repo.medicos().first).single.nome, 'Ana');
    });
  });

  group('desvincular', () {
    setUp(() {
      remoto.ativos.addAll([
        medicoTeste('m1', 'Ana', retorno: DateTime(2026, 12, 10)),
        medicoTeste('m2', 'Bruno', retorno: DateTime(2026, 12, 20)),
      ]);
    });

    test('chama o servidor, tira da lista e recalcula o retorno', () async {
      await repo.atualizar();
      await repo.desvincular('m1');
      expect(remoto.desvinculados, ['m1']);
      expect((await repo.medicos().first).map((m) => m.nome), ['Bruno']);
      expect(await retornoGuardado(), DateTime(2026, 12, 20));
      expect(reagendamentos, 2);
    });

    test('sem conseguir atualizar depois, tira da lista guardada', () async {
      await repo.atualizar();
      remoto.erroListar = const SocketException('sem rede');
      await repo.desvincular('m1');
      expect((await repo.medicos().first).map((m) => m.nome), ['Bruno']);
      expect(await retornoGuardado(), DateTime(2026, 12, 20));
    });

    test('vínculo que já não existe conta como desfeito', () async {
      await repo.atualizar();
      remoto.ativos.removeWhere((m) => m.medicoId == 'm1');
      await repo.desvincular('m1');
      expect((await repo.medicos().first).map((m) => m.nome), ['Bruno']);
    });

    test('erro do servidor mantém a lista', () async {
      await repo.atualizar();
      remoto.erroDesvincular = const SocketException('sem rede');
      await expectLater(
        repo.desvincular('m1'),
        throwsA(
          isA<ErroVinculo>().having(
            (e) => e.mensagem,
            'mensagem',
            'Sem conexão. Tente de novo quando estiver online.',
          ),
        ),
      );
      expect(await repo.medicos().first, hasLength(2));
    });
  });

  test('MedicoVinculado vai e volta do JSON do cache', () {
    final m = medicoTeste(
      'm1',
      'Ana',
      retorno: DateTime(2026, 12, 10),
      vinculadoEm: DateTime.utc(2026, 11, 30, 12),
    );
    final volta = MedicoVinculado.fromJson(m.toJson());
    expect(volta, isNotNull);
    expect(volta!.proximoRetorno, DateTime(2026, 12, 10));
    expect(volta.vinculadoEm, DateTime.utc(2026, 11, 30, 12));
    expect(MedicoVinculado.fromJson({'nome': 1}), isNull);
  });
}
