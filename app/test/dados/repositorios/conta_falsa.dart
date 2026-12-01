import 'dart:async';

import 'package:caneta_plus/dados/repositorios/conta_repositorio.dart';

/// Repositório falso: guarda as chamadas e permite simular erros e estados.
class ContaFalsa implements ContaRepositorio {
  ContaFalsa([EstadoConta? inicial]) {
    if (inicial != null) _controle.add(inicial);
  }

  final _controle = StreamController<EstadoConta>.broadcast();
  final chamadas = <String>[];
  Object? erro;

  void emitir(EstadoConta e) => _controle.add(e);

  @override
  Stream<EstadoConta> estado() => _controle.stream;

  Future<void> _executar(String chamada) async {
    chamadas.add(chamada);
    if (erro != null) throw erro!;
  }

  @override
  Future<void> criarConta({
    required String nome,
    required String email,
    required String senha,
  }) => _executar('criarConta:$nome:$email:$senha');

  @override
  Future<void> entrar(String email, String senha) =>
      _executar('entrar:$email:$senha');

  @override
  Future<void> sair() => _executar('sair');

  @override
  Future<void> redefinirSenha(String email) =>
      _executar('redefinirSenha:$email');
}
