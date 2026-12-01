import 'dart:async';
import 'dart:developer' as dev;

import 'package:caneta_plus/dados/providers.dart';
import 'package:caneta_plus/dados/repositorios/conta_repositorio.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Mudanças de conexão (as mesmas que disparam a sincronização; testes
/// injetam um stream).
final conectividadeProvider = Provider<Stream<List<ConnectivityResult>>>(
  (ref) => Connectivity().onConnectivityChanged,
);

/// Conexão no momento (o stream acima só avisa mudanças).
final verificarConexaoProvider =
    Provider<Future<List<ConnectivityResult>> Function()>(
      (ref) => Connectivity().checkConnectivity,
    );

bool _semConexao(List<ConnectivityResult> r) =>
    r.every((c) => c == ConnectivityResult.none);

/// true quando o aparelho está sem nenhuma conexão. Ouve as mudanças antes
/// de verificar o estado atual: uma mudança vale mais que a verificação
/// (que pode responder depois dela), e uma verificação que falha não
/// interrompe o que vem das mudanças.
final semConexaoProvider = StreamProvider<bool>((ref) {
  final saida = StreamController<bool>();
  var houveMudanca = false;
  void emitir(List<ConnectivityResult> r) {
    if (!saida.isClosed) saida.add(_semConexao(r));
  }

  final assinatura = ref.watch(conectividadeProvider).listen(
    (r) {
      houveMudanca = true;
      emitir(r);
    },
    onError: (Object e) => dev.log('Conexão: ${e.runtimeType}', name: 'caneta'),
  );
  ref.watch(verificarConexaoProvider)().then(
    (r) {
      if (!houveMudanca) emitir(r);
    },
    onError: (Object e) =>
        dev.log('Conexão não verificada: ${e.runtimeType}', name: 'caneta'),
  );
  ref.onDispose(() {
    assinatura.cancel();
    saida.close();
  });
  return saida.stream;
});

/// Registros do paciente logado que ainda esperam envio.
final pendentesDeEnvioProvider = StreamProvider<int>((ref) {
  final id = ref.watch(pacienteIdAtualProvider);
  if (id == null) return Stream.value(0);
  return ref.watch(bancoLocalProvider).observarContagemFila(paciente: id);
});

/// Mostrar "Sem conexão — seus registros serão enviados depois": só com
/// fila pendente e sem conexão. Na dúvida (carregando, erro), não mostra.
final avisoSemConexaoProvider = Provider<bool>((ref) {
  final pendentes = ref.watch(pendentesDeEnvioProvider).value ?? 0;
  final semConexao = ref.watch(semConexaoProvider).value ?? false;
  return pendentes > 0 && semConexao;
});
