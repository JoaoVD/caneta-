import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

import 'compras_lojas.dart';

import 'conta_repositorio.dart';

const _url = String.fromEnvironment('CANETA_COBRANCA_URL');

class AssinaturaRepositorio {
  AssinaturaRepositorio(this._cliente);

  final SupabaseClient _cliente;
  final _lojas = ComprasLojas();
  Map<String, Package> _pacotes = {};
  String? _titularDosPacotes;
  bool _compraEmAndamento = false;

  bool get lojasDisponiveis => _lojas.disponivel && _url.isNotEmpty;
  Uri get gerenciarNaLoja => ComprasLojas.gerenciamento;

  Future<void> comprarNaLoja(String plano) => _operarLoja((usuario) async {
    final pacote = _titularDosPacotes == usuario ? _pacotes[plano] : null;
    if (pacote == null) {
      throw const ErroAssinatura('Plano indisponível na loja.');
    }
    await _lojas.comprar(usuario, pacote);
  });

  Future<void> restaurarNaLoja() => _operarLoja(_lojas.restaurar);

  Future<void> atualizarDaLoja() => _operarLoja((_) async {});

  Future<void> _operarLoja(Future<void> Function(String) acao) async {
    final sessao = _cliente.auth.currentSession;
    if (!lojasDisponiveis || sessao == null || _compraEmAndamento) {
      throw const ErroAssinatura('Compras na loja indisponíveis.');
    }
    _compraEmAndamento = true;
    try {
      await acao(sessao.user.id);
      if (_cliente.auth.currentUser?.id != sessao.user.id) return;
      await _enviar('POST', caminho: '/api/assinatura/lojas');
    } finally {
      _compraEmAndamento = false;
    }
  }

  Future<Map<String, String>> precosNaLoja() async {
    final usuario = _cliente.auth.currentUser?.id;
    if (!lojasDisponiveis || usuario == null || _compraEmAndamento) return {};
    if (_titularDosPacotes != usuario) {
      _titularDosPacotes = null;
      _pacotes = {};
    }
    final pacotes = await _lojas.pacotes(usuario);
    if (_cliente.auth.currentUser?.id != usuario) return {};
    _pacotes = pacotes;
    _titularDosPacotes = usuario;
    return {
      for (final pacote in pacotes.entries)
        pacote.key: pacote.value.storeProduct.priceString,
    };
  }

  bool get checkoutDisponivel =>
      !ComprasLojas.mobile &&
      const bool.fromEnvironment('CANETA_CHECKOUT_ABACATE') &&
      _url.isNotEmpty;

  Future<({List<Map<String, dynamic>> precos, Map<String, dynamic> status})>
  consultar() async {
    final precos = await _cliente.from('precos').select().order('meses');
    final status = await _cliente.rpc('meu_status_assinatura');
    return (precos: precos, status: Map<String, dynamic>.from(status as Map));
  }

  Future<DateTime?> validadePremium() async {
    final status = await _cliente.rpc('meu_status_assinatura');
    if (status is! Map) return null;
    return DateTime.tryParse('${status['valida_ate']}');
  }

  Future<void> testar() async => await _cliente.rpc('iniciar_teste_gratis');

  Future<Uri> checkout(String plano) async {
    if (!checkoutDisponivel) {
      throw const ErroAssinatura('Checkout indisponível.');
    }
    final dados = await _enviar('POST', plano: plano);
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

  Future<Map<String, dynamic>> _enviar(
    String metodo, {
    String? plano,
    String caminho = '/api/assinatura',
  }) async {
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
    final requisicao = http.Request(metodo, base.resolve(caminho))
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

final precosDasLojasProvider = FutureProvider.autoDispose((ref) async {
  final id = ref.watch(pacienteIdAtualProvider);
  final repo = ref.watch(assinaturaRepositorioProvider);
  if (id == null || repo == null) return <String, String>{};
  return repo.precosNaLoja();
});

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
