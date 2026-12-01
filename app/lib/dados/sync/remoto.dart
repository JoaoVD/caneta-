import 'dart:async';
import 'dart:developer' as dev;
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

/// Falha de conexão: o sincronizador para e mantém o resto da fila.
class ErroRede implements Exception {
  const ErroRede(this.mensagem);
  final String mensagem;

  @override
  String toString() => 'ErroRede: $mensagem';
}

/// Servidor recusou o dado (check, RLS...): repetir não adianta.
class ErroPermanente implements Exception {
  const ErroPermanente(this.codigo, this.mensagem);
  final String codigo;
  final String mensagem;

  @override
  String toString() => 'ErroPermanente($codigo): $mensagem';
}

abstract class Remoto {
  Future<void> upsert(
    String tabela,
    Map<String, dynamic> linha, {
    String? onConflict,
  });

  Future<void> excluir(String tabela, String id);
}

/// Converte qualquer exceção em [ErroRede] ou [ErroPermanente].
/// Se o servidor respondeu com erro de dado (22xxx, 23xxx, 42xxx, PGRST2xx),
/// com `raise exception` sem código num gatilho (P0001: regra do banco) ou
/// com um status HTTP 4xx numérico (exceto 401, 408 e 429), repetir não
/// adianta: permanente. Autenticação (PGRST301...), 5xx, timeout e
/// falta de conexão são [ErroRede]. Erro desconhecido também (nada se perde),
/// mas é registrado no log sem dados do registro.
Exception classificarErro(Object e) {
  if (e is ErroRede) return e;
  if (e is ErroPermanente) return e;
  if (e is SocketException || e is TimeoutException) {
    return ErroRede(e.runtimeType.toString());
  }
  if (e is PostgrestException) {
    final c = e.code ?? '';
    // Status HTTP numérico (3 dígitos) vem antes do SQLSTATE (5 caracteres):
    // '429' começa com '42' mas é limite de requisições, não erro de dado.
    final status = RegExp(r'^\d{3}$').hasMatch(c);
    if (status
        ? _http4xxPermanente(c)
        : (c.startsWith('22') ||
              c.startsWith('23') ||
              c.startsWith('42') ||
              c == 'P0001' ||
              c.startsWith('PGRST2'))) {
      return ErroPermanente(c, e.message);
    }
    return ErroRede(c.isEmpty ? e.message : c);
  }
  dev.log(
    'Erro de envio não classificado: ${e.runtimeType}',
    name: 'caneta.sync',
  );
  return ErroRede(e.runtimeType.toString());
}

/// Código que é um status HTTP 4xx (ex.: '400', '403', '404'), salvo os que
/// podem passar sozinhos: 401 (sessão), 408 (tempo esgotado) e 429 (limite).
bool _http4xxPermanente(String c) {
  if (!RegExp(r'^4\d\d$').hasMatch(c)) return false;
  return c != '401' && c != '408' && c != '429';
}

class RemotoSupabase implements Remoto {
  RemotoSupabase(this._cliente);

  final SupabaseClient _cliente;

  @override
  Future<void> upsert(
    String tabela,
    Map<String, dynamic> linha, {
    String? onConflict,
  }) async {
    try {
      await _cliente.from(tabela).upsert(linha, onConflict: onConflict ?? 'id');
    } catch (e) {
      throw classificarErro(e);
    }
  }

  @override
  Future<void> excluir(String tabela, String id) async {
    try {
      await _cliente.from(tabela).delete().eq('id', id);
    } catch (e) {
      throw classificarErro(e);
    }
  }
}
