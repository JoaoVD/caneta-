import 'dart:convert';

import 'package:caneta_plus/dominio/relatorio_csv.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('exporta acentos, períodos e notas sem executar fórmulas', () {
    final csv = utf8.decode(
      gerarRelatorioCsv('Mensal', '2026-12-01', [
        ('Peso', ['72,5 kg']),
        ('Observações', ['  =1+1', 'Vírgula, aspas " e\n quebra']),
      ]),
    );
    expect(csv, contains('"Mensal","2026-12-01","Peso","72,5 kg"'));
    expect(csv, contains('"Observações","\'  =1+1"'));
    expect(csv, contains('"Vírgula, aspas "" e\n quebra"'));
  });
}
