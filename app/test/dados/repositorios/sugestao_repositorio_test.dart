import 'package:caneta_plus/dados/local/banco.dart';
import 'package:caneta_plus/dados/repositorios/sugestao_repositorio.dart';
import 'package:caneta_plus/dominio/sugestao.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../dominio/sugestao_test.dart' show respostaTeste;

void main() {
  late BancoLocal banco;
  late List<String> pedidos;
  Object? erro;
  var resposta = respostaTeste();
  var usuario = 'u1';
  var agora = DateTime(2026, 12, 9, 12);

  SugestaoRepositorio repo() => SugestaoRepositorio(
    banco,
    (estado) async {
      pedidos.add(estado);
      if (erro != null) throw erro!;
      return resposta;
    },
    () => usuario,
    () => agora,
  );

  setUp(() {
    banco = BancoLocal.emMemoria(pacienteAtual: () => 'u1');
    pedidos = [];
    erro = null;
    resposta = respostaTeste();
    usuario = 'u1';
    agora = DateTime(2026, 12, 9, 12);
  });
  tearDown(() => banco.close());

  test('online: pede ao servidor pelo código do estado e guarda', () async {
    final s = await repo().ler('u1', EstadoAgora.semFome);
    expect(pedidos, ['sem_fome']);
    expect(s?.sugestoes.first.codigo, 'frango');
    expect(
      await banco.lerCache(chaveSugestao('u1', EstadoAgora.semFome)),
      isNotNull,
    );
  });

  test('servidor falhou: usa a última resposta guardada', () async {
    await repo().ler('u1', EstadoAgora.bem);
    erro = Exception('rede');
    final s = await repo().ler('u1', EstadoAgora.bem);
    expect(s?.sugestoes.first.codigo, 'frango');
  });

  test('servidor falhou e nada guardado: repassa o erro', () async {
    erro = Exception('rede');
    expect(() => repo().ler('u1', EstadoAgora.bem), throwsException);
  });

  test('offline: nem chama o servidor e usa a guardada', () async {
    await repo().ler('u1', EstadoAgora.enjoo);
    pedidos.clear();
    final s = await repo().ler('u1', EstadoAgora.enjoo, offline: true);
    expect(pedidos, isEmpty);
    expect(s, isNotNull);
  });

  test('offline sem nada guardado: erro de conexão', () async {
    expect(
      () => repo().ler('u1', EstadoAgora.enjoo, offline: true),
      throwsA(isA<SemSugestaoOffline>()),
    );
  });

  test(
    'guardada de outro dia: mantém as ideias e zera o que foi comido',
    () async {
      resposta = respostaTeste(
        proteinaHoje: 40,
        registros: [
          {
            'momento': 'almoco',
            'proteina_g': 40,
            'atualizado_em': '2026-12-09T15:00:00Z',
          },
        ],
      );
      await repo().ler('u1', EstadoAgora.bem);
      agora = DateTime(2026, 12, 10, 8);
      final s = await repo().ler('u1', EstadoAgora.bem, offline: true);
      expect(s?.dia, '2026-12-10');
      expect(s?.proteinaHoje(const {}), 0);
      expect(s?.sugestoes, isNotEmpty);
    },
  );

  test('a conta trocou durante o pedido: não devolve nem guarda', () async {
    final r = SugestaoRepositorio(
      banco,
      (estado) async {
        usuario = 'u2';
        return resposta;
      },
      () => usuario,
      () => agora,
    );
    expect(await r.ler('u1', EstadoAgora.bem), isNull);
    expect(await banco.lerCache(chaveSugestao('u1', EstadoAgora.bem)), isNull);
  });

  test('cache é por pessoa e por estado', () async {
    await repo().ler('u1', EstadoAgora.bem);
    expect(
      () => repo().ler('u1', EstadoAgora.comFome, offline: true),
      throwsA(isA<SemSugestaoOffline>()),
    );
    expect(
      () => repo().ler('u2', EstadoAgora.bem, offline: true),
      throwsA(isA<SemSugestaoOffline>()),
    );
  });
}
