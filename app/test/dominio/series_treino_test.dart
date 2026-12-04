import 'package:caneta_plus/dominio/series_treino.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('registra peso decimal em kg e mantém série sem carga', () {
    expect(lerCargaTreino('12,5'), 12.5);
    expect(lerCargaTreino('0'), 0);
    expect(lerCargaTreino(''), isNull);
    expect(lerCargaTreino('-5'), isNull);
    expect(lerCargaTreino('NaN'), isNull);
    expect(lerCargaTreino('10,555'), isNull);
    expect(lerRepeticoesTreino('12'), 12);
    expect(lerRepeticoesTreino('0'), isNull);
    expect(lerRepeticoesTreino('8 a 12'), isNull);

    const serie = SerieRealizada(
      exercicio: 'remada',
      nome: 'Remada',
      numero: 2,
      repeticoes: 12,
      cargaKg: null,
    );
    final salvas = seriesRealizadasDe([serie.toJson()]);
    expect(salvas.single.numero, 2);
    expect(salvas.single.cargaKg, isNull);
    expect(seriesRealizadasDe(null), isEmpty);
  });
}
