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

const _mesesPorExtenso = [
  'janeiro',
  'fevereiro',
  'março',
  'abril',
  'maio',
  'junho',
  'julho',
  'agosto',
  'setembro',
  'outubro',
  'novembro',
  'dezembro',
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

/// "terça, 1 de dezembro" (horário local).
String formatarDataPorExtenso(DateTime d) {
  final l = d.toLocal();
  final dia = _diasPorExtenso[l.weekday % 7].toLowerCase();
  return '$dia, ${l.day} de ${_mesesPorExtenso[l.month - 1]}';
}

String rotuloFrequencia(Frequencia f) => switch (f) {
  Frequencia.semanal => 'semanal',
  Frequencia.diaria => 'diária',
};

/// "2.500" (ponto de milhar).
String formatarMilhar(int n) {
  final s = n.abs().toString();
  final partes = <String>[];
  for (var fim = s.length; fim > 0; fim -= 3) {
    partes.insert(0, s.substring(fim - 3 < 0 ? 0 : fim - 3, fim));
  }
  return '${n < 0 ? '-' : ''}${partes.join('.')}';
}

/// "2.500 ml".
String formatarMl(int ml) => '${formatarMilhar(ml)} ml';

/// "84,6 kg" ou "80 kg": uma casa decimal, sem ",0" (como no onboarding).
String formatarKg(double kg) =>
    '${kg.toStringAsFixed(1).replaceAll(RegExp(r'\.0$'), '').replaceAll('.', ',')} kg';

/// "01/09".
String formatarDiaMes(DateTime d) {
  final l = d.toLocal();
  return '${_doisDigitos(l.day)}/${_doisDigitos(l.month)}';
}

/// "92 cm" ou "92,5 cm".
String formatarCm(double cm) =>
    '${cm.toString().replaceAll(RegExp(r'\.0$'), '').replaceAll('.', ',')} cm';

/// Litros com até duas casas, sem zeros à direita: 1200 → "1,2",
/// 1250 → "1,25", 1000 → "1".
String formatarLitros(int ml) {
  final centesimos = (ml / 10).round();
  final inteiro = centesimos ~/ 100;
  final resto = (centesimos % 100).toString().padLeft(2, '0');
  final decimais = resto.replaceAll(RegExp(r'0+$'), '');
  return decimais.isEmpty ? '$inteiro' : '$inteiro,$decimais';
}

/// Primeira palavra de [nome] (null se não há nome).
String? primeiroNome(String? nome) {
  final partes = (nome ?? '').trim().split(RegExp(r'\s+'));
  return partes.first.isEmpty ? null : partes.first;
}
