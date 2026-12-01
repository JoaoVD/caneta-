import 'package:caneta_plus/dados/local/banco.dart';
import 'package:caneta_plus/dados/repositorios/registros_repositorio.dart';
import 'package:caneta_plus/dominio/modelos.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late BancoLocal banco;
  late String paciente;
  late int avisos;
  late int reagendamentos;
  late RegistrosRepositorio repo;

  setUp(() {
    paciente = 'u1';
    banco = BancoLocal.emMemoria(pacienteAtual: () => paciente);
    avisos = 0;
    reagendamentos = 0;
    repo = RegistrosRepositorio(
      banco,
      aposRegistro: () => avisos++,
      aposAplicacao: () async => reagendamentos++,
    );
  });
  tearDown(() => banco.close());

  test('registrar aplicação aparece no histórico, entra na fila, dispara a '
      'sincronização e reagenda os lembretes', () async {
    final historico = repo.aplicacoes();
    expect(await historico.first, isEmpty);

    await repo.registrarAplicacao(
      em: DateTime(2026, 11, 26, 20, 5),
      doseTexto: '0,5 mg',
      local: LocalAplicacao.abdomeDir,
    );

    final lista = await repo.aplicacoes().first;
    expect(lista, hasLength(1));
    expect(lista.single.aplicadaEm, DateTime(2026, 11, 26, 20, 5));
    expect(lista.single.doseTexto, '0,5 mg');
    expect(lista.single.local, LocalAplicacao.abdomeDir);
    expect(lista.single.pacienteId, 'u1');
    final fila = await banco.filaOrdenada();
    expect(fila.single.tabela, NomeTabela.aplicacoes);
    expect(fila.single.registroId, lista.single.id);
    expect(avisos, 1);
    expect(reagendamentos, 1);
  });

  test('histórico mais recente primeiro e só do paciente atual', () async {
    await repo.registrarAplicacao(
      em: DateTime(2026, 11, 19, 21, 40),
      doseTexto: '0,5 mg',
      local: LocalAplicacao.coxaDir,
    );
    await repo.registrarAplicacao(
      em: DateTime(2026, 11, 26, 20, 5),
      doseTexto: '0,5 mg',
      local: LocalAplicacao.abdomeDir,
    );
    paciente = 'u2';
    await repo.registrarAplicacao(
      em: DateTime(2026, 11, 27, 8),
      doseTexto: '1 mg',
      local: LocalAplicacao.bracoEsq,
    );
    paciente = 'u1';
    final lista = await repo.aplicacoes().first;
    expect(lista.map((a) => a.local), [
      LocalAplicacao.abdomeDir,
      LocalAplicacao.coxaDir,
    ]);
  });

  test('o histórico observado atualiza a cada registro', () async {
    final tamanhos = repo.aplicacoes().map((l) => l.length);
    final esperado = expectLater(tamanhos, emitsThrough(1));
    await repo.registrarAplicacao(
      em: DateTime(2026, 11, 26, 20),
      doseTexto: '0,5 mg',
      local: LocalAplicacao.abdomeEsq,
    );
    await esperado;
  });

  test('dose vazia é recusada e nada é gravado', () async {
    await expectLater(
      repo.registrarAplicacao(
        em: DateTime(2026, 11, 26, 20),
        doseTexto: '  ',
        local: LocalAplicacao.abdomeEsq,
      ),
      throwsArgumentError,
    );
    expect(await banco.contarFila(), 0);
    expect(avisos, 0);
  });

  test('falha ao reagendar não desfaz o registro', () async {
    repo = RegistrosRepositorio(
      banco,
      aposRegistro: () => avisos++,
      aposAplicacao: () async => throw StateError('sem plugin'),
    );
    await repo.registrarAplicacao(
      em: DateTime(2026, 11, 26, 20),
      doseTexto: '0,5 mg',
      local: LocalAplicacao.abdomeEsq,
    );
    expect(await repo.aplicacoes().first, hasLength(1));
    expect(avisos, 1);
  });

  test('sintomas, pesos e água: gravam local + fila e avisam', () async {
    await repo.registrarSintoma(dia: DateTime(2026, 11, 30), nausea: 2);
    await repo.registrarPeso(em: DateTime(2026, 11, 30), pesoKg: 80.5);
    await repo.registrarAgua(em: DateTime(2026, 11, 30, 10), ml: 250);
    expect((await repo.sintomas().first).single.nausea, 2);
    expect((await repo.pesos().first).single.pesoKg, 80.5);
    expect((await repo.agua().first).single.ml, 250);
    expect(await banco.contarFila(), 3);
    expect(avisos, 3);
    expect(reagendamentos, 0);
  });

  test('sintoma do dia: o de hoje do paciente dado, ou null', () async {
    expect(await repo.sintomaDoDia(DateTime(2026, 12, 1, 9)), isNull);
    await repo.registrarSintoma(dia: DateTime(2026, 12, 1, 8), nausea: 2);
    await repo.registrarSintoma(dia: DateTime(2026, 11, 30, 8), azia: 1);
    final hoje = await repo.sintomaDoDia(DateTime(2026, 12, 1, 22));
    expect(hoje?.nausea, 2);
    expect(hoje?.azia, isNull);
    expect(
      await repo.sintomaDoDia(DateTime(2026, 12, 1), paciente: 'outro'),
      isNull,
    );
  });
}
