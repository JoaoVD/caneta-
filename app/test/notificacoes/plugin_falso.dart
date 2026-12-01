import 'package:caneta_plus/notificacoes/lembretes.dart';
import 'package:timezone/timezone.dart' as tz;

class LembreteAgendado {
  const LembreteAgendado(this.titulo, this.corpo, this.quando, this.repetir);

  final String titulo;
  final String? corpo;
  final tz.TZDateTime quando;
  final Repeticao repetir;
}

/// Plugin falso: registra cada chamada e mantém os lembretes ativos por id.
class PluginFalso implements PluginNotificacoes {
  final chamadas = <String>[];
  final ativos = <int, LembreteAgendado>{};
  bool permitir = true;
  Object? erro;

  @override
  Future<void> cancelarTodos() async {
    chamadas.add('cancelarTodos');
    ativos.clear();
  }

  @override
  Future<void> agendar(
    int id,
    String titulo,
    String? corpo,
    tz.TZDateTime quando, {
    Repeticao repetir = Repeticao.nenhuma,
  }) async {
    if (erro != null) throw erro!;
    chamadas.add('agendar:$id');
    ativos[id] = LembreteAgendado(titulo, corpo, quando, repetir);
  }

  @override
  Future<bool> pedirPermissao() async {
    chamadas.add('pedirPermissao');
    return permitir;
  }
}
