import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

import 'conta_repositorio.dart';

const _url = String.fromEnvironment('CANETA_COBRANCA_URL');

class AssinaturaRepositorio {
  AssinaturaRepositorio(this._cliente);

  final SupabaseClient _cliente;

  bool get checkoutDisponivel =>
      const bool.fromEnvironment('CANETA_CHECKOUT_ABACATE') && _url.isNotEmpty;

  Future<({List<Map<String, dynamic>> precos, Map<String, dynamic> status})>
  consultar() async {
    final precos = await _cliente.from('precos').select().order('meses');
    final status = await _cliente.rpc('meu_status_assinatura');
    return (precos: precos, status: Map<String, dynamic>.from(status as Map));
  }

  Future<void> testar() async => await _cliente.rpc('iniciar_teste_gratis');

  Future<Uri> checkout(String plano) async {
    if (!checkoutDisponivel) {
      throw const ErroAssinatura('Checkout indisponível.');
    }
    final dados = await _enviar('POST', plano);
    final url = Uri.tryParse('${dados['url']}');
    if (url == null ||
        url.scheme != 'https' ||
        url.host != 'app.abacatepay.com' ||
        url.userInfo.isNotEmpty ||
        url.hasPort && url.port != 443 ||
        !url.path.startsWith('/pay/')) {
      throw const ErroAssinatura('Não foi possível abrir o checkout.');
    }
    return url;
  }

  Future<void> cancelar() async => await _enviar('DELETE');

  Future<Map<String, dynamic>> _enviar(String metodo, [String? plano]) async {
    final base = Uri.tryParse(_url);
    if (base == null ||
        base.scheme != 'https' ||
        base.host.isEmpty ||
        base.userInfo.isNotEmpty) {
      throw const ErroAssinatura('Serviço de assinatura indisponível.');
    }
    final sessao = _cliente.auth.currentSession;
    if (sessao == null) {
      throw const ErroAssinatura('Entre novamente para continuar.');
    }
    final requisicao = http.Request(metodo, base.resolve('/api/assinatura'))
      ..followRedirects = false
      ..headers['Authorization'] = 'Bearer ${sessao.accessToken}';
    if (plano != null) {
      requisicao.headers['Content-Type'] = 'application/json';
      requisicao.body = jsonEncode({'plano': plano});
    }
    final cliente = http.Client();
    try {
      final resposta = await cliente
          .send(requisicao)
          .then(http.Response.fromStream)
          .timeout(const Duration(seconds: 25));
      if (resposta.statusCode == 401) {
        throw const ErroAssinatura('Entre novamente para continuar.');
      }
      final dados =
          jsonDecode(utf8.decode(resposta.bodyBytes)) as Map<String, dynamic>;
      if (resposta.statusCode != 200) {
        throw ErroAssinatura(
          dados['mensagem'] as String? ?? 'Tente novamente.',
        );
      }
      return dados;
    } finally {
      cliente.close();
    }
  }
}

class ErroAssinatura implements Exception {
  const ErroAssinatura(this.mensagem);
  final String mensagem;
}

final assinaturaRepositorioProvider = Provider<AssinaturaRepositorio?>(
  (ref) => null,
);

final assinaturaProvider = FutureProvider.autoDispose((ref) async {
  final id = ref.watch(pacienteIdAtualProvider);
  final repo = ref.watch(assinaturaRepositorioProvider);
  if (id == null || repo == null) throw StateError('Conta indisponível');
  return repo.consultar();
});
