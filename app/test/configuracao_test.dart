import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Nome do app nas lojas e na tela inicial, descrição e fonte embutida.
void main() {
  test('Android mostra "Caneta+"', () {
    final manifesto = File('android/app/src/main/AndroidManifest.xml')
        .readAsStringSync();
    expect(manifesto, contains('android:label="Caneta+"'));
  });

  test('iOS mostra "Caneta+"', () {
    final plist = File('ios/Runner/Info.plist').readAsStringSync();
    String valor(String chave) =>
        RegExp('<key>$chave</key>\\s*<string>([^<]*)</string>')
            .firstMatch(plist)!
            .group(1)!;
    expect(valor('CFBundleDisplayName'), 'Caneta+');
    expect(valor('CFBundleName'), 'Caneta+');
  });

  test('pubspec descreve o app em português', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, isNot(contains('A new Flutter project')));
    expect(
      pubspec,
      contains(
        'description: "App do paciente do Caneta+: acompanhe aplicações, '
        'sintomas, peso e água entre as consultas."',
      ),
    );
  });

  test('Plus Jakarta Sans vem no app, com a licença OFL', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, contains('family: PlusJakartaSans'));
    expect(pubspec, isNot(contains('google_fonts')));
    for (final arquivo in [
      'assets/fontes/PlusJakartaSans[wght].ttf',
      'assets/fontes/OFL.txt',
    ]) {
      expect(File(arquivo).existsSync(), isTrue, reason: arquivo);
    }
  });
}
