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

  group('peso: um por dia', () {
    test(
      'registrar de novo no mesmo dia substitui (o mais novo vale)',
      () async {
        await repo.registrarPeso(
          em: DateTime(2026, 12, 1, 8),
          pesoKg: 84.6,
          cinturaCm: 92,
        );
        await repo.registrarPeso(em: DateTime(2026, 12, 1, 21), pesoKg: 84.2);
        await repo.registrarPeso(em: DateTime(2026, 11, 30), pesoKg: 85);
        final lista = await repo.pesos().first;
        expect(lista.map((p) => p.pesoKg), [84.2, 85]);
        expect(lista.first.cinturaCm, isNull);
        expect(lista.first.medidoEm, DateTime(2026, 12, 1));
        // Um item na fila por registro.
        expect(await banco.contarFila(), 2);
      },
    );

    test('o mesmo dia de outro paciente não é substituído', () async {
      await repo.registrarPeso(em: DateTime(2026, 12, 1), pesoKg: 84.6);
      paciente = 'u2';
      await repo.registrarPeso(em: DateTime(2026, 12, 1), pesoKg: 70);
      expect((await repo.pesos().first).single.pesoKg, 70);
      paciente = 'u1';
      expect((await repo.pesos().first).single.pesoKg, 84.6);
    });
  });

  group('água', () {
    test('cada toque é uma linha; desfazer remove só a última', () async {
      await repo.registrarAgua(em: DateTime(2026, 12, 1, 9), ml: 250);
      final id = await repo.registrarAgua(
        em: DateTime(2026, 12, 1, 10),
        ml: 500,
      );
      expect(await repo.agua().first, hasLength(2));
      await repo.desfazerAgua(id);
      final lista = await repo.agua().first;
      expect(lista.single.ml, 250);
      // A linha nunca enviada sai da fila sem gerar delete.
      final fila = await banco.filaOrdenada();
      expect(fila.single.operacao, 'upsert');
      expect(fila.single.registroId, lista.single.id);
      expect(avisos, 3);
    });

    test('desfazer linha já enviada deixa o delete na fila', () async {
      final id = await repo.registrarAgua(em: DateTime(2026, 12, 1), ml: 200);
      final item = (await banco.filaOrdenada()).single;
      await banco.marcarTentativaDeEnvio(item.id);
      await banco.removerItem(item.id);
      await repo.desfazerAgua(id);
      final fila = await banco.filaOrdenada();
      expect(fila.single.operacao, 'delete');
      expect(fila.single.registroId, id);
    });

    test('meta ajustada: guardada por paciente e removível', () async {
      expect(await repo.metaAguaAjustada(paciente: 'u1').first, isNull);
      await repo.ajustarMetaAgua(3000, paciente: 'u1');
      expect(await repo.metaAguaAjustada(paciente: 'u1').first, 3000);
      expect(await repo.metaAguaAjustada(paciente: 'u2').first, isNull);
      expect(await banco.lerCache('meta_agua:u1'), '3000');
      await repo.usarMetaSugerida(paciente: 'u1');
      expect(await repo.metaAguaAjustada(paciente: 'u1').first, isNull);
    });

    test(
      'meta ajustada fora de 500–6000 ou fora do passo é recusada',
      () async {
        for (final ml in [250, 6250, 2600]) {
          await expectLater(
            repo.ajustarMetaAgua(ml, paciente: 'u1'),
            throwsArgumentError,
          );
        }
        await banco.gravarCache('meta_agua:u1', '"lixo"');
        expect(await repo.metaAguaAjustada(paciente: 'u1').first, isNull);
      },
    );
  });
}
