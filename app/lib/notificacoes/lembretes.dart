import 'package:timezone/timezone.dart' as tz;

import '../dominio/adesao.dart';
import '../dominio/modelos.dart';
import '../dominio/proxima_aplicacao.dart';

/// Repetição de um lembrete agendado.
enum Repeticao { nenhuma, diaria, semanal }

/// O que o app usa do plugin de notificações (testes usam um falso).
abstract class PluginNotificacoes {
  /// Cancela todos os lembretes do app.
  Future<void> cancelarTodos();

  /// Agenda [id] em [quando]; com [repetir], repete no mesmo horário todo dia
  /// ou no mesmo dia da semana.
  Future<void> agendar(
    int id,
    String titulo,
    String? corpo,
    tz.TZDateTime quando, {
    Repeticao repetir = Repeticao.nenhuma,
  });

  /// Pede permissão para notificar (Android 13+ e iOS). Negar não impede o
  /// uso do app.
  Future<bool> pedirPermissao();
}

abstract final class IdsLembrete {
  static const aplicacao = 1;
  static const atraso = 2;
  static const retornoAntes = 3;
  static const retornoNoDia = 4;
}

abstract final class TextosLembrete {
  static const aplicacaoTitulo = 'Hora da sua aplicação';
  static const aplicacaoCorpo = 'Registre no Caneta+ quando aplicar.';
  static const retornoEmDoisDias = 'Consulta de retorno em 2 dias';
  static const retornoHoje = 'Consulta de retorno hoje';
}

/// Lembrete de atraso: 2h depois do horário, se não houver registro.
const atrasoLembrete = Duration(hours: 2);

/// Hora dos lembretes de retorno.
const horaRetorno = 9;

/// Agenda os lembretes locais no fuso do aparelho.
class Lembretes {
  Lembretes(this._plugin, {required this._fuso, this._agora = DateTime.now});

  final PluginNotificacoes _plugin;
  final Future<tz.Location> Function() _fuso;
  final DateTime Function() _agora;

  Future<void> cancelarTodos() => _plugin.cancelarTodos();

  /// Pede permissão para notificar; negar não impede o uso do app.
  Future<bool> pedirPermissao() => _plugin.pedirPermissao();

  /// Cancela **todos** os lembretes e agenda de novo: aplicação (semanal no
  /// dia e horário; diária todo dia), atraso 2h depois da próxima aplicação
  /// ainda sem registro e, com [proximoRetorno], 2 dias antes e no dia às 9h.
  Future<void> reagendar(
    Tratamento t, {
    DateTime? ultimaAplicacao,
    DateTime? proximoRetorno,
  }) async {
    final fuso = await _fuso();
    final agora = tz.TZDateTime.from(_agora(), fuso);
    // O domínio trabalha com o relógio de parede do fuso.
    final parede = _relogioDeParede(agora);
    tz.TZDateTime noFuso(DateTime d) =>
        tz.TZDateTime(fuso, d.year, d.month, d.day, d.hour, d.minute);

    await _plugin.cancelarTodos();

    final semanal = t.frequencia == Frequencia.semanal;
    final base = t.inicio.isAfter(parede) ? t.inicio : parede;
    final proximaPrevista = aplicacoesPrevistas(
      t,
      desde: parede,
      ate: DateTime(base.year, base.month, base.day + 8),
    ).firstWhere((p) => p.isAfter(parede));
    await _plugin.agendar(
      IdsLembrete.aplicacao,
      TextosLembrete.aplicacaoTitulo,
      TextosLembrete.aplicacaoCorpo,
      noFuso(proximaPrevista),
      repetir: semanal ? Repeticao.semanal : Repeticao.diaria,
    );

    var alvo = proximaAplicacao(
      t,
      agora: parede,
      ultimaAplicacao: ultimaAplicacao == null
          ? null
          : _relogioDeParede(tz.TZDateTime.from(ultimaAplicacao, fuso)),
    );
    while (!noFuso(alvo).add(atrasoLembrete).isAfter(agora)) {
      alvo = DateTime(
        alvo.year,
        alvo.month,
        alvo.day + (semanal ? 7 : 1),
        alvo.hour,
        alvo.minute,
      );
    }
    await _plugin.agendar(
      IdsLembrete.atraso,
      TextosLembrete.aplicacaoTitulo,
      TextosLembrete.aplicacaoCorpo,
      noFuso(alvo).add(atrasoLembrete),
    );

    if (proximoRetorno == null) return;
    final r = proximoRetorno;
    final retornos = {
      IdsLembrete.retornoAntes: (
        TextosLembrete.retornoEmDoisDias,
        tz.TZDateTime(fuso, r.year, r.month, r.day - 2, horaRetorno),
      ),
      IdsLembrete.retornoNoDia: (
        TextosLembrete.retornoHoje,
        tz.TZDateTime(fuso, r.year, r.month, r.day, horaRetorno),
      ),
    };
    for (final MapEntry(key: id, value: (titulo, quando)) in retornos.entries) {
      if (quando.isAfter(agora)) {
        await _plugin.agendar(id, titulo, null, quando);
      }
    }
  }

  static DateTime _relogioDeParede(tz.TZDateTime d) =>
      DateTime(d.year, d.month, d.day, d.hour, d.minute, d.second);
}
