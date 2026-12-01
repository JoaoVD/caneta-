import 'dart:convert';
import 'dart:developer' as dev;

import 'package:caneta_plus/dados/local/banco.dart';
import 'package:caneta_plus/dados/providers.dart';
import 'package:caneta_plus/dados/repositorios/conta_repositorio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Lê o nome de [pacienteId] em `perfis` (null se não há linha).
typedef LerNomePerfil = Future<String?> Function(String pacienteId);

/// Nome do perfil guardado no aparelho (`Cache`, chave `perfil:<pacienteId>`,
/// JSON `{"nome": ...}`), para a saudação funcionar offline.
class PerfilLocal {
  PerfilLocal(this._banco);

  final BancoLocal _banco;

  static String chave(String pacienteId) => 'perfil:$pacienteId';

  static String? _nome(String? json) {
    if (json == null) return null;
    try {
      final j = jsonDecode(json);
      return j is Map && j['nome'] is String ? j['nome'] as String : null;
    } on FormatException {
      return null;
    }
  }

  Stream<String?> observarNome(String pacienteId) =>
      _banco.observarCache(chave(pacienteId)).map(_nome);

  /// Guarda o nome do servidor. Sem conexão (ou qualquer erro) ou sem
  /// linha, mantém o que havia; se [aindaAtual] diz que a conta mudou
  /// durante a leitura, também.
  Future<void> atualizar(
    String pacienteId,
    LerNomePerfil ler, {
    bool Function()? aindaAtual,
  }) async {
    final String? nome;
    try {
      nome = await ler(pacienteId);
    } catch (e) {
      dev.log('Perfil não atualizado: ${e.runtimeType}', name: 'caneta');
      return;
    }
    if (nome == null) return;
    if (aindaAtual != null && !aindaAtual()) return;
    await _banco.gravarCache(chave(pacienteId), jsonEncode({'nome': nome}));
  }
}

LerNomePerfil lerNomePerfilSupabase(SupabaseClient cliente) => (uid) async {
  final linhas = await cliente
      .from('perfis')
      .select('nome')
      .eq('id', uid)
      .limit(1);
  return linhas.isEmpty ? null : linhas.first['nome'] as String?;
};

final perfilLocalProvider = Provider<PerfilLocal>(
  (ref) => PerfilLocal(ref.watch(bancoLocalProvider)),
);

/// Lê o nome no servidor. Preenchido em `main`.
final lerNomePerfilProvider = Provider<LerNomePerfil>(
  (ref) => throw UnimplementedError('lerNomePerfilProvider não configurado'),
);

/// Nome do paciente logado, do cache local (null se não há).
/// Refeito a cada troca de conta ([pacienteIdAtualProvider]).
final nomePerfilProvider = StreamProvider<String?>((ref) {
  final id = ref.watch(pacienteIdAtualProvider);
  if (id == null) return Stream.value(null);
  return ref.watch(perfilLocalProvider).observarNome(id);
});
