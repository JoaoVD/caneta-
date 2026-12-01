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

/// true quando o aparelho está sem nenhuma conexão.
final semConexaoProvider = StreamProvider<bool>((ref) async* {
  final mudancas = ref.watch(conectividadeProvider);
  yield _semConexao(await ref.watch(verificarConexaoProvider)());
  yield* mudancas.map(_semConexao);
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
