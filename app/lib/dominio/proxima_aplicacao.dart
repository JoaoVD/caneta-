import 'datas.dart';
import 'modelos.dart';

DateTime _noHorario(DateTime dia, TimeOfDayLocal h) =>
    DateTime(dia.year, dia.month, dia.day, h.hora, h.minuto);

/// Próxima (ou atrasada) aplicação, em horário local.
///
/// Se a data retornada for anterior a [agora], a aplicação está atrasada.
DateTime proximaAplicacao(
  Tratamento t, {
  required DateTime agora,
  DateTime? ultimaAplicacao,
}) {
  return t.frequencia == Frequencia.diaria
      ? _diaria(t, agora, ultimaAplicacao)
      : _semanal(t, agora, ultimaAplicacao);
}

DateTime _diaria(Tratamento t, DateTime agora, DateTime? ultima) {
  final hoje = soData(agora);
  if (hoje.isBefore(soData(t.inicio))) return _noHorario(t.inicio, t.horario);
  if (ultima != null && mesmoDia(ultima, agora)) {
    return _noHorario(DateTime(hoje.year, hoje.month, hoje.day + 1), t.horario);
  }
  return _noHorario(hoje, t.horario);
}

DateTime _semanal(Tratamento t, DateTime agora, DateTime? ultima) {
  final dia = t.diaSemana!;
  final inicio = soData(t.inicio);

  // Ocorrência prevista mais recente que já passou (<= agora).
  final recuo = (diaSemanaBanco(agora) - dia + 7) % 7;
  var passada = _noHorario(
    DateTime(agora.year, agora.month, agora.day - recuo),
    t.horario,
  );
  if (passada.isAfter(agora)) {
    passada = _noHorario(
      DateTime(passada.year, passada.month, passada.day - 7),
      t.horario,
    );
  }

  final dataUltima = ultima == null ? null : soData(ultima);

  // Uma aplicação feita até 1 dia antes da data prevista vale para aquela semana.
  bool cobre(DateTime prevista) =>
      dataUltima != null &&
      !dataUltima.isBefore(
        DateTime(prevista.year, prevista.month, prevista.day - 1),
      );

  DateTime seguinte(DateTime d) =>
      _noHorario(DateTime(d.year, d.month, d.day + 7), t.horario);

  DateTime primeiraAposCobertas(DateTime base) {
    var c = base;
    while (cobre(c)) {
      c = seguinte(c);
    }
    return c;
  }

  // Tratamento ainda não começou: primeira ocorrência em/após o início.
  if (soData(passada).isBefore(inicio)) {
    final avanco = (dia - diaSemanaBanco(inicio) + 7) % 7;
    return primeiraAposCobertas(
      _noHorario(
        DateTime(inicio.year, inicio.month, inicio.day + avanco),
        t.horario,
      ),
    );
  }

  if (!cobre(passada)) return passada; // atrasada
  return primeiraAposCobertas(seguinte(passada));
}
