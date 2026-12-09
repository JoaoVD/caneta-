import 'package:caneta_plus/dominio/prato.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> analiseTeste({
  bool eComida = true,
  bool premium = false,
  int? restantes = 2,
  List<Map<String, dynamic>>? itens,
}) => {
  'e_comida': eComida,
  'itens':
      itens ??
      [
        {
          'codigo': 'frango',
          'nome': 'Frango grelhado',
          'gramas': 120,
          'proteina_g': 38.4,
          'proteina_100g': 32.0,
          'fonte': 'taco',
        },
        {
          'codigo': null,
          'nome': 'Farofa',
          'gramas': 30,
          'proteina_g': 1.5,
          'proteina_100g': 5.0,
          'fonte': 'ia',
        },
      ],
  'proteina_g': 39.9,
  'carboidrato_g': 20,
  'gordura_g': 7,
  'kcal': 290,
  'premium': premium,
  'restantes': restantes,
};

void main() {
  test('lê a análise do servidor', () {
    final a = AnalisePrato.fromJson(analiseTeste());
    expect(a.eComida, isTrue);
    expect([for (final i in a.itens) i.nome], ['Frango grelhado', 'Farofa']);
    expect(a.itens.first.daTaco, isTrue);
    expect(a.itens.last.daTaco, isFalse);
    expect(a.itens.first.gramas, 120);
    expect((a.carboidrato, a.gordura, a.kcal), (20.0, 7.0, 290));
    expect((a.premium, a.restantes), (false, 2));
  });

  test('proteína do item acompanha os gramas ajustados', () {
    final frango = AnalisePrato.fromJson(analiseTeste()).itens.first;
    expect(frango.proteina, 38.4);
    final menos = frango.comGramas(100);
    expect(menos.gramas, 100);
    expect(menos.proteina, 32.0);
    expect(frango.comGramas(-10).gramas, 0);
    expect(frango.comGramas(5000).gramas, 2000);
  });

  test('total de proteína arredondado para registrar (0 a 150 g)', () {
    final a = AnalisePrato.fromJson(analiseTeste());
    expect(proteinaTotal(a.itens), 39.9);
    expect(proteinaParaRegistrar(a.itens), 40);
    final muito = [for (var i = 0; i < 6; i++) a.itens.first];
    expect(proteinaParaRegistrar(muito), 150);
    expect(proteinaParaRegistrar(const []), 0);
  });

  test('não é comida: sem itens', () {
    final a = AnalisePrato.fromJson(analiseTeste(eComida: false, itens: []));
    expect(a.eComida, isFalse);
    expect(a.itens, isEmpty);
  });

  test('premium não tem limite de fotos', () {
    final a = AnalisePrato.fromJson(
      analiseTeste(premium: true, restantes: null),
    );
    expect(a.restantes, isNull);
  });
}
