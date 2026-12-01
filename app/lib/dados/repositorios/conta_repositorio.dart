import 'dart:async';
import 'dart:io';

import 'package:caneta_plus/dados/local/banco.dart';
import 'package:caneta_plus/dados/providers.dart';
import 'package:caneta_plus/dados/repositorios/avaliador_conta.dart';
import 'package:caneta_plus/dados/repositorios/login_social.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Situação da conta no aparelho.
///
/// `pronto` quando existem linhas em `pacientes`, `tratamentos` (ativo, ou
/// seja, sem `encerrado_em`) e `preferencias`; logado sem isso, o onboarding
/// ainda está pendente.
enum EstadoConta { deslogado, onboardingPendente, pronto }

/// Resultado de [ContaRepositorio.criarConta].
enum CriacaoConta {
  /// A conta foi criada e a sessão já começou.
  entrou,

  /// A conta foi criada, mas o Supabase pede confirmação do e-mail antes de
  /// entrar (sem sessão).
  confirmarEmail,
}

abstract class ContaRepositorio {
  /// Estado atual e cada mudança (login, logout, fim do onboarding).
  Stream<EstadoConta> estado();

  Future<CriacaoConta> criarConta({
    required String nome,
    required String email,
    required String senha,
  });

  Future<void> entrar(String email, String senha);

  /// Encerra a sessão e apaga os dados locais do paciente.
  Future<void> sair();

  Future<void> redefinirSenha(String email);

  /// Login nativo do Google + `signInWithIdToken`. Lança [LoginCancelado]
  /// se a pessoa fechar a janela; outras falhas viram [FalhaLoginSocial].
  Future<void> entrarComGoogle();

  /// Login nativo da Apple (só iOS) + `signInWithIdToken` com nonce.
  /// Mesmos erros de [entrarComGoogle].
  Future<void> entrarComApple();

  /// Recalcula o estado (ex.: "Tentar de novo" ou fim do onboarding).
  void reavaliar() {}

  /// true quando o estado não pôde ser carregado e não há cache.
  Stream<bool> falhaAoCarregar() => const Stream.empty();

  /// Tenta enviar o que está na fila e devolve quantos registros ainda não
  /// chegaram ao servidor (a tela pode avisar antes de sair da conta).
  Future<int> pendentesDeEnvio() async => 0;
}

const _msgPadrao = 'Não foi possível concluir. Tente de novo.';

