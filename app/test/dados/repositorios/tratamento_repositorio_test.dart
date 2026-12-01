import 'package:caneta_plus/dados/local/banco.dart';
import 'package:caneta_plus/dados/repositorios/tratamento_repositorio.dart';
import 'package:caneta_plus/dominio/modelos.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late BancoLocal banco;
  late TratamentoLocal local;

  setUp(() {
    banco = BancoLocal.emMemoria(pacienteAtual: () => 'u1');
    local = TratamentoLocal(banco);
  });
  tearDown(() => banco.close());

  const linhaServidor = {
    'id': 't1',
    'medicamento': 'Semaglutida',
    'dose_texto': '0,5 mg',
    'frequencia': 'semanal',
    'dia_semana': 4,
    'horario': '20:00:00',
    'inicio': '2026-10-20',
  };

  test('grava e lê o tratamento ativo pela chave do paciente', () async {
    await local.gravar('u1', linhaServidor);
    final linha = await (banco.select(banco.cache)).getSingle();
    expect(linha.chave, 'tratamento_ativo:u1');
    final t = await local.ler('u1');
    expect(t?.medicamento, 'Semaglutida');
    expect(t?.doseTexto, '0,5 mg');
    expect(t?.frequencia, Frequencia.semanal);
    expect(t?.diaSemana, 4);
    expect(t?.horario, const TimeOfDayLocal(20, 0));
    expect(t?.inicio, DateTime(2026, 10, 20));
    expect(await local.ler('u2'), isNull);
  });

  test(
    'atualizar do servidor troca o cache; erro mantém o que havia',
    () async {
      await local.gravar('u1', linhaServidor);
      await local.atualizar(
        'u1',
        (_) async => {...linhaServidor, 'dia_semana': 6, 'horario': '09:30:00'},
      );
      final t = await local.ler('u1');
      expect((t?.diaSemana, t?.horario), (6, const TimeOfDayLocal(9, 30)));

      await local.atualizar('u1', (_) async => throw Exception('offline'));
      expect((await local.ler('u1'))?.diaSemana, 6);
    },
  );

  test('sem tratamento ativo no servidor: apaga o cache', () async {
    await local.gravar('u1', linhaServidor);
    await local.atualizar('u1', (_) async => null);
    expect(await local.ler('u1'), isNull);
  });

  test('lê o tratamento do paciente pedido', () async {
    String? pedido;
    await local.atualizar('u7', (id) async {
      pedido = id;
      return linhaServidor;
    });
    expect(pedido, 'u7');
    expect(await local.ler('u7'), isNotNull);
  });

  test('a conta mudou durante a leitura: não grava nem apaga', () async {
    await local.gravar('u1', linhaServidor);
    await local.atualizar(
      'u1',
      (_) async => {...linhaServidor, 'dia_semana': 6},
      aindaAtual: () => false,
    );
    expect((await local.ler('u1'))?.diaSemana, 4);
    await local.atualizar('u1', (_) async => null, aindaAtual: () => false);
    expect(await local.ler('u1'), isNotNull);
  });

  test('observar emite a cada mudança', () async {
    final dias = local.observar('u1').map((t) => t?.diaSemana);
    final esperado = expectLater(dias, emitsInOrder([null, 4]));
    await Future<void>.delayed(Duration.zero);
    await local.gravar('u1', linhaServidor);
    await esperado;
  });
}
