import 'package:caneta_plus/notificacoes/lembretes.dart';
import 'package:timezone/timezone.dart' as tz;

class LembreteAgendado {
  const LembreteAgendado(
    this.id,
    this.titulo,
    this.corpo,
    this.quando, {
    this.repetirDiariamente = false,
  });

  final int id;
  final String titulo;
  final String? corpo;
  final tz.TZDateTime quando;
  final bool repetirDiariamente;
}

/// Plugin falso: registra cada chamada e mantém os lembretes ativos por id.
class PluginFalso implements PluginNotificacoes {
  final chamadas = <String>[];
  final ativos = <int, LembreteAgendado>{};
  bool permitir = true;
  Object? erro;

  List<LembreteAgendado> _comTitulo(String titulo) =>
      ativos.values.where((l) => l.titulo == titulo).toList()
        ..sort((a, b) => a.quando.compareTo(b.quando));

  /// Lembretes "Hora da sua aplicação", em ordem de horário.
  List<LembreteAgendado> get aplicacoes =>
      _comTitulo(TextosLembrete.aplicacaoTitulo);

  /// Lembretes de atraso, em ordem de horário.
  List<LembreteAgendado> get atrasos => _comTitulo(TextosLembrete.atrasoTitulo);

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
    bool repetirDiariamente = false,
  }) async {
    if (erro != null) throw erro!;
    chamadas.add('agendar:$id');
    ativos[id] = LembreteAgendado(
      id,
      titulo,
      corpo,
      quando,
      repetirDiariamente: repetirDiariamente,
    );
  }

  @override
  Future<void> mostrarTeste() async => chamadas.add('mostrarTeste');

  @override
  Future<bool?> pedirHorarioExato() async => true;

  @override
  Future<bool> pedirPermissao() async {
    chamadas.add('pedirPermissao');
    return permitir;
  }
}
