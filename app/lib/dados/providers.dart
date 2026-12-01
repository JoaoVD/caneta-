import 'package:caneta_plus/dados/local/banco.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// O único [BancoLocal] do app. Preenchido em `main` (testes: `emMemoria`).
final bancoLocalProvider = Provider<BancoLocal>(
  (ref) => throw UnimplementedError('bancoLocalProvider não configurado'),
);

/// Id do usuário logado (ou null). Preenchido em `main`.
final usuarioAtualProvider = Provider<String? Function()>(
  (ref) => throw UnimplementedError('usuarioAtualProvider não configurado'),
);

/// Relógio injetável (testes usam data fixa).
final relogioProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// Avisa a sincronização de que há registro novo. Em `main`, dispara
/// `GatilhosSync.aposRegistro`.
final aposRegistroProvider = Provider<void Function()>((ref) => () {});
