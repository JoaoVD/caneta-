import 'dart:convert';
import 'dart:typed_data';

/// Exporta as mesmas seções exibidas no relatório do paciente.
Uint8List gerarRelatorioCsv(
  String tipo,
  String periodo,
  List<(String, List<String>)> secoes,
) {
  final linhas = [
    ['Tipo', 'Período', 'Seção', 'Registro'],
    for (final (secao, registros) in secoes)
      for (final registro in registros.isEmpty ? ['Sem registros.'] : registros)
        [tipo, periodo, secao, registro],
  ];
  final csv = linhas
      .map((linha) => linha.map(_campoCsv).join(','))
      .join('\r\n');
  return Uint8List.fromList([0xef, 0xbb, 0xbf, ...utf8.encode('$csv\r\n')]);
}

final _inicioFormula = RegExp(r'^(?:[\t\r\n]|\s*[=+\-@＝＋－＠])');

String _campoCsv(String texto) {
  final seguro = _inicioFormula.hasMatch(texto) ? "'$texto" : texto;
  return '"${seguro.replaceAll('"', '""')}"';
}