/// Mensagem em português para qualquer erro de conta. Nunca expõe texto
/// técnico nem dado do usuário.
String traduzirErroConta(Object erro) {
  if (erro is FalhaLoginSocial) {
    return 'Não foi possível entrar. Tente de novo.';
  }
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

/// Consulta ao Supabase: `pronto` quando há linhas em `pacientes`,
/// `tratamentos` (sem `encerrado_em`) e `preferencias`.
class FonteContaSupabase implements FonteConta {
  FonteContaSupabase(this._cliente, this._cache);

  final SupabaseClient _cliente;
  final CacheEstadoConta _cache;

  @override
  String? usuarioAtual() => _cliente.auth.currentUser?.id;

  @override
  Future<EstadoConta> consultar(String id) async {
    final resultados = await Future.wait([
      _cliente.from('pacientes').select('id').eq('id', id).limit(1),
      _cliente
          .from('tratamentos')
          .select('id')
          .eq('paciente_id', id)
          .isFilter('encerrado_em', null)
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
  Future<EstadoConta?> lerCache(String id) => _cache.ler(id);

  @override
  Future<void> gravarCache(String id, EstadoConta estado) =>
      _cache.gravar(id, estado);
}

class ContaRepositorioSupabase implements ContaRepositorio {
  ContaRepositorioSupabase(
    this._cliente,
    this._banco, {
    Stream<List<ConnectivityResult>>? conectividade,
    this._sincronizar,
    LoginNativo? loginNativo,
    String Function()? gerarNonce,
  }) : _conectividade = conectividade ?? Connectivity().onConnectivityChanged,
       _loginNativo = loginNativo ?? LoginNativoPlugins(),
       _gerarNonce = gerarNonce ?? _nonceSeguro {
    _avaliador = AvaliadorConta(
      FonteContaSupabase(_cliente, CacheEstadoConta(_banco)),
    );
  }

  final SupabaseClient _cliente;
  final BancoLocal _banco;
  final Stream<List<ConnectivityResult>> _conectividade;

  /// Uma rodada de sincronização (em `main`: o `Sincronizador` do app).
  final Future<void> Function()? _sincronizar;
  late final AvaliadorConta _avaliador;
  final LoginNativo _loginNativo;
  final String Function() _gerarNonce;

  static String _nonceSeguro() => gerarNonce();

  /// Nonce do Google: um por processo, porque o `google_sign_in` só o
  /// recebe na inicialização.
  late final String _nonceGoogle = _gerarNonce();

  GoTrueClient get _auth => _cliente.auth;

  /// Pede para recalcular o estado (ex.: ao concluir o onboarding).
  @override
  void reavaliar() => unawaited(_avaliador.avaliar());

  @override
  Stream<bool> falhaAoCarregar() => _avaliador.falhou;

  @override
  Stream<EstadoConta> estado() {
    late final StreamController<EstadoConta> saida;
    StreamSubscription<EstadoConta>? assinatura;
    saida = StreamController<EstadoConta>(
      onListen: () {
        assinatura = _avaliador.estados.listen(saida.add);
        _avaliador.iniciar(
          mudancasAuth: _auth.onAuthStateChange,
          conectividade: _conectividade,
        );
      },
      onCancel: () => assinatura?.cancel(),
    );
    return saida.stream;
  }

  @override
  Future<CriacaoConta> criarConta({
    required String nome,
    required String email,
    required String senha,
  }) async {
    final resposta = await _auth.signUp(
      email: email,
      password: senha,
      data: {'papel': 'paciente', 'nome': nome},
    );
    return resposta.session == null
        ? CriacaoConta.confirmarEmail
        : CriacaoConta.entrou;
  }

  @override
  Future<void> entrar(String email, String senha) async {
    await _auth.signInWithPassword(email: email, password: senha);
  }

  @override
  Future<void> entrarComGoogle() => _social(() async {
    final idToken = await _loginNativo.idTokenGoogle(hashNonce(_nonceGoogle));
    await _auth.signInWithIdToken(
      provider: OAuthProvider.google,
      idToken: idToken,
      nonce: _nonceGoogle,
    );
  });

  @override
  Future<void> entrarComApple() => _social(() async {
    final nonce = _gerarNonce();
    final credencial = await _loginNativo.credencialApple(hashNonce(nonce));
    final resposta = await _auth.signInWithIdToken(
      provider: OAuthProvider.apple,
      idToken: credencial.idToken,
      nonce: nonce,
    );
    final nome = credencial.nomeCompleto;
    final id = resposta.user?.id;
    if (nome != null && id != null) await _gravarNomeSeVazio(id, nome);
  });

  /// A Apple só manda o nome no primeiro login e fora do token, então o
  /// gatilho do banco cria o perfil com nome vazio; preenche aqui. Nunca
  /// sobrescreve um nome já salvo e nunca impede o login.
  Future<void> _gravarNomeSeVazio(String id, String nome) async {
    try {
      await _cliente
          .from('perfis')
          .update({'nome': nome})
          .eq('id', id)
          .eq('nome', '');
    } catch (_) {
      // Sem nome a saudação fica neutra; a pessoa já entrou.
    }
  }

  /// Cancelamento e falta de conexão passam como estão; o resto vira
  /// [FalhaLoginSocial] (sem texto técnico na tela).
  Future<void> _social(Future<void> Function() acao) async {
    try {
      await acao();
    } on LoginCancelado {
      rethrow;
    } on SocketException {
      rethrow;
    } on AuthRetryableFetchException {
      rethrow;
    } catch (_) {
      throw const FalhaLoginSocial();
    }
  }

  @override
  Future<int> pendentesDeEnvio() async {
    try {
      await _sincronizar?.call();
    } catch (_) {
      // Sem conexão: o que sobrou continua na fila e é contado abaixo.
    }
    return _banco.contarFila(paciente: _auth.currentUser?.id);
  }

  /// Tenta enviar o que falta antes de apagar tudo; o que não chegar ao
  /// servidor se perde (use [pendentesDeEnvio] antes para avisar).
  @override
  Future<void> sair() async {
    try {
      await pendentesDeEnvio();
    } catch (_) {
      // Sair nunca depende do envio.
    }
    try {
      await _auth.signOut();
    } finally {
      try {
        await _loginNativo.sair(hashNonce(_nonceGoogle));
      } catch (_) {
        // Sair do Google é só conveniência; nunca impede sair da conta.
      }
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

/// true enquanto o estado não carregou e a consulta falhou sem cache.
final falhaCarregamentoProvider = StreamProvider<bool>(
  (ref) => ref.watch(contaRepositorioProvider).falhaAoCarregar(),
);

/// Id do paciente logado, recalculado a cada mudança de conta (login, saída,
/// troca). Providers com dados de um paciente dependem deste, e não de
/// [usuarioAtualProvider] (uma função que nunca muda), para não mostrar dados
/// da conta anterior.
final pacienteIdAtualProvider = Provider<String?>((ref) {
  ref.watch(estadoContaProvider);
  return ref.watch(usuarioAtualProvider)();
});
