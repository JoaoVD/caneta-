import 'package:caneta_plus/dominio/formatos.dart';
import 'package:caneta_plus/dominio/meta_agua.dart';
import 'package:caneta_plus/dominio/onboarding.dart';
import 'package:caneta_plus/dominio/peso.dart';
import 'package:flutter_test/flutter_test.dart';

const _parametros = {
  'agua_ml_por_kg': 35.0,
  'agua_ml_min': 1500.0,
  'agua_ml_max': 3500.0,
};

void main() {
  group('lerPeso', () {
    test('aceita vírgula ou ponto, com uma casa decimal', () {
      expect(lerPeso('84,6'), 84.6);
      expect(lerPeso('84.6'), 84.6);
      expect(lerPeso(' 85 '), 85);
      expect(lerPeso('30'), 30);
      expect(lerPeso('400'), 400);
      expect(lerPeso('400,0'), 400);
    });

    test('recusa fora de 30–400, mais de uma casa ou texto', () {
      for (final t in ['500', '29,9', '400,1', '84,65', '', 'abc', '8,4,6']) {
        expect(lerPeso(t), isNull, reason: t);
      }
    });
  });

  test('mensagens únicas de peso e cintura (registro e onboarding)', () {
    expect(validarPeso('84,6'), isNull);
    expect(validarPeso('84,65'), 'Informe um peso entre 30 e 400 kg.');
    expect(validarPeso(''), 'Informe um peso entre 30 e 400 kg.');
    expect(validarCintura('92'), isNull);
    expect(validarCintura('300'), 'Informe uma cintura entre 40 e 250 cm.');
    expect(MsgOnboarding.peso, MsgPeso.peso);
    expect(MsgOnboarding.cintura, MsgPeso.cintura);
  });

  group('lerCintura', () {
    test('inteiro ou uma casa decimal, entre 40 e 250', () {
      expect(lerCintura('92'), 92);
      expect(lerCintura('92,5'), 92.5);
      expect(lerCintura('40'), 40);
      expect(lerCintura('250'), 250);
    });

    test('recusa fora da faixa ou com mais de uma casa', () {
      for (final t in ['39', '251', '92,55', 'x']) {
        expect(lerCintura(t), isNull, reason: t);
      }
    });
  });

  group('formatos pt_BR', () {
    test('ml com ponto de milhar', () {
      expect(formatarMl(2500), '2.500 ml');
      expect(formatarMl(250), '250 ml');
      expect(formatarMl(0), '0 ml');
      expect(formatarMl(12000), '12.000 ml');
      expect(formatarMilhar(1234567), '1.234.567');
    });

    test('kg com vírgula e sem ",0" (como no onboarding)', () {
      expect(formatarKg(84.6), '84,6 kg');
      expect(formatarKg(80), '80 kg');
      expect(formatarKg(80.04), '80 kg');
    });

    test('dia e mês com dois dígitos', () {
      expect(formatarDiaMes(DateTime(2026, 9, 1)), '01/09');
      expect(formatarDiaMes(DateTime(2026, 12, 15)), '15/12');
    });
  });

  group('meta de água do dia', () {
    test('parâmetros 35/1500/3500 e peso 70 = 2.500 ml', () {
      final meta = calcularMetaAgua(pesoKg: 70, parametros: _parametros);
      expect(meta.ml, 2500);
      expect(meta.sugerida, 2500);
      expect(meta.ajustada, isFalse);
    });

    test('sem peso, o mínimo dos parâmetros', () {
      final meta = calcularMetaAgua(pesoKg: null, parametros: _parametros);
      expect(meta.ml, 1500);
      expect(meta.semPeso, isTrue);
    });

    test('a meta ajustada pelo paciente prevalece', () {
      final meta = calcularMetaAgua(
        pesoKg: 70,
        parametros: _parametros,
        ajustadaMl: 3000,
      );
      expect(meta.ml, 3000);
      expect(meta.sugerida, 2500);
      expect(meta.ajustada, isTrue);
    });

    test('parâmetros inválidos: usa os padrões embutidos, sem lançar', () {
      for (final ruins in <Map<String, double>>[
        {'agua_ml_por_kg': 35, 'agua_ml_min': 4000, 'agua_ml_max': 1000},
        {'agua_ml_por_kg': 0, 'agua_ml_min': 1500, 'agua_ml_max': 3500},
        {'agua_ml_por_kg': 35, 'agua_ml_min': -1, 'agua_ml_max': 3500},
        {'agua_ml_por_kg': 35, 'agua_ml_min': 1500},
        {
          'agua_ml_por_kg': double.nan,
          'agua_ml_min': 1500,
          'agua_ml_max': 3500,
        },
      ]) {
        expect(
          calcularMetaAgua(pesoKg: 70, parametros: ruins).ml,
          2500,
          reason: '$ruins',
        );
        expect(
          calcularMetaAgua(pesoKg: null, parametros: ruins).ml,
          1500,
          reason: '$ruins',
        );
      }
      expect(parametrosAguaPadrao, _parametros);
    });

    test('meta ajustada válida: 500–6000 em passos de 250', () {
      expect(metaAjustadaValida(500), isTrue);
      expect(metaAjustadaValida(2750), isTrue);
      expect(metaAjustadaValida(6000), isTrue);
      expect(metaAjustadaValida(250), isFalse);
      expect(metaAjustadaValida(6250), isFalse);
      expect(metaAjustadaValida(2600), isFalse);
    });

    test('meta ajustada inválida é ignorada', () {
      final meta = calcularMetaAgua(
        pesoKg: 70,
        parametros: _parametros,
        ajustadaMl: 2600,
      );
      expect(meta.ml, 2500);
      expect(meta.ajustada, isFalse);
    });

    test('ponto de partida do ajuste: a meta atual no passo de 250', () {
      expect(metaParaAjuste(2400), 2500);
      expect(metaParaAjuste(2300), 2250);
      expect(metaParaAjuste(100), 500);
      expect(metaParaAjuste(9000), 6000);
    });
  });

  test('total do dia: só registros do dia local de hoje', () {
    final hoje = DateTime(2026, 12, 1, 10);
    final registros = [
      (em: DateTime(2026, 12, 1, 0, 5), ml: 250),
      (em: DateTime(2026, 12, 1, 9), ml: 500),
      (em: DateTime(2026, 11, 30, 23, 59), ml: 200),
      (em: DateTime(2026, 12, 2, 0, 1), ml: 200),
    ];
    expect(totalAguaDoDia(registros, hoje), 750);
  });

  group('gráfico de peso', () {
    final hoje = DateTime(2026, 12, 1, 10);

    test('últimas 12 semanas, do mais antigo ao mais recente', () {
      final pontos = pesosDasUltimas12Semanas([
        (dia: DateTime(2026, 12, 1), kg: 80.2),
        (dia: DateTime(2026, 9, 8), kg: 84.6),
        (dia: DateTime(2026, 9, 7), kg: 85.0),
        (dia: DateTime(2026, 10, 20), kg: 82.0),
      ], hoje);
      expect(pontos.map((p) => p.kg), [84.6, 82.0, 80.2]);
    });

    test('resumo acessível com o primeiro e o último valor', () {
      expect(resumoGraficoPeso(const []), isNull);
      expect(
        resumoGraficoPeso([(dia: DateTime(2026, 12, 1), kg: 80.2)]),
        'Peso de 80,2 kg em 01/12',
      );
      expect(
        resumoGraficoPeso([
          (dia: DateTime(2026, 9, 1), kg: 84.6),
          (dia: DateTime(2026, 10, 1), kg: 82.0),
          (dia: DateTime(2026, 12, 1), kg: 80.2),
        ]),
        'Peso de 84,6 kg em 01/09 a 80,2 kg em 01/12',
      );
    });
  });
}
