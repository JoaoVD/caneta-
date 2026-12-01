import 'dart:convert';
import 'dart:io';

import 'package:caneta_plus/tema/tema.dart';
import 'package:caneta_plus/tema/tokens.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

Color _corDe(String hex) =>
    Color(0xFF000000 | int.parse(hex.substring(1), radix: 16));

double _px(String v) => double.parse(v.replaceAll('px', ''));

void main() {
  final json = jsonDecode(
    File('../design/tokens.json').readAsStringSync(),
  ) as Map<String, dynamic>;

  test('cada cor de design/tokens.json existe em Cores com o mesmo valor', () {
    final tokens = (json['color']['tokens'] as List)
        .cast<Map<String, dynamic>>();
    expect(tokens, isNotEmpty);
    for (final t in tokens) {
      final nome = t['name'] as String;
      expect(Cores.porNome.containsKey(nome), isTrue, reason: 'falta $nome');
      expect(Cores.porNome[nome], _corDe(t['value'] as String), reason: nome);
    }
    expect(Cores.porNome.length, tokens.length);
  });

  test('espaços e raios batem com o JSON', () {
    double v(String grupo, String nome) {
      final lista = (json[grupo]['tokens'] as List)
          .cast<Map<String, dynamic>>();
      return _px(lista.firstWhere((t) => t['name'] == nome)['value'] as String);
    }

    expect(Espacos.s1, v('spacing', 'space-1'));
    expect(Espacos.s2, v('spacing', 'space-2'));
    expect(Espacos.s3, v('spacing', 'space-3'));
    expect(Espacos.s4, v('spacing', 'space-4'));
    expect(Espacos.s6, v('spacing', 'space-6'));
    expect(Espacos.s8, v('spacing', 'space-8'));
    expect(Raios.sm, v('radius', 'radius-sm'));
    expect(Raios.md, v('radius', 'radius-md'));
    expect(Raios.lg, v('radius', 'radius-lg'));
    expect(Raios.pill, v('radius', 'radius-pill'));
  });

  test('o tema usa a fonte embutida em todo texto (sem baixar nada)', () {
    expect(temaCanetaPlus().textTheme.bodyLarge?.fontFamily, 'PlusJakartaSans');
    expect(
      temaCanetaPlus().textTheme.labelLarge?.fontFamily,
      'PlusJakartaSans',
    );
  });

  test('os 7 estilos de texto batem com o JSON', () {
    final estilos = (json['type']['groups'][0]['styles'] as List)
        .cast<Map<String, dynamic>>();
    final tema = temaCanetaPlus().textTheme;
    final mapa = <String, TextStyle?>{
      'display': tema.displaySmall,
      'title-1': tema.headlineSmall,
      'title-2': tema.titleMedium,
      'body': tema.bodyLarge,
      'body-strong': tema.bodyMedium,
      'caption': tema.bodySmall,
      'overline': tema.labelSmall,
    };
    expect(estilos.length, mapa.length);
    for (final e in estilos) {
      final s = mapa[e['name']]!;
      final tamanho = _px(e['fontSize'] as String);
      expect(s.fontSize, tamanho, reason: e['name']);
      expect(s.fontFamily, 'PlusJakartaSans', reason: e['name']);
      expect(
        s.fontWeight,
        FontWeight.values[(e['fontWeight'] as int) ~/ 100 - 1],
      );
      expect(
        s.height! * tamanho,
        closeTo(_px(e['lineHeight'] as String), 0.001),
      );
      expect(
        s.letterSpacing ?? 0,
        e['letterSpacing'] == null ? 0 : _px(e['letterSpacing'] as String),
      );
    }
  });

  test('ColorScheme usa as cores da marca', () {
    final esquema = temaCanetaPlus().colorScheme;
    expect(esquema.primary, Cores.primary);
    expect(esquema.surface, Cores.surface);
    expect(esquema.error, Cores.danger);
  });
}
