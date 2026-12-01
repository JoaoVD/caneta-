import 'dart:io';

import 'package:caneta_plus/dados/repositorios/conta_repositorio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  group('traduzirErroConta', () {
    test('credenciais inválidas', () {
      for (final e in [
        const AuthException('Invalid login credentials', statusCode: '400'),
        const AuthApiException(
          'x',
          statusCode: '400',
          code: 'invalid_credentials',
        ),
      ]) {
        expect(traduzirErroConta(e), 'E-mail ou senha incorretos.');
      }
    });

    test('e-mail já usado', () {
      for (final e in [
        const AuthException('User already registered', statusCode: '422'),
        const AuthApiException(
          'x',
          statusCode: '422',
          code: 'user_already_exists',
        ),
        const AuthApiException('x', statusCode: '422', code: 'email_exists'),
      ]) {
        expect(traduzirErroConta(e), 'Já existe uma conta com este e-mail.');
      }
    });

    test('sem internet', () {
      for (final e in [
        const SocketException('x'),
        AuthRetryableFetchException(message: 'x'),
      ]) {
        expect(
          traduzirErroConta(e),
          'Sem conexão. Tente de novo quando estiver online.',
        );
      }
    });

    test('qualquer outro erro vira a mensagem padrão, sem texto técnico', () {
      for (final e in [
        const AuthException('JWT expired: segredo'),
        StateError('boom'),
        Exception('x'),
      ]) {
        expect(
          traduzirErroConta(e),
          'Não foi possível concluir. Tente de novo.',
        );
      }
    });
  });
}
