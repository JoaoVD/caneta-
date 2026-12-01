import 'dart:convert';
import 'dart:math';

import 'package:caneta_plus/dados/local/banco.dart';
import 'package:caneta_plus/dados/repositorios/conta_repositorio.dart';
import 'package:caneta_plus/dados/repositorios/login_social.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Login nativo falso: devolve tokens fixos ou lança [erro].
class _NativoFalso implements LoginNativo {
  Object? erro;
  String? nonceRecebido;
  String? nomeApple;

  @override
  Future<String> idTokenGoogle() async {
    if (erro != null) throw erro!;
    return 'token-google';
  }

  @override
  Future<CredencialApple> credencialApple(String nonceComHash) async {
    nonceRecebido = nonceComHash;
    if (erro != null) throw erro!;
    return CredencialApple(idToken: 'token-apple', nomeCompleto: nomeApple);
  }
}

Map<String, dynamic> _sessao() => {
  'access_token': 'acesso',
  'token_type': 'bearer',
  'expires_in': 3600,
  'refresh_token': 'renovar',
  'user': {
    'id': 'u1',
    'aud': 'authenticated',
    'created_at': '2026-12-01T00:00:00Z',
    'app_metadata': <String, dynamic>{},
    'user_metadata': <String, dynamic>{},
  },
};

void main() {
  group('nonce', () {
    test('hashNonce é o SHA-256 em hexadecimal (vetor do padrão)', () {
      expect(
        hashNonce('abc'),
        'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad',
      );
    });

    test('gerarNonce tem 32 caracteres seguros e muda a cada chamada', () {
      final a = gerarNonce();
      final b = gerarNonce();
      expect(a, hasLength(32));
      expect(a, matches(RegExp(r'^[0-9A-Za-z\-._]+$')));
      expect(a, isNot(b));
    });

    test('gerarNonce com a mesma semente repete (permite teste)', () {
      expect(
        gerarNonce(aleatorio: Random(1)),
        gerarNonce(aleatorio: Random(1)),
      );
    });
  });

  group('traduzirErroConta no login social', () {
    test('falha do login social tem mensagem própria', () {
      expect(
        traduzirErroConta(const FalhaLoginSocial()),
        'Não foi possível entrar. Tente de novo.',
      );
    });
  });

  group('ContaRepositorioSupabase com Google e Apple', () {
    late BancoLocal banco;
    late SupabaseClient cliente;
    late _NativoFalso nativo;
    late List<http.Request> pedidos;
    late int statusToken;

    setUp(() {
      banco = BancoLocal.emMemoria(pacienteAtual: () => 'u1');
      nativo = _NativoFalso();
      pedidos = [];
      statusToken = 200;
      final http = MockClient((pedido) async {
        pedidos.add(pedido);
        if (pedido.url.path.endsWith('/auth/v1/token')) {
          return statusToken == 200
              ? _Json(_sessao())
              : _Json({'error': 'invalid_grant', 'code': 'x'}, 400);
        }
        return _Json(<Object>[], 200);
      });
      cliente = SupabaseClient(
        'http://localhost:9',
        'chave-de-teste',
        httpClient: http,
      );
    });
    tearDown(() async {
      await cliente.dispose();
      await banco.close();
    });

    ContaRepositorioSupabase repo() => ContaRepositorioSupabase(
      cliente,
      banco,
      conectividade: const Stream.empty(),
      loginNativo: nativo,
      gerarNonce: () => 'nonce-bruto',
    );

    Map<String, dynamic> corpoToken() => jsonDecode(
      pedidos.singleWhere((p) => p.url.path.endsWith('/token')).body,
    );

    test('Google: envia o idToken ao Supabase com provider google', () async {
      await repo().entrarComGoogle();
      final token = pedidos.single;
      expect(token.url.queryParameters['grant_type'], 'id_token');
      expect(corpoToken()['provider'], 'google');
      expect(corpoToken()['id_token'], 'token-google');
      expect(cliente.auth.currentUser?.id, 'u1');
    });

    test(
      'Apple: hash do nonce para a Apple, nonce bruto ao Supabase',
      () async {
        await repo().entrarComApple();
        expect(nativo.nonceRecebido, hashNonce('nonce-bruto'));
        expect(corpoToken()['provider'], 'apple');
        expect(corpoToken()['id_token'], 'token-apple');
        expect(corpoToken()['nonce'], 'nonce-bruto');
      },
    );

    test('Apple com nome (1º login) grava em perfis se ainda vazio', () async {
      nativo.nomeApple = 'Ana Souza';
      await repo().entrarComApple();
      final perfil = pedidos.singleWhere(
        (p) => p.url.path.endsWith('/rest/v1/perfis'),
      );
      expect(perfil.method, 'PATCH');
      expect(jsonDecode(perfil.body), {'nome': 'Ana Souza'});
      expect(perfil.url.queryParameters['id'], 'eq.u1');
      expect(perfil.url.queryParameters['nome'], 'eq.');
    });

    test('Apple sem nome não mexe em perfis', () async {
      await repo().entrarComApple();
      expect(pedidos.where((p) => p.url.path.contains('perfis')), isEmpty);
    });

    test('cancelar a janela nativa propaga LoginCancelado sem ir ao '
        'servidor', () async {
      nativo.erro = const LoginCancelado();
      await expectLater(
        repo().entrarComGoogle(),
        throwsA(isA<LoginCancelado>()),
      );
      await expectLater(
        repo().entrarComApple(),
        throwsA(isA<LoginCancelado>()),
      );
      expect(pedidos, isEmpty);
    });

    test('falha do login nativo vira FalhaLoginSocial', () async {
      nativo.erro = StateError('plugin');
      await expectLater(
        repo().entrarComGoogle(),
        throwsA(isA<FalhaLoginSocial>()),
      );
    });

    test('Supabase recusando o token vira FalhaLoginSocial', () async {
      statusToken = 400;
      await expectLater(
        repo().entrarComApple(),
        throwsA(isA<FalhaLoginSocial>()),
      );
    });
  });
}

class _Json extends http.Response {
  _Json(Object corpo, [int status = 200])
    : super(
        jsonEncode(corpo),
        status,
        headers: {'content-type': 'application/json'},
      );
}
