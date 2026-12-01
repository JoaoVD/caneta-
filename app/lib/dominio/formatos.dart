import 'modelos.dart';

const _diasPorExtenso = [
  'Domingo',
  'Segunda',
  'Terça',
  'Quarta',
  'Quinta',
  'Sexta',
  'Sábado',
];

const _diasCurtos = ['Dom', 'Seg', 'Ter', 'Qua', 'Qui', 'Sex', 'Sáb'];

const _meses = [
  'jan',
  'fev',
  'mar',
  'abr',
  'mai',
  'jun',
  'jul',
  'ago',
  'set',
  'out',
  'nov',
  'dez',
];

String _doisDigitos(int n) => n.toString().padLeft(2, '0');

/// "20h", "8h30".
String formatarHora(int hora, int minuto) =>
    minuto == 0 ? '${hora}h' : '${hora}h${_doisDigitos(minuto)}';

/// "Quinta, 20h" (horário local).
String formatarDiaHora(DateTime d) {
  final l = d.toLocal();
  return '${_diasPorExtenso[l.weekday % 7]}, ${formatarHora(l.hour, l.minute)}';
}

/// "Qui, 26 nov · 20h05" (horário local).
String formatarRegistro(DateTime d) {
  final l = d.toLocal();
  return '${_diasCurtos[l.weekday % 7]}, ${l.day} ${_meses[l.month - 1]} · '
      '${l.hour}h${_doisDigitos(l.minute)}';
}

String rotuloFrequencia(Frequencia f) => switch (f) {
  Frequencia.semanal => 'semanal',
  Frequencia.diaria => 'diária',
};
