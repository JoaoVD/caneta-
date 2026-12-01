import 'dart:async';

import 'package:caneta_plus/dados/local/banco.dart';
import 'package:caneta_plus/dados/repositorios/avaliador_conta.dart';
import 'package:caneta_plus/dados/repositorios/conta_repositorio.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';

class _Fonte implements FonteConta {
  String? usuario = 'u1';
  EstadoConta? cache;
  final gravados = <EstadoConta>[];
  Future<EstadoConta> Function(String id) consulta = (_) async =>
      EstadoConta.pronto;

  @override
  String? usuarioAtual() => usuario;

  @override
  Future<EstadoConta> consultar(String id) => consulta(id);

  @override
  Future<EstadoConta?> lerCache(String id) async => cache;

  @override
  Future<void> gravarCache(String id, EstadoConta estado) async {
    gravados.add(estado);
    cache = estado;
  }
}

/// Fonte cuja leitura do usuário pode lançar (ex.: auth indisponível).
class _FonteQueLanca implements FonteConta {
  _FonteQueLanca(this._usuario);

  final String Function() _usuario;
  Future<EstadoConta> Function() consulta = () async => EstadoConta.pronto;

  @override
  String? usuarioAtual() => _usuario();

  @override
  Future<EstadoConta> consultar(String id) => consulta();

  @override
  Future<EstadoConta?> lerCache(String id) async => null;

  @override
  Future<void> gravarCache(String id, EstadoConta estado) async {}
}

Future<void> _fluxo() => Future<void>.delayed(Duration.zero);

Future<void> _pausa() => Future<void>.delayed(const Duration(milliseconds: 30));

