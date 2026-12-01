import 'package:caneta_plus/dados/repositorios/conteudo_repositorio.dart';

/// Servidor falso: devolve as linhas dadas ou lança [erro] (sem conexão).
class ConteudoRemotoFalso implements ConteudoRemoto {
  List<Map<String, Object?>> sinais = const [];
  List<Map<String, Object?>> parametrosServidor = const [];
  Object? erro;
  var chamadas = 0;

  @override
  Future<List<Map<String, Object?>>> sinaisAlarme() async {
    chamadas++;
    if (erro != null) throw erro!;
    return sinais;
  }

  @override
  Future<List<Map<String, Object?>>> parametros() async {
    chamadas++;
    if (erro != null) throw erro!;
    return parametrosServidor;
  }
}
