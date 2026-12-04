import 'dart:convert';
import 'dart:io';

import 'package:caneta_plus/dados/repositorios/conta_repositorio.dart';
import 'package:caneta_plus/dados/repositorios/tratamento_repositorio.dart';
import 'package:caneta_plus/dados/repositorios/onboarding_remoto.dart';
import 'package:caneta_plus/dados/repositorios/vinculos_repositorio.dart';
import 'package:caneta_plus/dominio/modelos.dart';
import 'package:caneta_plus/dominio/onboarding.dart';
import 'package:caneta_plus/telas/onboarding/onboarding_controlador.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'onboarding_falsos.dart';

void main() {
  late AmbienteOnboarding amb;

  setUp(() => amb = AmbienteOnboarding());
  tearDown(() => amb.banco.close());

  ProviderContainer criar() {
    final c = ProviderContainer(overrides: amb.overrides);
    addTearDown(c.dispose);
    return c;
  }

  Future<EstadoOnboarding> estado(ProviderContainer c) =>
      c.read(onboardingProvider.future);

  OnboardingControlador ctl(ProviderContainer c) =>
      c.read(onboardingProvider.notifier);

  test('retoma os rascunhos do cadastro anterior sem perder alimentação', () {
    for (final (anterior, esperado) in [(4, 4), (5, 4), (6, 5), (7, 6)]) {
      final rascunho = EstadoOnboarding.deJson(
        jsonEncode({
          'passo': anterior,
          'tratamento_id': 'tratamento',
          'peso_id': 'peso',
          'respostas': {
            'alimentacao': alimentacaoValida.toJson(),
            'treino': {'dias_treino': 3},
          },
          'concluido': anterior == 7,
        }),
      )!;
      expect(rascunho.passo, esperado);
      expect(rascunho.alimentacao?.padrao, alimentacaoValida.padrao);
      expect(rascunho.concluido, anterior == 7);
      expect(EstadoOnboarding.deJson(rascunho.paraJson())?.passo, esperado);
    }
  });

  test('sem nada salvo começa no passo 1', () async {
    final c = criar();
    expect((await estado(c)).passo, 1);
    expect(c.read(passoOnboardingProvider), 1);
  });

  test(
    'consentimento chama registrar_consentimento e libera o passo 2',
    () async {
      final c = criar();
      await estado(c);
      await ctl(c).aceitarConsentimento();
      expect(amb.remoto.chamadas.map((e) => e.$1), ['consentimento']);
      expect((await estado(c)).passo, 2);
    },
  );

  test('consentimento offline não avança e não envia nada de saúde', () async {
    amb.remoto.erros['consentimento'] = const ErroOnboarding.semConexao();
    final c = criar();
    await estado(c);
    await expectLater(
      ctl(c).aceitarConsentimento(),
      throwsA(
        isA<ErroOnboarding>().having(
          (e) => e.mensagem,
          'mensagem',
          'Sem conexão. Tente de novo quando estiver online.',
        ),
      ),
    );
    expect((await estado(c)).passo, 1);
    await expectLater(ctl(c).salvarDados(dadosValidos), throwsStateError);
    expect(amb.remoto.chamadas, isEmpty);
  });

  test(
    'dados: upsert de pacientes por id e primeiro peso na fila local',
    () async {
      final c = criar();
      await estado(c);
      await ctl(c).aceitarConsentimento();
      await ctl(c).salvarDados(dadosValidos);
      expect(amb.remoto.de('paciente').single, {
        'id': 'u1',
        'data_nascimento': '1980-05-10',
        'sexo': 'feminino',
        'altura_cm': 165.0,
        'peso_inicial_kg': null,
        'cintura_cm': 95.0,
      });
      final pesos = await amb.banco.select(amb.banco.pesos).get();
      expect(pesos.single.pesoKg, 82.5);
      expect(await amb.banco.contarFila(), 1);
      expect(amb.registrosAvisados, 1);
      expect((await estado(c)).passo, 3);
    },
  );

  test('menor de 18 é recusado e não avança', () async {
    final c = criar();
    await estado(c);
    await ctl(c).aceitarConsentimento();
    final menor = DadosBasicos(
      sexo: Sexo.masculino,
      nascimento: DateTime(2008, 12, 1),
      alturaCm: 170,
      pesoAtualKg: 70,
    );
    await expectLater(
      ctl(c).salvarDados(menor),
      throwsA(
        isA<ErroOnboarding>().having(
          (e) => e.mensagem,
          'mensagem',
          'O Caneta+ é para maiores de 18 anos.',
        ),
      ),
    );
    expect(amb.remoto.de('paciente'), isEmpty);
    expect((await estado(c)).passo, 2);
  });

  test('frequência semanal sem dia é recusada; diária não exige dia', () async {
    final c = criar();
    await estado(c);
    await ctl(c).aceitarConsentimento();
    await ctl(c).salvarDados(dadosValidos);
    final semDia = DadosTratamento(
      medicamento: 'Semaglutida',
      doseTexto: '0,25 mg',
      frequencia: Frequencia.semanal,
      horario: const TimeOfDayLocal(8, 0),
      inicio: DateTime(2026, 11, 1),
    );
    await expectLater(
      ctl(c).salvarTratamento(semDia),
      throwsA(isA<ErroOnboarding>()),
    );
    expect((await estado(c)).passo, 3);
    final diaria = DadosTratamento(
      medicamento: 'Liraglutida',
      doseTexto: '0,6 mg',
      frequencia: Frequencia.diaria,
      horario: const TimeOfDayLocal(8, 0),
      inicio: DateTime(2026, 11, 1),
    );
    await ctl(c).salvarTratamento(diaria);
    expect(amb.remoto.de('tratamento').single['dia_semana'], isNull);
    expect((await estado(c)).passo, 4);
  });

  test('passo 3 guarda o tratamento ativo no cache local', () async {
    final c = criar();
    await estado(c);
    await ctl(c).aceitarConsentimento();
    await ctl(c).salvarDados(dadosValidos);
    await ctl(c).salvarTratamento(tratamentoValido);
    final linha = await (amb.banco.select(
      amb.banco.cache,
    )..where((l) => l.chave.equals('tratamento_ativo:u1'))).getSingle();
    expect(linha.json, contains('"id":"${(await estado(c)).tratamentoId}"'));
    final t = await TratamentoLocal(amb.banco).ler('u1');
    expect(t?.doseTexto, '2,5 mg');
    expect(t?.diaSemana, 4);
    expect(t?.horario, const TimeOfDayLocal(20, 0));
    expect(t?.inicio, DateTime(2026, 10, 20));
  });

  test('passo 3 offline não grava o tratamento no cache', () async {
    final c = criar();
    await estado(c);
    await ctl(c).aceitarConsentimento();
    await ctl(c).salvarDados(dadosValidos);
    amb.remoto.erros['tratamento'] = const ErroOnboarding.semConexao();
    await expectLater(
      ctl(c).salvarTratamento(tratamentoValido),
      throwsA(isA<ErroOnboarding>()),
    );
    expect(await TratamentoLocal(amb.banco).ler('u1'), isNull);
  });

  test(
    'offline num passo: respostas ficam salvas e o passo não muda',
    () async {
      final c = criar();
      await estado(c);
      await ctl(c).aceitarConsentimento();
      await ctl(c).salvarDados(dadosValidos);
      amb.remoto.erros['tratamento'] = const ErroOnboarding.semConexao();
      await expectLater(
        ctl(c).salvarTratamento(tratamentoValido),
        throwsA(isA<ErroOnboarding>()),
      );
      final e = await estado(c);
      expect(e.passo, 3);
      expect(e.tratamento?.doseTexto, '2,5 mg');
    },
  );

  test('erro desconhecido vira mensagem genérica', () {
    expect(
      mensagemErroOnboarding(const SocketException('x')),
      'Não foi possível concluir. Tente de novo.',
    );
  });

  test('interromper no passo 4 e recriar: volta ao passo 4 com as respostas, e '
      'refazer o tratamento usa o mesmo id', () async {
    final c1 = criar();
    await estado(c1);
    await ctl(c1).aceitarConsentimento();
    await ctl(c1).salvarDados(dadosValidos);
    await ctl(c1).salvarTratamento(tratamentoValido);
    final idOriginal = amb.remoto.de('tratamento').single['id'];
    expect((await estado(c1)).passo, 4);
    c1.dispose();

    final c2 = criar();
    final retomado = await estado(c2);
    expect(retomado.passo, 4);
    expect(c2.read(passoOnboardingProvider), 4);
    expect(retomado.dados?.pesoAtualKg, 82.5);
    expect(retomado.tratamento?.medicamento, 'Tirzepatida');
    expect(retomado.tratamento?.diaSemana, 4);

    await ctl(c2).voltar();
    expect((await estado(c2)).passo, 3);
    await ctl(c2).salvarTratamento(tratamentoValido);
    final envios = amb.remoto.de('tratamento');
    expect(envios, hasLength(2));
    expect(envios.last['id'], idOriginal);
    expect(envios.last['paciente_id'], 'u1');
    expect(envios.last['dose_texto'], '2,5 mg');
    expect(envios.last['horario'], '20:00:00');
    expect(envios.last['inicio'], '2026-10-20');

    // Refazer o passo 2 também não cria um segundo peso.
    await ctl(c2).voltar();
    await ctl(c2).voltar();
    expect((await estado(c2)).passo, 2, reason: 'não volta ao consentimento');
    await ctl(c2).salvarDados(dadosValidos);
    expect(await amb.banco.select(amb.banco.pesos).get(), hasLength(1));
  });

  test('salva apenas preferências alimentares antes do vínculo', () async {
    final c = criar();
    await estado(c);
    await ctl(c).aceitarConsentimento();
    await ctl(c).salvarDados(dadosValidos);
    await ctl(c).salvarTratamento(tratamentoValido);
    await ctl(c).salvarAlimentacao(alimentacaoValida);
    expect(amb.remoto.de('preferencias').single, {
      'paciente_id': 'u1',
      'padrao_alimentar': 'vegetariano',
      'restricoes': ['sem_lactose', 'alergia:amendoim'],
      'orcamento': 'economico',
      'refeicoes_por_dia': 4,
    });
    expect((await estado(c)).passo, 5);
  });

  group('passo 5 e conclusão', () {
    Future<ProviderContainer> ateMedico() async {
      final c = criar();
      await estado(c);
      await ctl(c).aceitarConsentimento();
      await ctl(c).salvarDados(dadosValidos);
      await ctl(c).salvarTratamento(tratamentoValido);
      await ctl(c).salvarAlimentacao(alimentacaoValida);
      return c;
    }

    test('código usa VinculosRepositorio.vincular (mesma versão de '
        'consentimento da tela Meus médicos) e vai ao passo 6', () async {
      final c = await ateMedico();
      await ctl(c).vincularMedico(' abc123 ');
      expect(amb.vinculos.vinculos, [('abc123', 'compartilhar-2026-11-30')]);
      expect((await estado(c)).passo, 6);
    });

    test('erro no código mantém o passo 5', () async {
      final c = await ateMedico();
      await expectLater(
        ctl(c).vincularMedico('X'),
        throwsA(
          isA<ErroVinculo>().having(
            (e) => e.mensagem,
            'mensagem',
            'Código inválido ou médico não verificado',
          ),
        ),
      );
      expect((await estado(c)).passo, 5);
    });

    test('concluir pede permissão de notificação uma vez e agenda os '
        'lembretes do tratamento', () async {
      final c = await ateMedico();
      await ctl(c).pularMedico();
      await ctl(c).concluir();
      final n = amb.notificacoes;
      expect(n.chamadas.where((x) => x == 'pedirPermissao'), hasLength(1));
      // Tratamento de quinta, 20h; hoje é segunda, 30/11.
      final aplicacao = n.aplicacoes.first;
      expect(aplicacao.quando.weekday, DateTime.thursday);
      expect((aplicacao.quando.hour, aplicacao.quando.day), (20, 3));
    });

    test('permissão negada: conclui e agenda do mesmo jeito', () async {
      amb.notificacoes.permitir = false;
      final c = await ateMedico();
      await ctl(c).pularMedico();
      await ctl(c).concluir();
      expect((await estado(c)).concluido, isTrue);
      expect(amb.notificacoes.ativos, isNotEmpty);
    });

    test('falha no plugin de notificações não impede concluir', () async {
      amb.notificacoes.erro = StateError('plugin');
      final c = await ateMedico();
      await ctl(c).pularMedico();
      await ctl(c).concluir();
      expect((await estado(c)).concluido, isTrue);
      expect(amb.conta.chamadas, contains('reavaliar'));
    });

    test('conta já pronta ao concluir: o rascunho é apagado na hora', () async {
      final c = await ateMedico();
      c.listen(estadoContaProvider, (_, _) {});
      await Future<void>.delayed(const Duration(milliseconds: 10));
      amb.conta.emitir(EstadoConta.pronto);
      await Future<void>.delayed(const Duration(milliseconds: 10));
      await ctl(c).pularMedico();
      await ctl(c).concluir();
      final cache = await amb.banco.select(amb.banco.cache).get();
      expect(cache.where((l) => l.chave.startsWith('onboarding:')), isEmpty);
      expect((await estado(c)).concluido, isTrue);
      expect(c.read(onboardingEmAndamentoProvider), isFalse);
    });

    test('pular vai ao 6; concluir apaga o cache e reavalia a conta', () async {
      final c = await ateMedico();
      await ctl(c).pularMedico();
      expect((await estado(c)).passo, 6);
      await ctl(c).concluir();
      expect((await estado(c)).concluido, isTrue);
      expect(c.read(passoOnboardingProvider), 6);
      expect(amb.conta.chamadas, contains('reavaliar'));
    });
  });

  test('cache é por usuário', () async {
    final c1 = criar();
    await estado(c1);
    await ctl(c1).aceitarConsentimento();
    c1.dispose();
    amb.usuario = 'u2';
    final c2 = criar();
    expect((await estado(c2)).passo, 1);
  });

  group('retomada sem rascunho local', () {
    test('nada no servidor: passo 1', () async {
      final c = criar();
      expect((await estado(c)).passo, 1);
    });

    test('só o consentimento: começa no passo 2', () async {
      amb.remoto.situacao = const ResumoServidor(consentimento: true);
      final c = criar();
      expect((await estado(c)).passo, 2);
      expect(amb.remoto.de('consentimento'), isEmpty);
    });

    test('tratamento ativo no servidor: pula até o 4 e refazer o 3 usa o id '
        'existente', () async {
      amb.remoto.situacao = const ResumoServidor(
        consentimento: true,
        paciente: true,
        tratamentoAtivoId: 'trat-servidor',
      );
      amb.remoto.tratamentoAtivoNoServidor = 'trat-servidor';
      final c = criar();
      final e = await estado(c);
      expect(e.passo, 4);
      expect(e.tratamentoId, 'trat-servidor');
      await ctl(c).voltar();
      await ctl(c).salvarTratamento(tratamentoValido);
      expect(amb.remoto.de('tratamento').single['id'], 'trat-servidor');
      expect((await estado(c)).passo, 4);
    });

    test('sem conexão para ler o servidor: passo 1', () async {
      amb.remoto.erros['situacao'] = const ErroOnboarding.semConexao();
      final c = criar();
      expect((await estado(c)).passo, 1);
    });
  });

  test(
    'conflito de tratamento ativo (23505): lê o id ativo, repete e avança',
    () async {
      final c = criar();
      await estado(c);
      await ctl(c).aceitarConsentimento();
      await ctl(c).salvarDados(dadosValidos);
      amb.remoto.tratamentoAtivoNoServidor = 'trat-outro-aparelho';
      await ctl(c).salvarTratamento(tratamentoValido);
      expect(amb.remoto.de('tratamento').single['id'], 'trat-outro-aparelho');
      expect(amb.remoto.leituras, contains('tratamentoAtivoId'));
      expect((await estado(c)).passo, 4);
      c.dispose();
      final c2 = criar();
      expect((await estado(c2)).tratamentoId, 'trat-outro-aparelho');
    },
  );

  test(
    'conflito sem tratamento ativo legível: erro e fica no passo 3',
    () async {
      final c = criar();
      await estado(c);
      await ctl(c).aceitarConsentimento();
      await ctl(c).salvarDados(dadosValidos);
      amb.remoto.erros['tratamento'] = const ConflitoTratamentoAtivo();
      await expectLater(
        ctl(c).salvarTratamento(tratamentoValido),
        throwsA(isA<ErroOnboarding>()),
      );
      expect((await estado(c)).passo, 3);
    },
  );

  test(
    'concluir offline e reabrir: continua no fim, sem voltar ao passo 1 nem '
    'registrar o consentimento de novo; com a conta pronta, apaga o rascunho',
    () async {
      final c1 = criar();
      await estado(c1);
      await ctl(c1).aceitarConsentimento();
      await ctl(c1).salvarDados(dadosValidos);
      await ctl(c1).salvarTratamento(tratamentoValido);
      await ctl(c1).salvarAlimentacao(alimentacaoValida);
      await ctl(c1).pularMedico();
      await ctl(c1).concluir();
      c1.dispose();

      final c2 = criar();
      final e = await estado(c2);
      expect(e.passo, 6);
      expect(e.concluido, isTrue);
      expect(c2.read(onboardingEmAndamentoProvider), isFalse);
      expect(amb.remoto.de('consentimento'), hasLength(1));

      c2.listen(estadoContaProvider, (_, _) {});
      await Future<void>.delayed(const Duration(milliseconds: 10));
      amb.conta.emitir(EstadoConta.pronto);
      await Future<void>.delayed(const Duration(milliseconds: 10));
      await estado(c2);
      final cache = await amb.banco.select(amb.banco.cache).get();
      expect(cache.where((l) => l.chave.startsWith('onboarding:')), isEmpty);
    },
  );
}
