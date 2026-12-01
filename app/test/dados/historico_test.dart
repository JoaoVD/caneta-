import 'package:caneta_plus/dados/local/banco.dart';
import 'package:caneta_plus/dados/sync/historico.dart';
import 'package:caneta_plus/dominio/adesao.dart';
import 'package:caneta_plus/dominio/modelos.dart';
import 'package:caneta_plus/dominio/proxima_aplicacao.dart';
import 'package:caneta_plus/dominio/rodizio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'historico_falso.dart';

/// Terça, 01/12/2026, 10h (horário local).
final _agora = DateTime(2026, 12, 1, 10);

/// Semanal, quinta 20h, desde 22/10/2026.
final _tratamento = Tratamento(
  medicamento: 'Semaglutida',
  doseTexto: '0,5 mg',
  frequencia: Frequencia.semanal,
  diaSemana: 4,
  horario: const TimeOfDayLocal(20, 0),
  inicio: DateTime(2026, 10, 22),
);

Map<String, dynamic> _aplicacao(String id, DateTime em, String local) => {
  'id': id,
  'paciente_id': 'u1',
  'aplicada_em': em.toUtc().toIso8601String(),
  'dose_texto': '0,5 mg',
  'local': local,
};

void main() {
  late BancoLocal banco;
  late HistoricoRemotoFalso remoto;
  late BaixarHistorico baixar;

  setUp(() {
    banco = BancoLocal.emMemoria(pacienteAtual: () => 'u1');
    remoto = HistoricoRemotoFalso();
    baixar = BaixarHistorico(banco, remoto, agora: () => _agora);
  });
  tearDown(() => banco.close());

  test('pede só o paciente dado e os períodos certos', () async {
    await baixar('u9');
    final porTabela = {for (final p in remoto.pedidos) p.tabela: p};
    expect(porTabela.keys, {
      NomeTabela.aplicacoes,
      NomeTabela.pesos,
      NomeTabela.agua,
      NomeTabela.sintomas,
    });
    for (final p in remoto.pedidos) {
      expect(p.paciente, 'u9');
    }
    final aplicacoes = porTabela[NomeTabela.aplicacoes]!;
    expect(aplicacoes.coluna, 'aplicada_em');
    expect(
      aplicacoes.desde,
      DateTime(2026, 10, 20, 10).toUtc().toIso8601String(),
      reason: '6 semanas',
    );
    expect(aplicacoes.antes, isNull);
    final pesos = porTabela[NomeTabela.pesos]!;
    expect(
      (pesos.coluna, pesos.desde, pesos.antes),
      ('medido_em', '2026-09-08', null),
      reason: '12 semanas',
    );
    final agua = porTabela[NomeTabela.agua]!;
    expect(
      (agua.coluna, agua.desde, agua.antes),
      (
        'registrado_em',
        DateTime(2026, 12, 1).toUtc().toIso8601String(),
        DateTime(2026, 12, 2).toUtc().toIso8601String(),
      ),
      reason: 'hoje, no dia local',
    );
    final sintomas = porTabela[NomeTabela.sintomas]!;
    expect(
      (sintomas.coluna, sintomas.desde, sintomas.antes),
      ('dia', '2026-12-01', '2026-12-02'),
    );
  });

  test('reinstalação: a aplicação de ontem volta, conta na adesão e no '
      'rodízio e a próxima não fica atrasada', () async {
    remoto.linhas[NomeTabela.aplicacoes] = [
      _aplicacao('a1', DateTime(2026, 11, 30, 20, 5), 'coxa_dir'),
      _aplicacao('a0', DateTime(2026, 11, 19, 20), 'abdome_dir'),
    ];
    expect(await baixar('u1'), isTrue);

    final aplicacoes = await banco.observarAplicacoes(paciente: 'u1').first;
    expect(aplicacoes.map((a) => a.id), ['a1', 'a0']);
    expect(aplicacoes.every((a) => a.sincronizado), isTrue);
    expect(aplicacoes.first.local, LocalAplicacao.coxaDir);
    expect(
      aplicacoes.first.aplicadaEm.toLocal(),
      DateTime(2026, 11, 30, 20, 5),
    );
    expect(await banco.contarFila(), 0, reason: 'nada volta para a fila');

    final proxima = proximaAplicacao(
      _tratamento,
      agora: _agora,
      ultimaAplicacao: aplicacoes.first.aplicadaEm.toLocal(),
    );
    expect(proxima.isBefore(_agora), isFalse, reason: 'não está atrasada');
    final adesao = calcularAdesao(_tratamento, [
      for (final a in aplicacoes) a.aplicadaEm.toLocal(),
    ], agora: _agora);
    expect(adesao.registradas, 2);
    expect(
      proximoLocal([for (final a in aplicacoes) a.local]),
      isNot(LocalAplicacao.coxaDir),
    );
  });

  test('converte pesos, água e sintomas do servidor', () async {
    remoto.linhas[NomeTabela.pesos] = [
      {
        'id': 'p1',
        'paciente_id': 'u1',
        'medido_em': '2026-11-24',
        'peso_kg': 84.6,
        'cintura_cm': 92,
      },
    ];
    remoto.linhas[NomeTabela.agua] = [
      {
        'id': 'w1',
        'paciente_id': 'u1',
        'registrado_em': '2026-12-01T11:00:00+00:00',
        'ml': 250,
      },
    ];
    remoto.linhas[NomeTabela.sintomas] = [
      {
        'id': 's1',
        'paciente_id': 'u1',
        'dia': '2026-12-01',
        'nausea': 2,
        'vomito': null,
        'intestino_preso': 0,
        'azia': null,
        'cansaco': 1,
        'tontura': null,
        'falta_apetite': null,
        'diarreia': null,
        'alarmes': ['desidratacao'],
        'nota': 'ok',
      },
    ];
    await baixar('u1');
    final peso = (await banco.observarPesos(paciente: 'u1').first).single;
    expect(
      (peso.medidoEm, peso.pesoKg, peso.cinturaCm, peso.sincronizado),
      (DateTime(2026, 11, 24), 84.6, 92.0, true),
    );
    final agua = (await banco.observarAgua(paciente: 'u1').first).single;
    expect(
      (agua.ml, agua.registradoEm.toUtc()),
      (250, DateTime.utc(2026, 12, 1, 11)),
    );
    final s = (await banco.sintomaDoDia(
      DateTime(2026, 12, 1),
      paciente: 'u1',
    ))!;
    expect(
      (s.id, s.nausea, s.intestinoPreso, s.cansaco, s.nota),
      ('s1', 2, 0, 1, 'ok'),
    );
    expect(s.alarmes, ['desidratacao']);
    expect(s.sincronizado, isTrue);
    expect(await banco.contarFila(), 0);
  });

  test('registro local com envio pendente nunca é sobrescrito', () async {
    await banco.salvarAplicacao(
      id: 'a1',
      aplicadaEm: DateTime(2026, 11, 30, 21),
      doseTexto: '0,5 mg',
      local: LocalAplicacao.bracoEsq,
    );
    remoto.linhas[NomeTabela.aplicacoes] = [
      _aplicacao('a1', DateTime(2026, 11, 30, 20, 5), 'coxa_dir'),
    ];
    await baixar('u1');
    final a = (await banco.observarAplicacoes(paciente: 'u1').first).single;
    expect(a.local, LocalAplicacao.bracoEsq);
    expect(a.sincronizado, isFalse);
    expect(await banco.contarFila(), 1);
  });

  test('exclusão local ainda não enviada não ressuscita o registro', () async {
    await banco.salvarAplicacao(
      id: 'a1',
      aplicadaEm: DateTime(2026, 11, 30, 21),
      doseTexto: '0,5 mg',
      local: LocalAplicacao.bracoEsq,
    );
    final item = (await banco.filaOrdenada()).single;
    await banco.marcarTentativaDeEnvio(item.id);
    await banco.excluir(NomeTabela.aplicacoes, 'a1');
    remoto.linhas[NomeTabela.aplicacoes] = [
      _aplicacao('a1', DateTime(2026, 11, 30, 20, 5), 'coxa_dir'),
    ];
    await baixar('u1');
    expect(await banco.observarAplicacoes(paciente: 'u1').first, isEmpty);
  });

  test('sintoma e peso do mesmo dia: o local pendente fica; o já enviado dá '
      'lugar ao do servidor', () async {
    await banco.salvarSintoma(dia: DateTime(2026, 12, 1), nausea: 3);
    await banco.salvarPeso(
      id: 'p-local',
      medidoEm: DateTime(2026, 11, 24),
      pesoKg: 80,
    );
    remoto.linhas[NomeTabela.sintomas] = [
      {'id': 's-srv', 'paciente_id': 'u1', 'dia': '2026-12-01', 'nausea': 1},
    ];
    remoto.linhas[NomeTabela.pesos] = [
      {
        'id': 'p-srv',
        'paciente_id': 'u1',
        'medido_em': '2026-11-24',
        'peso_kg': 81,
      },
    ];
    await baixar('u1');
    expect(
      (await banco.sintomaDoDia(DateTime(2026, 12, 1), paciente: 'u1'))?.nausea,
      3,
    );
    final pesos = await banco.observarPesos(paciente: 'u1').first;
    expect(pesos.single.id, 'p-local');

    // Depois de enviados (sem pendência), o servidor manda.
    for (final item in await banco.filaOrdenada()) {
      await banco.removerItem(item.id);
    }
    await baixar('u1');
    final s = await banco.sintomaDoDia(DateTime(2026, 12, 1), paciente: 'u1');
    expect((s?.id, s?.nausea), ('s-srv', 1));
    expect(
      (await banco.observarPesos(paciente: 'u1').first).single.id,
      'p-srv',
    );
  });

  test('sem conexão: devolve false e não mexe em nada', () async {
    remoto.erro = Exception('offline');
    await banco.salvarPeso(
      id: 'p1',
      medidoEm: DateTime(2026, 11, 24),
      pesoKg: 80,
    );
    expect(await baixar('u1'), isFalse);
    expect(await banco.observarPesos(paciente: 'u1').first, hasLength(1));
    expect(await banco.contarFila(), 1);
  });

  test('a conta mudou durante a busca: não grava nada', () async {
    remoto.linhas[NomeTabela.aplicacoes] = [
      _aplicacao('a1', DateTime(2026, 11, 30, 20, 5), 'coxa_dir'),
    ];
    expect(await baixar('u1', aindaAtual: () => false), isFalse);
    expect(await banco.observarAplicacoes(paciente: 'u1').first, isEmpty);
  });
}
