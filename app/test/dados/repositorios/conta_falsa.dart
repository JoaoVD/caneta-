import 'dart:async';

import 'package:caneta_plus/dados/repositorios/conta_repositorio.dart';

/// Repositório falso: guarda as chamadas e permite simular erros e estados.
class ContaFalsa implements ContaRepositorio {
  ContaFalsa([EstadoConta? inicial]) {
    if (inicial != null) _controle.add(inicial);
  }

  final _controle = StreamController<EstadoConta>.broadcast();
  final _falha = StreamController<bool>.broadcast();
  final chamadas = <String>[];
  Object? erro;

  void emitir(EstadoConta e) => _controle.add(e);

  void emitirFalha(bool v) => _falha.add(v);

  @override
  void reavaliar() => chamadas.add('reavaliar');

  @override
  Stream<bool> falhaAoCarregar() => _falha.stream;

  @override
  Stream<EstadoConta> estado() => _controle.stream;

  Future<void> _executar(String chamada) async {
    chamadas.add(chamada);
    if (erro != null) throw erro!;
  }

  /// Resultado de [criarConta] (padrão: já entrou).
  CriacaoConta criacao = CriacaoConta.entrou;

  @override
  Future<CriacaoConta> criarConta({
    required String nome,
    required String email,
    required String senha,
  }) async {
    await _executar('criarConta:$nome:$email:$senha');
    return criacao;
  }

  @override
  Future<void> entrar(String email, String senha) =>
      _executar('entrar:$email:$senha');

  int pendentes = 0;

  @override
  Future<int> pendentesDeEnvio() async => pendentes;

  @override
  Future<void> sair() => _executar('sair');

  @override
  Future<void> redefinirSenha(String email) =>
      _executar('redefinirSenha:$email');

  @override
  Future<void> entrarComGoogle() => _executar('entrarComGoogle');

  @override
  Future<void> entrarComApple() => _executar('entrarComApple');
}
