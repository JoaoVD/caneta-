import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class PrivacidadeRepositorio {
  PrivacidadeRepositorio(this._cliente);

  final SupabaseClient _cliente;

  Future<Uint8List> baixarDados() async {
    final dados = await _cliente.rpc('baixar_meus_dados');
    return Uint8List.fromList(
      utf8.encode(const JsonEncoder.withIndent('  ').convert(dados)),
    );
  }

  Future<void> solicitarExclusao(String confirmacao) async {
    await _cliente.rpc(
      'excluir_minha_conta',
      params: {'p_confirmacao': confirmacao},
    );
  }
}

final privacidadeRepositorioProvider = Provider<PrivacidadeRepositorio?>(
  (ref) => null,
);
