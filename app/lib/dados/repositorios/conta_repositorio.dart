import 'dart:async';
import 'dart:io';

import 'package:caneta_plus/dados/local/banco.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Situação da conta no aparelho.
///
/// `pronto` quando existem linhas em `pacientes`, `tratamentos` (ativo) e
/// `preferencias`; logado sem isso, o onboarding ainda está pendente.
enum EstadoConta { deslogado, onboardingPendente, pronto }

abstract class ContaRepositorio {
  /// Estado atual e cada mudança (login, logout, fim do onboarding).
  Stream<EstadoConta> estado();

  Future<void> criarConta({
    required String nome,
    required String email,
    required String senha,
  });

  Future<void> entrar(String email, String senha);

  /// Encerra a sessão e apaga os dados locais do paciente.
  Future<void> sair();

  Future<void> redefinirSenha(String email);
}

const _msgPadrao = 'Não foi possível concluir. Tente de novo.';

/// Mensagem em português para qualquer erro de conta. Nunca expõe texto
/// técnico nem dado do usuário.
String traduzirErroConta(Object erro) {
  if (erro is SocketException || erro is AuthRetryableFetchException) {
    return 'Sem conexão. Tente de novo quando estiver online.';
  }
  if (erro is AuthException) {
    final codigo = erro.code ?? '';
    final texto = erro.message.toLowerCase();
    if (codigo == 'invalid_credentials' ||
        texto.contains('invalid login credentials')) {
      return 'E-mail ou senha incorretos.';
    }
    if (codigo == 'user_already_exists' ||
        codigo == 'email_exists' ||
        texto.contains('already registered')) {
      return 'Já existe uma conta com este e-mail.';
    }
  }
  return _msgPadrao;
}

class ContaRepositorioSupabase implements ContaRepositorio {
  ContaRepositorioSupabase(this._cliente, this._banco);

  final SupabaseClient _cliente;
  final BancoLocal _banco;
  final _reavaliar = StreamController<void>.broadcast();

  GoTrueClient get _auth => _cliente.auth;

  /// Pede para recalcular o estado (ex.: ao concluir o onboarding).
  void reavaliar() => _reavaliar.add(null);

  @override
  Stream<EstadoConta> estado() {
    late final StreamController<EstadoConta> saida;
    final assinaturas = <StreamSubscription<void>>[];

    Future<void> emitir() async {
      try {
        final estado = await _avaliar();
        if (!saida.isClosed) saida.add(estado);
      } catch (_) {
        // Sem como saber (ex.: offline): mantém o último estado emitido.
      }
    }

    saida = StreamController<EstadoConta>(
      onListen: () {
        assinaturas
          ..add(_auth.onAuthStateChange.listen((_) => emitir()))
          ..add(_reavaliar.stream.listen((_) => emitir()));
        emitir();
      },
      onCancel: () async {
        for (final a in assinaturas) {
          await a.cancel();
        }
      },
    );
    return saida.stream;
  }

  Future<EstadoConta> _avaliar() async {
    final usuario = _auth.currentUser;
    if (usuario == null) return EstadoConta.deslogado;
    final id = usuario.id;
    final resultados = await Future.wait([
      _cliente.from('pacientes').select('id').eq('id', id).limit(1),
      _cliente
          .from('tratamentos')
          .select('id')
          .eq('paciente_id', id)
          .eq('ativo', true)
          .limit(1),
      _cliente
          .from('preferencias')
          .select('paciente_id')
          .eq('paciente_id', id)
          .limit(1),
    ]);
    return resultados.every((r) => r.isNotEmpty)
        ? EstadoConta.pronto
        : EstadoConta.onboardingPendente;
  }

  @override
  Future<void> criarConta({
    required String nome,
    required String email,
    required String senha,
  }) async {
    await _auth.signUp(
      email: email,
      password: senha,
      data: {'papel': 'paciente', 'nome': nome},
    );
  }

  @override
  Future<void> entrar(String email, String senha) async {
    await _auth.signInWithPassword(email: email, password: senha);
  }

  @override
  Future<void> sair() async {
    try {
      await _auth.signOut();
    } finally {
      await _banco.limparTudo();
    }
  }

  @override
  Future<void> redefinirSenha(String email) =>
      _auth.resetPasswordForEmail(email);
}

/// Preenchido em `main` com [ContaRepositorioSupabase]; testes usam um falso.
final contaRepositorioProvider = Provider<ContaRepositorio>(
  (ref) => throw UnimplementedError('contaRepositorioProvider não configurado'),
);

/// `null` enquanto o estado ainda é desconhecido (carregando).
final estadoContaProvider = StreamProvider<EstadoConta>(
  (ref) => ref.watch(contaRepositorioProvider).estado(),
);

/// Passo salvo do onboarding. Até existir o onboarding (Task 6), sempre 1.
final passoOnboardingProvider = Provider<int>((ref) => 1);
