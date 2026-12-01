import 'dart:async';

import 'package:caneta_plus/dados/local/banco.dart';
import 'package:caneta_plus/dados/repositorios/conta_repositorio.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

/// De onde o [AvaliadorConta] tira os dados (servidor e cache local).
abstract class FonteConta {
  /// Id do usuário logado, ou null.
  String? usuarioAtual();

  /// Consulta o servidor. Lança se não conseguir.
  Future<EstadoConta> consultar(String id);

  Future<EstadoConta?> lerCache(String id);
  Future<void> gravarCache(String id, EstadoConta estado);
}

/// Último estado conhecido de cada usuário, na tabela `Cache` do banco local
/// (some junto com o resto em `limparTudo`).
class CacheEstadoConta {
  CacheEstadoConta(this._banco);

  final BancoLocal _banco;

  static String _chave(String id) => 'estado_conta:$id';

  Future<EstadoConta?> ler(String id) async {
    final linha = await (_banco.select(
      _banco.cache,
    )..where((c) => c.chave.equals(_chave(id)))).getSingleOrNull();
    if (linha == null) return null;
    for (final e in EstadoConta.values) {
      if (e.name == linha.json) return e;
    }
    return null;
  }

  Future<void> gravar(String id, EstadoConta estado) => _banco
      .into(_banco.cache)
      .insertOnConflictUpdate(
        CacheCompanion.insert(
          chave: _chave(id),
          json: estado.name,
          atualizadoEm: DateTime.now().toUtc(),
        ),
      );
}

/// Calcula o [EstadoConta] e o mantém atualizado: guarda o último sucesso no
/// cache, usa o cache quando o servidor falha, tenta de novo com espera
/// crescente e reavalia quando a conexão volta. Só a avaliação mais recente,
/// do usuário atual, tem efeito.
class AvaliadorConta {
  AvaliadorConta(this._fonte, {Duration Function(int falhas)? atraso})
    : _atraso = atraso ?? atrasoPadrao;

  /// 2 s, 5 s, 10 s e depois a cada 30 s.
  static Duration atrasoPadrao(int falhas) => switch (falhas) {
    0 => const Duration(seconds: 2),
    1 => const Duration(seconds: 5),
    2 => const Duration(seconds: 10),
    _ => const Duration(seconds: 30),
  };

  final FonteConta _fonte;
  final Duration Function(int) _atraso;
  final _estados = StreamController<EstadoConta>.broadcast();
  final _falhou = StreamController<bool>.broadcast();
  final _assinaturas = <StreamSubscription<Object?>>[];
  Timer? _timer;
  int _sequencia = 0;
  String? _idUltimo;
  int _falhas = 0;
  EstadoConta? _ultimo;
  bool _fechado = false;

  Stream<EstadoConta> get estados => _estados.stream;

  /// true quando não há estado conhecido nem cache e a consulta falhou.
  Stream<bool> get falhou => _falhou.stream;

  /// Passa a reavaliar a cada mudança de login e quando a conexão volta.
  void iniciar({
    required Stream<Object?> mudancasAuth,
    required Stream<List<ConnectivityResult>> conectividade,
  }) {
    if (_assinaturas.isNotEmpty) return;
    _assinaturas
      ..add(mudancasAuth.listen((_) => avaliar()))
      ..add(
        conectividade.listen((r) {
          if (r.any((c) => c != ConnectivityResult.none)) avaliar();
        }),
      );
    avaliar();
  }

  /// Só a avaliação mais recente (e do usuário ainda logado) pode emitir,
  /// gravar cache, sinalizar falha ou agendar nova tentativa.
  /// Se não der para ler o usuário, o resultado é descartado.
  bool _vale(int minha, String? id) {
    if (_fechado || minha != _sequencia) return false;
    try {
      return _fonte.usuarioAtual() == id;
    } catch (_) {
      return false;
    }
  }

  Future<void> avaliar() async {
    if (_fechado) return;
    _timer?.cancel();
    final minha = ++_sequencia;
    final id = _fonte.usuarioAtual();
    if (id == null) {
      _falhas = 0;
      _emitir(null, EstadoConta.deslogado);
      return;
    }
    EstadoConta? estado;
    try {
      estado = await _fonte.consultar(id);
    } catch (_) {
      estado = null;
    }
    if (!_vale(minha, id)) return;
    if (estado != null) {
      try {
        await _fonte.gravarCache(id, estado);
      } catch (_) {
        // Cache é só reforço: falhar em gravar não muda o estado.
      }
      if (!_vale(minha, id)) return;
      _falhas = 0;
      _emitir(id, estado);
      return;
    }
    EstadoConta? cache;
    try {
      cache = await _fonte.lerCache(id);
    } catch (_) {
      cache = null;
    }
    if (!_vale(minha, id)) return;
    if (cache != null) _emitir(id, cache);
    // Sem estado conhecido para ESTE usuário (e sem cache): avisa.
    if (cache == null && (_ultimo == null || _idUltimo != id)) {
      _falhou.add(true);
    }
    _agendar();
  }

  void _agendar() {
    _timer?.cancel();
    _timer = Timer(_atraso(_falhas++), avaliar);
  }

  void _emitir(String? id, EstadoConta estado) {
    if (_fechado) return;
    _idUltimo = id;
    if (_ultimo != estado) {
      _ultimo = estado;
      _estados.add(estado);
    }
    _falhou.add(false);
  }

  Future<void> fechar() async {
    _fechado = true;
    _timer?.cancel();
    for (final a in _assinaturas) {
      await a.cancel();
    }
    _assinaturas.clear();
    await _estados.close();
    await _falhou.close();
  }
}
