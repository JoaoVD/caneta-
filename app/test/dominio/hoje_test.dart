import 'package:caneta_plus/dominio/datas.dart';
import 'package:caneta_plus/dominio/formatos.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('semanaDoTratamento', () {
    final inicio = DateTime(2026, 10, 22);

    test('dia do início e os 6 seguintes são a semana 1', () {
      expect(semanaDoTratamento(inicio, DateTime(2026, 10, 22, 0, 1)), 1);
      expect(semanaDoTratamento(inicio, DateTime(2026, 10, 28, 23, 59)), 1);
    });

    test('7 dias depois começa a semana 2', () {
      expect(semanaDoTratamento(inicio, DateTime(2026, 10, 29)), 2);
    });

    test('terça, 1 de dezembro: semana 6', () {
      expect(semanaDoTratamento(inicio, DateTime(2026, 12, 1, 10)), 6);
    });

    test('antes do início: sem semana', () {
      expect(semanaDoTratamento(inicio, DateTime(2026, 10, 21, 23)), isNull);
    });

    test('atravessa mudança de horário sem perder dia', () {
      // Datas locais: a diferença conta dias de calendário.
      expect(
        semanaDoTratamento(DateTime(2026, 3, 1), DateTime(2026, 3, 29)),
        5,
      );
    });
  });

  group('diasDesde', () {
    test('conta dias de calendário locais', () {
      final hoje = DateTime(2026, 12, 1, 10);
      expect(diasDesde(DateTime(2026, 11, 24, 23), hoje), 7);
      expect(diasDesde(DateTime(2026, 11, 25, 6), hoje), 6);
      expect(diasDesde(DateTime(2026, 12, 1, 9), hoje), 0);
    });
  });

  group('formatarLitros', () {
    test('até duas casas, vírgula decimal, sem zeros à direita', () {
      expect(formatarLitros(1200), '1,2');
      expect(formatarLitros(2600), '2,6');
      expect(formatarLitros(1250), '1,25');
      expect(formatarLitros(1000), '1');
      expect(formatarLitros(0), '0');
      expect(formatarLitros(950), '0,95');
      expect(formatarLitros(2590), '2,59');
    });
  });

  group('primeiroNome', () {
    test('primeira palavra do nome, sem espaços', () {
      expect(primeiroNome('Marina Souza'), 'Marina');
      expect(primeiroNome('  Ana  '), 'Ana');
    });

    test('vazio ou nulo: sem nome', () {
      expect(primeiroNome(null), isNull);
      expect(primeiroNome('   '), isNull);
    });
  });
}
