import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

// Vêm de `--dart-define-from-file=env/dev.json` (veja app/README.md).
const _googleWebClientId = String.fromEnvironment('GOOGLE_WEB_CLIENT_ID');
const _googleIosClientId = String.fromEnvironment('GOOGLE_IOS_CLIENT_ID');

/// Google só aparece com a configuração completa: o ID Web sempre e, no
/// iOS, também o ID iOS (sem ele, e sem o esquema de URL do
/// `Google.xcconfig`, o SDK do Google derruba o app).
bool googleConfigurado(
  TargetPlatform plataforma, {
  required String web,
  required String ios,
}) {
  if (web.isEmpty) return false;
  return plataforma != TargetPlatform.iOS || ios.isNotEmpty;
}

/// Se o botão "Continuar com o Google" aparece (testes trocam o valor).
final googleConfiguradoProvider = Provider<bool>(
  (ref) => googleConfigurado(
    defaultTargetPlatform,
    web: _googleWebClientId,
    ios: _googleIosClientId,
  ),
);

/// Roda [acao] uma única vez com sucesso. Se falhar, não guarda a falha:
/// a próxima chamada tenta de novo. Chamadas simultâneas esperam a mesma.
class IniciarUmaVez {
  IniciarUmaVez(this._acao);

  final Future<void> Function() _acao;
  Future<void>? _execucao;

  Future<void> call() {
    final execucao = _execucao ??= Future.sync(_acao);
    return execucao.catchError((Object erro, StackTrace pilha) {
      if (identical(_execucao, execucao)) _execucao = null;
      Error.throwWithStackTrace(erro, pilha);
    });
  }
}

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
  /// [nonceComHash] vai para o Google, que o coloca no token. O
  /// `google_sign_in` só aceita o nonce na inicialização (uma vez por
  /// processo), então quem chama deve mandar sempre o mesmo.
  Future<String> idTokenGoogle(String nonceComHash);

  Future<CredencialApple> credencialApple(String nonceComHash);

  /// Sai da conta do Google no aparelho (melhor esforço). Recebe o mesmo
  /// nonce de [idTokenGoogle]: se o Google ainda não foi iniciado nesta
  /// abertura, é iniciado com ele, e um login depois continua válido.
  Future<void> sair(String nonceGoogleComHash);
}

/// Implementação com os plugins `google_sign_in` e `sign_in_with_apple`.
/// Os parâmetros existem para os testes; em `main` valem os padrões.
class LoginNativoPlugins implements LoginNativo {
  LoginNativoPlugins({
    bool? googleAtivo,
    Future<void> Function(String? nonce)? inicializarGoogle,
    Future<void> Function()? sairDoGoogle,
  }) : _googleAtivo =
           googleAtivo ??
           googleConfigurado(
             defaultTargetPlatform,
             web: _googleWebClientId,
             ios: _googleIosClientId,
           ),
       _inicializarPlugin = inicializarGoogle ?? _inicializarGoogle,
       _sairDoGoogle = sairDoGoogle ?? GoogleSignIn.instance.signOut;

  final bool _googleAtivo;
  final Future<void> Function(String? nonce) _inicializarPlugin;
  final Future<void> Function() _sairDoGoogle;
  late final _iniciarGoogle = IniciarUmaVez(() {
    if (!_googleAtivo) {
      throw StateError('Login com Google não configurado (app/README.md).');
    }
    return _inicializarPlugin(_nonceGoogle);
  });
  String? _nonceGoogle;

  static Future<void> _inicializarGoogle(String? nonce) {
    final ios = defaultTargetPlatform == TargetPlatform.iOS;
    return GoogleSignIn.instance.initialize(
      // iOS precisa do cliente iOS; no Android o cliente vem do pacote + SHA-1.
      // Nunca '' (o SDK trataria como um ID): null quando não se aplica.
      clientId: ios ? _googleIosClientId : null,
      // O token sai emitido para o cliente Web, o que o Supabase valida.
      serverClientId: _googleWebClientId,
      nonce: nonce,
    );
  }

  /// Depois de reabrir o app o plugin ainda não foi iniciado; sem iniciar,
  /// o `signOut` do Google falharia. Nunca lança.
  @override
  Future<void> sair(String nonceGoogleComHash) async {
    if (!_googleAtivo) return;
    _nonceGoogle ??= nonceGoogleComHash;
    try {
      await _iniciarGoogle();
      await _sairDoGoogle();
    } catch (_) {
      // Sair do Google é só conveniência; nunca impede sair da conta.
    }
  }

  @override
  Future<String> idTokenGoogle(String nonceComHash) async {
    _nonceGoogle ??= nonceComHash;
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
