import 'dart:async';
import 'dart:developer' as dev;
import 'dart:ui' show AppLifecycleState;

import 'package:connectivity_plus/connectivity_plus.dart';

/// Dispara a sincronização: ao abrir, ao voltar do segundo plano, quando a
/// conexão volta e após cada novo registro. Os streams são injetados (em
/// produção: `Connectivity().onConnectivityChanged` e um observer do ciclo).
class GatilhosSync {
  GatilhosSync({
    required this._conectividade,
    required this._ciclo,
    required this._sincronizar,
  });

  final Stream<List<ConnectivityResult>> _conectividade;
  final Stream<AppLifecycleState> _ciclo;
  final Future<void> Function() _sincronizar;
  final List<StreamSubscription<Object?>> _assinaturas = [];

  void iniciar() {
    if (_assinaturas.isNotEmpty) return;
    _assinaturas
      ..add(
        _conectividade.listen((r) {
          if (r.any((c) => c != ConnectivityResult.none)) _disparar();
        }),
      )
      ..add(
        _ciclo.listen((s) {
          if (s == AppLifecycleState.resumed) _disparar();
        }),
      );
    _disparar();
  }

  void aposRegistro() => _disparar();

  Future<void> parar() async {
    for (final a in _assinaturas) {
      await a.cancel();
    }
    _assinaturas.clear();
  }

  void _disparar() {
    unawaited(
      _sincronizar().catchError((Object e) {
        dev.log('Falha ao sincronizar: $e', name: 'caneta.sync');
      }),
    );
  }
}
