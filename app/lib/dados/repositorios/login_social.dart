import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

// Vêm de `--dart-define-from-file=env/dev.json` (veja app/README.md).
const _googleWebClientId = String.fromEnvironment('GOOGLE_WEB_CLIENT_ID');
const _googleIosClientId = String.fromEnvironment('GOOGLE_IOS_CLIENT_ID');

/// A pessoa fechou a janela de login do Google ou da Apple. Não é erro: a
/// tela não mostra mensagem.
class LoginCancelado implements Exception {
  const LoginCancelado();
}

/// O login com Google ou Apple falhou por outro motivo (configuração,
/// token recusado pelo Supabase, erro do aparelho).
class FalhaLoginSocial implements Exception {
  const FalhaLoginSocial();
}

const _caracteresNonce =
    '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz-._';

/// Nonce bruto de uso único (protege contra reaproveitamento do token).
String gerarNonce({Random? aleatorio, int tamanho = 32}) {
  final r = aleatorio ?? Random.secure();
  return List.generate(
    tamanho,
    (_) => _caracteresNonce[r.nextInt(_caracteresNonce.length)],
  ).join();
}

/// SHA-256 em hexadecimal: a Apple recebe o hash e o coloca no token; o
/// Supabase recebe o nonce bruto, calcula o hash e compara.
String hashNonce(String nonceBruto) =>
    sha256.convert(utf8.encode(nonceBruto)).toString();

class CredencialApple {
  const CredencialApple({required this.idToken, this.nomeCompleto});

  final String idToken;

  /// A Apple só manda o nome no primeiro login (e nunca dentro do token).
  final String? nomeCompleto;
}

/// A janela nativa de cada empresa. Lança [LoginCancelado] quando a pessoa
/// fecha a janela.
abstract class LoginNativo {
  Future<String> idTokenGoogle();

  Future<CredencialApple> credencialApple(String nonceComHash);
}

/// Implementação com os plugins `google_sign_in` e `sign_in_with_apple`.
class LoginNativoPlugins implements LoginNativo {
  Future<void>? _googleIniciado;

  Future<void> _iniciarGoogle() {
    if (_googleWebClientId.isEmpty) {
      throw StateError('GOOGLE_WEB_CLIENT_ID não configurado (app/README.md).');
    }
    return _googleIniciado ??= GoogleSignIn.instance.initialize(
      // iOS precisa do cliente iOS; no Android o cliente vem do pacote + SHA-1.
      clientId: defaultTargetPlatform == TargetPlatform.iOS
          ? _googleIosClientId
          : null,
      // O token sai emitido para o cliente Web, o que o Supabase valida.
      serverClientId: _googleWebClientId,
    );
  }

  @override
  Future<String> idTokenGoogle() async {
    await _iniciarGoogle();
    try {
      final conta = await GoogleSignIn.instance.authenticate();
      final token = conta.authentication.idToken;
      if (token == null) throw StateError('Google não devolveu o idToken.');
      return token;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        throw const LoginCancelado();
      }
      rethrow;
    }
  }

  @override
  Future<CredencialApple> credencialApple(String nonceComHash) async {
    try {
      final c = await SignInWithApple.getAppleIDCredential(
        scopes: [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
        nonce: nonceComHash,
      );
      final token = c.identityToken;
      if (token == null) throw StateError('Apple não devolveu o token.');
      final nome = [
        c.givenName,
        c.familyName,
      ].whereType<String>().where((p) => p.trim().isNotEmpty).join(' ');
      return CredencialApple(
        idToken: token,
        nomeCompleto: nome.isEmpty ? null : nome,
      );
    } on SignInWithAppleAuthorizationException catch (e) {
      if (e.code == AuthorizationErrorCode.canceled) {
        throw const LoginCancelado();
      }
      rethrow;
    }
  }
}