void main() {
  late _Fonte fonte;
  late AvaliadorConta av;
  late List<EstadoConta> emitidos;
  late List<bool> falhas;

  setUp(() {
    fonte = _Fonte();
    av = AvaliadorConta(fonte, atraso: (_) => const Duration(milliseconds: 5));
    emitidos = [];
    falhas = [];
    av.estados.listen(emitidos.add);
    av.falhou.listen(falhas.add);
  });
  tearDown(() => av.fechar());

  test('sucesso emite o estado e grava no cache', () async {
    await av.avaliar();
    await _fluxo();
    expect(emitidos, [EstadoConta.pronto]);
    expect(fonte.gravados, [EstadoConta.pronto]);
  });

  test('sem usuário emite deslogado sem consultar', () async {
    fonte.usuario = null;
    fonte.consulta = (_) => throw StateError('não devia consultar');
    await av.avaliar();
    await _fluxo();
    expect(emitidos, [EstadoConta.deslogado]);
  });

  test('falha com cache emite o estado do cache', () async {
    fonte.cache = EstadoConta.onboardingPendente;
    fonte.consulta = (_) => throw Exception('offline');
    await av.avaliar();
    await _fluxo();
    expect(emitidos, [EstadoConta.onboardingPendente]);
    expect(falhas, isNot(contains(true)));
  });

  test('falha sem cache avisa, tenta de novo e termina em sucesso', () async {
    var chamadas = 0;
    fonte.consulta = (_) async {
      if (++chamadas < 3) throw Exception('offline');
      return EstadoConta.pronto;
    };
    await av.avaliar();
    await _fluxo();
    expect(emitidos, isEmpty);
    expect(falhas, [true]);
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(chamadas, 3);
    expect(emitidos, [EstadoConta.pronto]);
    expect(falhas.last, isFalse);
  });

  test('resultado mais antigo que o último emitido é descartado', () async {
    final lenta = Completer<EstadoConta>();
    var n = 0;
    fonte.consulta = (_) {
      n++;
      return n == 1 ? lenta.future : Future.value(EstadoConta.pronto);
    };
    final primeira = av.avaliar();
    await av.avaliar();
    await _fluxo();
    expect(emitidos, [EstadoConta.pronto]);
    lenta.complete(EstadoConta.onboardingPendente);
    await primeira;
    await _fluxo();
    expect(emitidos, [EstadoConta.pronto]);
    expect(fonte.cache, EstadoConta.pronto);
  });

  test('avaliações sobrepostas: só a mais recente emite (a antiga termina por último)', () async {
    final lenta = Completer<EstadoConta>();
    var n = 0;
    fonte.consulta = (_) {
      n++;
      return n == 1 ? lenta.future : Future.value(EstadoConta.pronto);
    };
    final primeira = av.avaliar();
    final segunda = av.avaliar();
    await segunda;
    lenta.complete(EstadoConta.onboardingPendente);
    await primeira;
    await _fluxo();
    expect(emitidos, [EstadoConta.pronto]);
    expect(fonte.gravados, [EstadoConta.pronto]);
  });

  group('a antiga termina enquanto a mais recente ainda espera', () {
    late Completer<EstadoConta> primeira;
    late Completer<EstadoConta> segunda;
    late int consultas;

    setUp(() {
      primeira = Completer<EstadoConta>();
      segunda = Completer<EstadoConta>();
      consultas = 0;
      fonte.consulta = (_) =>
          ++consultas == 1 ? primeira.future : segunda.future;
    });

    Future<void> verificarSemEfeito(Future<void> antiga) async {
      await antiga;
      await _pausa();
      expect(emitidos, isEmpty);
      expect(fonte.gravados, isEmpty);
      expect(falhas, isEmpty);
      expect(consultas, 2, reason: 'nenhuma nova tentativa agendada');
    }

    Future<void> verificarMaisRecenteEmite(Future<void> recente) async {
      segunda.complete(EstadoConta.pronto);
      await recente;
      await _fluxo();
      expect(emitidos, [EstadoConta.pronto]);
      expect(fonte.gravados, [EstadoConta.pronto]);
      expect(falhas, [false]);
    }

    test('sucesso da antiga não tem efeito', () async {
      final antiga = av.avaliar();
      final recente = av.avaliar();
      primeira.complete(EstadoConta.onboardingPendente);
      await verificarSemEfeito(antiga);
      await verificarMaisRecenteEmite(recente);
    });

    test('falha da antiga (com cache) não tem efeito', () async {
      fonte.cache = EstadoConta.onboardingPendente;
      final antiga = av.avaliar();
      final recente = av.avaliar();
      primeira.completeError(Exception('offline'));
      await verificarSemEfeito(antiga);
      await verificarMaisRecenteEmite(recente);
    });
  });

  test('usuarioAtual que lança depois de uma falha descarta o resultado sem lançar', () async {
    var chamadas = 0;
    final fonteQueLanca = _FonteQueLanca(() {
      if (++chamadas > 1) throw StateError('auth indisponível');
      return 'u1';
    });
    final outro = AvaliadorConta(
      fonteQueLanca,
      atraso: (_) => const Duration(hours: 1),
    );
    final emitidosOutro = <EstadoConta>[];
    outro.estados.listen(emitidosOutro.add);
    addTearDown(outro.fechar);
    fonteQueLanca.consulta = () => throw Exception('offline');
    await outro.avaliar();
    await _fluxo();
    expect(emitidosOutro, isEmpty);
  });

  test(
    'falha de avaliação antiga não emite cache nem agenda nova tentativa',
    () async {
      final lenta = Completer<EstadoConta>();
      var n = 0;
      fonte.cache = EstadoConta.onboardingPendente;
      fonte.consulta = (_) {
        n++;
        return n == 1 ? lenta.future : Future.value(EstadoConta.pronto);
      };
      final primeira = av.avaliar();
      await av.avaliar();
      lenta.completeError(Exception('offline'));
      await primeira;
      await _pausa();
      expect(emitidos, [EstadoConta.pronto]);
      expect(n, 2);
    },
  );

  test('resultado lento do usuário A após troca para B nunca é emitido nem gravado', () async {
    final lentaA = Completer<EstadoConta>();
    fonte.usuario = 'A';
    fonte.consulta = (id) =>
        id == 'A' ? lentaA.future : Future.value(EstadoConta.deslogado);
    final primeira = av.avaliar();
    fonte.usuario = 'B';
    fonte.consulta = (_) async => EstadoConta.onboardingPendente;
    // Mesmo sem nova avaliação em curso, o id mudou: resultado de A é descartado.
    lentaA.complete(EstadoConta.pronto);
    await primeira;
    await _fluxo();
    expect(emitidos, isEmpty);
    expect(fonte.gravados, isEmpty);
  });

  test(
    'depois de deslogar, usuário novo offline sem cache sinaliza falha',
    () async {
      fonte.usuario = null;
      await av.avaliar();
      await _fluxo();
      expect(emitidos, [EstadoConta.deslogado]);
      fonte.usuario = 'B';
      fonte.consulta = (_) => throw Exception('offline');
      await av.avaliar();
      await _fluxo();
      expect(falhas.last, isTrue);
    },
  );

  test('quando a conexão volta, reavalia', () async {
    final conn = StreamController<List<ConnectivityResult>>();
    addTearDown(conn.close);
    var chamadas = 0;
    fonte.consulta = (_) async {
      chamadas++;
      throw Exception('offline');
    };
    av = AvaliadorConta(fonte, atraso: (_) => const Duration(hours: 1));
    av.iniciar(mudancasAuth: const Stream.empty(), conectividade: conn.stream);
    await _pausa();
    final antes = chamadas;
    conn.add([ConnectivityResult.none]);
    await _pausa();
    expect(chamadas, antes);
    conn.add([ConnectivityResult.wifi]);
    await _pausa();
    expect(chamadas, antes + 1);
    await av.fechar();
  });

  group('CacheEstadoConta', () {
    test('guarda por usuário e some com limparTudo', () async {
      final banco = BancoLocal.emMemoria(pacienteAtual: () => 'u1');
      addTearDown(banco.close);
      final cache = CacheEstadoConta(banco);
      expect(await cache.ler('u1'), isNull);
      await cache.gravar('u1', EstadoConta.pronto);
      await cache.gravar('u1', EstadoConta.onboardingPendente);
      await cache.gravar('u2', EstadoConta.pronto);
      expect(await cache.ler('u1'), EstadoConta.onboardingPendente);
      expect(await cache.ler('u2'), EstadoConta.pronto);
      await banco.limparTudo();
      expect(await cache.ler('u1'), isNull);
    });
  });
}
