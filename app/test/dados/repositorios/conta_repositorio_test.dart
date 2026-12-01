import 'dart:io';

import 'package:caneta_plus/dados/local/banco.dart';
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

  group('sair e pendências de envio', () {
    late BancoLocal banco;
    late SupabaseClient cliente;

    setUp(() async {
      banco = BancoLocal.emMemoria(pacienteAtual: () => 'u1');
      // Sem sessão: signOut não vai à rede.
      cliente = SupabaseClient('http://localhost:9', 'chave-de-teste');
      await banco.salvarPeso(
        id: BancoLocal.novoId(),
        medidoEm: DateTime(2026, 11, 30),
        pesoKg: 80,
      );
    });
    tearDown(() async {
      await cliente.dispose();
      await banco.close();
    });

    ContaRepositorioSupabase criar(Future<void> Function() sincronizar) =>
        ContaRepositorioSupabase(
          cliente,
          banco,
          conectividade: const Stream.empty(),
          sincronizar: sincronizar,
        );

    test('pendentesDeEnvio tenta enviar e devolve o que sobrou', () async {
      var tentativas = 0;
      final conta = criar(() async => tentativas++);
      expect(await conta.pendentesDeEnvio(), 1);
      expect(tentativas, 1);
    });

    test('sair tenta sincronizar antes de apagar os dados locais', () async {
      int? naFilaDuranteSync;
      final conta = criar(() async {
        naFilaDuranteSync = await banco.contarFila();
      });
      await conta.sair();
      expect(naFilaDuranteSync, 1);
      expect(await banco.contarFila(), 0);
    });

    test('falha ao sincronizar não impede sair', () async {
      final conta = criar(() async => throw Exception('offline'));
      await conta.sair();
      expect(await banco.contarFila(), 0);
      expect(await banco.select(banco.pesos).get(), isEmpty);
    });
  });
}
