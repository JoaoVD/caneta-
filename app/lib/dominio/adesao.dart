import 'datas.dart';
import 'modelos.dart';

/// Janela da adesão: só as aplicações previstas nas últimas 6 semanas.
const janelaAdesao = Duration(days: 42);

/// "X de Y": [registradas] das [previstas] na janela.
class Adesao {
  const Adesao(this.registradas, this.previstas);

  final int registradas;
  final int previstas;

  /// Sem aplicação prevista ainda (tratamento começando): "—".
  String get texto => previstas == 0 ? '—' : '$registradas de $previstas';
}

DateTime _noHorario(DateTime dia, TimeOfDayLocal h) =>
    DateTime(dia.year, dia.month, dia.day, h.hora, h.minuto);

DateTime _somarDias(DateTime d, int dias) =>
    DateTime(d.year, d.month, d.day + dias);

/// Aplicações previstas (horário local) com data a partir de [desde] (dia) e
/// até [ate] (instante), nunca antes do início do tratamento.
List<DateTime> aplicacoesPrevistas(
  Tratamento t, {
  required DateTime desde,
  required DateTime ate,
}) {
  final inicio = soData(t.inicio);
  var dia = soData(desde).isBefore(inicio) ? inicio : soData(desde);
  if (t.frequencia == Frequencia.semanal) {
    dia = _somarDias(dia, (t.diaSemana! - diaSemanaBanco(dia) + 7) % 7);
  }
  final passo = t.frequencia == Frequencia.semanal ? 7 : 1;
  final previstas = <DateTime>[];
  for (var p = _noHorario(dia, t.horario); !p.isAfter(ate);) {
    previstas.add(p);
    p = _noHorario(_somarDias(p, passo), t.horario);
  }
  return previstas;
}

/// A aplicação feita em [aplicada] vale para a prevista [prevista]?
///
/// Semanal: como em `proximaAplicacao`, vale de 1 dia antes até a véspera da
/// janela da semana seguinte (cada aplicação conta para uma semana só).
/// Diária: mesmo dia local.
bool cobre(Tratamento t, DateTime prevista, DateTime aplicada) {
  final dia = soData(aplicada);
  final data = soData(prevista);
  if (t.frequencia == Frequencia.diaria) return dia == data;
  return !dia.isBefore(_somarDias(data, -1)) &&
      dia.isBefore(_somarDias(data, 6));
}

/// Adesão: previstas desde max(início, agora − 6 semanas) até [agora] (a de
/// hoje só depois do horário) e quantas delas têm aplicação registrada.
Adesao calcularAdesao(
  Tratamento t,
  List<DateTime> aplicacoes, {
  required DateTime agora,
}) {
  final limite = agora.subtract(janelaAdesao);
  final previstas = aplicacoesPrevistas(
    t,
    desde: limite,
    ate: agora,
  ).where((p) => p.isAfter(limite)).toList();
  final registradas = previstas
      .where((p) => aplicacoes.any((a) => cobre(t, p, a)))
      .length;
  return Adesao(registradas, previstas.length);
}

/// Selo do histórico.
enum Pontualidade {
  noHorario('No horário'),
  noDia('No dia'),
  atrasada('Atrasada');

  const Pontualidade(this.rotulo);

  final String rotulo;
}

/// Margem de "No horário" depois do horário previsto.
const margemNoHorario = Duration(hours: 2);

/// Compara [aplicadaEm] com a aplicação prevista a que ela vale (a mesma
/// janela de [cobre]: semanal, de 1 dia antes até a véspera da semana
/// seguinte; diária, o próprio dia). Antes do horário (inclusive no dia
/// anterior) ou até 2h depois é "No horário"; mais tarde no mesmo dia, "No
/// dia"; depois, "Atrasada".
Pontualidade pontualidade(Tratamento t, DateTime aplicadaEm) {
  final local = aplicadaEm.toLocal();
  var dia = soData(local);
  if (t.frequencia == Frequencia.semanal) {
    // Prevista mais recente com data <= dia + 1: é a que esta aplicação cobre.
    final limite = _somarDias(dia, 1);
    dia = _somarDias(
      limite,
      -((diaSemanaBanco(limite) - t.diaSemana! + 7) % 7),
    );
  }
  final prevista = _noHorario(dia, t.horario);
  if (!local.isAfter(prevista.add(margemNoHorario))) {
    return Pontualidade.noHorario;
  }
  return mesmoDia(prevista, local) ? Pontualidade.noDia : Pontualidade.atrasada;
}
