import 'package:caneta_plus/dominio/formatos.dart';
import 'package:caneta_plus/dominio/modelos.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('próxima aplicação: dia por extenso e hora', () {
    expect(formatarDiaHora(DateTime(2026, 12, 3, 20)), 'Quinta, 20h');
    expect(formatarDiaHora(DateTime(2026, 12, 5, 8, 30)), 'Sábado, 8h30');
  });

  test('histórico: dia curto, data e hora com minutos', () {
    expect(
      formatarRegistro(DateTime(2026, 11, 26, 20, 5)),
      'Qui, 26 nov · 20h05',
    );
    expect(formatarRegistro(DateTime(2026, 11, 12, 20)), 'Qui, 12 nov · 20h00');
  });

  test('data do dia por extenso, em minúsculas', () {
    expect(
      formatarDataPorExtenso(DateTime(2026, 12, 1, 10)),
      'terça, 1 de dezembro',
    );
    expect(
      formatarDataPorExtenso(DateTime(2027, 3, 14)),
      'domingo, 14 de março',
    );
  });

  test('frequência e nomes completos dos locais', () {
    expect(rotuloFrequencia(Frequencia.semanal), 'semanal');
    expect(rotuloFrequencia(Frequencia.diaria), 'diária');
    expect(LocalAplicacao.abdomeDir.nomeCompleto, 'Abdome direito');
    expect(LocalAplicacao.coxaDir.nomeCompleto, 'Coxa direita');
    expect(LocalAplicacao.bracoEsq.nomeCompleto, 'Braço esquerdo');
  });
}
