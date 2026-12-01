import 'package:timezone/timezone.dart' as tz;

import '../dominio/modelos.dart';
import '../dominio/proxima_aplicacao.dart';

/// O que o app usa do plugin de notificações (testes usam um falso).
abstract class PluginNotificacoes {
  /// Cancela todos os lembretes do app.
  Future<void> cancelarTodos();

  /// Agenda [id] uma vez, em [quando] (substitui um lembrete de mesmo id).
  Future<void> agendar(
    int id,
    String titulo,
    String? corpo,
    tz.TZDateTime quando,
  );

  /// Pede permissão para notificar (Android 13+ e iOS). Negar não impede o
  /// uso do app.
  Future<bool> pedirPermissao();
}

/// Quantas aplicações à frente ficam agendadas (reagendar ao abrir o app,
/// registrar ou mudar o tratamento renova a lista).
const aplicacoesAgendadasSemanal = 4;
const aplicacoesAgendadasDiaria = 14;

/// Ids fixos e sem sobreposição: retornos 1 e 2; aplicação i em 100 + i;
/// atraso da aplicação i em 200 + i (i < 100).
abstract final class IdsLembrete {
  static const retornoAntes = 1;
  static const retornoNoDia = 2;
  static int aplicacao(int i) => 100 + i;
  static int atraso(int i) => 200 + i;
}

abstract final class TextosLembrete {
  static const aplicacaoTitulo = 'Hora da sua aplicação';
  static const aplicacaoCorpo = 'Registre no Caneta+ quando aplicar.';
  static const atrasoTitulo = 'Aplicação ainda não registrada';
  static const atrasoCorpo = 'Se você já aplicou, registre no Caneta+.';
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

  /// Cancela **todos** os lembretes e agenda de novo, sem repetição: as
  /// próximas aplicações a partir de `proximaAplicacao` (4 se semanal, 14 se
  /// diária), cada uma com um lembrete de atraso 2h depois; e, com
  /// [proximoRetorno], 2 dias antes e no dia às 9h. Aplicação já registrada
  /// não recebe lembrete; horários que já passaram são pulados.
  Future<void> reagendar(
    Tratamento? t, {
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

    if (t != null) {
      final semanal = t.frequencia == Frequencia.semanal;
      final primeira = proximaAplicacao(
        t,
        agora: parede,
        ultimaAplicacao: ultimaAplicacao == null
            ? null
            : _relogioDeParede(tz.TZDateTime.from(ultimaAplicacao, fuso)),
      );
      final total = semanal
          ? aplicacoesAgendadasSemanal
          : aplicacoesAgendadasDiaria;
      for (var i = 0; i < total; i++) {
        final prevista = noFuso(
          DateTime(
            primeira.year,
            primeira.month,
            primeira.day + i * (semanal ? 7 : 1),
            primeira.hour,
            primeira.minute,
          ),
        );
        if (prevista.isAfter(agora)) {
          await _plugin.agendar(
            IdsLembrete.aplicacao(i),
            TextosLembrete.aplicacaoTitulo,
            TextosLembrete.aplicacaoCorpo,
            prevista,
          );
        }
        final atraso = prevista.add(atrasoLembrete);
        if (atraso.isAfter(agora)) {
          await _plugin.agendar(
            IdsLembrete.atraso(i),
            TextosLembrete.atrasoTitulo,
            TextosLembrete.atrasoCorpo,
            atraso,
          );
        }
      }
    }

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
