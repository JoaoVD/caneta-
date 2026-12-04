import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../tema/tokens.dart';

Future<Uint8List> gerarRelatorioPdf(
  String tipo,
  String periodo,
  List<(String, List<String>)> secoes,
) async {
  final fonte = pw.Font.ttf(
    await rootBundle.load('assets/fontes/PlusJakartaSans[wght].ttf'),
  );
  final destaque = PdfColor.fromInt(Cores.primaryStrong.toARGB32());
  final documento = pw.Document(title: 'Caneta+ · Relatório $tipo');
  documento.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      theme: pw.ThemeData.withFont(base: fonte),
      footer: (context) => pw.Align(
        alignment: pw.Alignment.centerRight,
        child: pw.Text('Caneta+ · ${context.pageNumber}/${context.pagesCount}'),
      ),
      build: (_) => [
        pw.Text(
          'Relatório ${tipo.toLowerCase()}',
          style: pw.TextStyle(fontSize: 24, color: destaque),
        ),
        pw.Text('Período · $periodo'),
        pw.SizedBox(height: 16),
        for (final (secao, linhas) in secoes) ...[
          pw.Text(secao, style: pw.TextStyle(fontSize: 14, color: destaque)),
          for (final linha in linhas.isEmpty ? ['Sem registros.'] : linhas)
            for (final trecho in _trechos(linha)) pw.Text(trecho),
          pw.SizedBox(height: 12),
        ],
      ],
    ),
  );
  return documento.save();
}

// Separa anotações longas para que cada trecho consiga caber em uma página.
Iterable<String> _trechos(String texto) sync* {
  final pontos = texto.runes.toList();
  const tamanho = 480;
  for (var inicio = 0; inicio < pontos.length; inicio += tamanho) {
    final fim = (inicio + tamanho).clamp(0, pontos.length);
    yield String.fromCharCodes(pontos, inicio, fim);
  }
}
