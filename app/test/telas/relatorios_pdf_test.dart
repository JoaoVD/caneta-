import 'dart:convert';

import 'package:caneta_plus/telas/relatorios/relatorio_pdf.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('gera um PDF com a fonte do app e aceita observações longas', () async {
    final pdf = await gerarRelatorioPdf('Mensal', '2026-12', [
      ('Água', ['1.500 ml']),
      ('Observações', [List.filled(1700, 'Revisão.').join(' ')]),
    ]);
    expect(ascii.decode(pdf.take(5).toList()), '%PDF-');
    expect(pdf.length, greaterThan(1000));
  });
}
