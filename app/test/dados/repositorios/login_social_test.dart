import 'dart:convert';
import 'dart:math';

import 'package:caneta_plus/dados/local/banco.dart';
import 'package:caneta_plus/dados/repositorios/conta_repositorio.dart';
import 'package:caneta_plus/dados/repositorios/login_social.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Login nativo falso: devolve tokens fixos ou lança [erro].
class _NativoFalso implements LoginNativo {
  Object? erro;
  String? nonceRecebido;
  final noncesGoogle = <String>[];
  String? nomeApple;
  int saidas = 0;
  Object? erroAoSair;
  final noncesAoSair = <String>[];

  @override
  Future<void> sair(String nonceGoogleComHash) async {
    saidas++;
    noncesAoSair.add(nonceGoogleComHash);
    if (erroAoSair != null) throw erroAoSair!;
  }

  @override
  Future<String> idTokenGoogle(String nonceComHash) async {
    noncesGoogle.add(nonceComHash);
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

  group('googleConfigurado', () {
    test('Android precisa só do ID Web', () {
      expect(
        googleConfigurado(TargetPlatform.android, web: 'w', ios: ''),
        isTrue,
      );
      expect(
        googleConfigurado(TargetPlatform.android, web: '', ios: 'i'),
        isFalse,
      );
    });

    test('iOS precisa do ID Web e do ID iOS', () {
      expect(googleConfigurado(TargetPlatform.iOS, web: 'w', ios: 'i'), isTrue);
      expect(googleConfigurado(TargetPlatform.iOS, web: 'w', ios: ''), isFalse);
      expect(googleConfigurado(TargetPlatform.iOS, web: '', ios: 'i'), isFalse);
    });
  });

  group('LoginNativoPlugins.sair', () {
    late List<String> passos;
    late List<String?> nonces;
    Object? erroIniciar;

    setUp(() {
      passos = [];
      nonces = [];
      erroIniciar = null;
    });

    LoginNativoPlugins plugins({required bool configurado}) =>
        LoginNativoPlugins(
          googleAtivo: configurado,
          inicializarGoogle: (nonce) async {
            passos.add('iniciar');
            nonces.add(nonce);
            if (erroIniciar != null) throw erroIniciar!;
          },
          sairDoGoogle: () async => passos.add('sair'),
        );

    test('depois de reabrir o app (sem login nesta abertura), inicia o '
        'Google antes de sair', () async {
      await plugins(configurado: true).sair('hash');
      expect(passos, ['iniciar', 'sair']);
      expect(nonces, ['hash'], reason: 'um login depois usa o mesmo nonce');
    });

    test('iniciar é feito uma vez só por abertura', () async {
      final p = plugins(configurado: true);
      await p.idTokenGoogle('hash').catchError((_) => '');
      await p.sair('hash');
      await p.sair('hash');
      expect(passos.where((x) => x == 'iniciar'), hasLength(1));
    });

    test('Google não configurado: não toca no plugin', () async {
      await plugins(configurado: false).sair('hash');
      expect(passos, isEmpty);
    });

    test('falha ao iniciar não impede sair (melhor esforço)', () async {
      erroIniciar = StateError('plugin');
      await plugins(configurado: true).sair('hash');
      expect(passos, ['iniciar']);
    });
  });

  group('IniciarUmaVez', () {
    test('sucesso roda a ação uma vez só', () async {
      var vezes = 0;
      final iniciar = IniciarUmaVez(() async => vezes++);
      await Future.wait([iniciar(), iniciar()]);
      await iniciar();
      expect(vezes, 1);
    });

    test('falha não fica guardada: o próximo toque tenta de novo', () async {
      var vezes = 0;
      final iniciar = IniciarUmaVez(() async {
        vezes++;
        if (vezes == 1) throw StateError('sem rede');
      });
      await expectLater(iniciar(), throwsStateError);
      await iniciar();
      await iniciar();
      expect(vezes, 2);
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

    Map<String, dynamic> corpoDoToken(int i) => jsonDecode(
      pedidos.where((p) => p.url.path.endsWith('/token')).elementAt(i).body,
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

    test('Google: o nonce do Supabase tem o hash dado ao Google, o mesmo '
        'durante todo o processo', () async {
      var geracoes = 0;
      final conta = ContaRepositorioSupabase(
        cliente,
        banco,
        conectividade: const Stream.empty(),
        loginNativo: nativo,
        gerarNonce: () => 'nonce-${geracoes++}',
      );
      await conta.entrarComGoogle();
      await conta.entrarComGoogle();
      expect(nativo.noncesGoogle, hasLength(2));
      expect(nativo.noncesGoogle.toSet(), hasLength(1));
      for (final i in [0, 1]) {
        final bruto = corpoDoToken(i)['nonce'] as String;
        expect(hashNonce(bruto), nativo.noncesGoogle.first);
      }
    });

    test('sair também sai do Google, com o mesmo nonce do login', () async {
      final conta = repo();
      await conta.entrarComGoogle();
      await conta.sair();
      expect(nativo.saidas, 1);
      expect(nativo.noncesAoSair.single, nativo.noncesGoogle.single);
      expect(nativo.noncesAoSair.single, hashNonce('nonce-bruto'));
    });

    test('falha ao sair do Google não impede sair da conta', () async {
      await banco.salvarPeso(
        id: BancoLocal.novoId(),
        medidoEm: DateTime(2026, 11, 30),
        pesoKg: 80,
      );
      nativo.erroAoSair = StateError('plugin');
      await repo().sair();
      expect(nativo.saidas, 1);
      expect(await banco.contarFila(), 0);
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
