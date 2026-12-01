import 'package:caneta_plus/dominio/adesao.dart';
import 'package:caneta_plus/dominio/modelos.dart';
import 'package:flutter_test/flutter_test.dart';

Tratamento _semanalQuinta({DateTime? inicio}) => Tratamento(
  medicamento: 'x',
  doseTexto: 'conforme receita',
  frequencia: Frequencia.semanal,
  diaSemana: 4,
  horario: const TimeOfDayLocal(20, 0),
  inicio: inicio ?? DateTime(2026, 1, 1),
);

Tratamento _diaria({DateTime? inicio}) => Tratamento(
  medicamento: 'x',
  doseTexto: 'conforme receita',
  frequencia: Frequencia.diaria,
  horario: const TimeOfDayLocal(8, 0),
  inicio: inicio ?? DateTime(2026, 11, 1),
);

void main() {
  group('adesão (últimas 6 semanas)', () {
    // Quinta, 03/12/2026, 21h: a aplicação de hoje (20h) já passou.
    final agora = DateTime(2026, 12, 3, 21);

    test('semanal: 5 de 6 quando falta uma semana', () {
      final aplicacoes = [
        DateTime(2026, 10, 29, 20, 5),
        DateTime(2026, 11, 5, 20, 10),
        DateTime(2026, 11, 12, 20),
        // 19/11 sem registro
        DateTime(2026, 11, 26, 20, 5),
        DateTime(2026, 12, 3, 20, 2),
      ];
      final a = calcularAdesao(_semanalQuinta(), aplicacoes, agora: agora);
      expect((a.registradas, a.previstas), (5, 6));
      expect(a.texto, '5 de 6');
    });

    test('a de hoje só conta depois do horário', () {
      final t = _semanalQuinta(inicio: DateTime(2026, 11, 20));
      final antes = DateTime(2026, 12, 3, 19, 59);
      expect(calcularAdesao(t, const [], agora: antes).previstas, 1);
      expect(calcularAdesao(t, const [], agora: agora).previstas, 2);
    });

    test('aplicação até 1 dia antes ou atrasada na semana vale para a semana; '
        'duas na mesma semana contam uma', () {
      final aplicacoes = [
        DateTime(2026, 11, 25, 9), // quarta, vale para 26/11
        DateTime(2026, 11, 20, 10), // sexta, atrasada de 19/11
        DateTime(2026, 11, 21, 10), // sábado, mesma semana: não soma
      ];
      final a = calcularAdesao(
        _semanalQuinta(inicio: DateTime(2026, 11, 19)),
        aplicacoes,
        agora: DateTime(2026, 11, 30, 12),
      );
      expect((a.registradas, a.previstas), (2, 2));
    });

    test('começa no início do tratamento', () {
      final a = calcularAdesao(_semanalQuinta(inicio: DateTime(2026, 11, 20)), [
        DateTime(2026, 11, 26, 20),
      ], agora: agora);
      expect((a.registradas, a.previstas), (1, 2));
    });

    test('tratamento ainda não começou: 0 previstas', () {
      final a = calcularAdesao(
        _semanalQuinta(inicio: DateTime(2026, 12, 10)),
        const [],
        agora: agora,
      );
      expect((a.registradas, a.previstas), (0, 0));
      expect(a.texto, '—');
    });

    test('diária: mesmo dia local; limitada a 42 dias', () {
      final d = _diaria(inicio: DateTime(2026, 1, 1));
      final a = calcularAdesao(d, [
        DateTime(2026, 12, 3, 7),
        DateTime(2026, 12, 2, 23, 50),
      ], agora: DateTime(2026, 12, 3, 9));
      expect((a.registradas, a.previstas), (2, 42));
    });

    test('aplicação em UTC conta no dia local', () {
      // 23h30 de quarta em Brasília = 02h30Z de quinta.
      final d = _diaria(inicio: DateTime(2026, 12, 2));
      final utc = DateTime(2026, 12, 2, 23, 30).toUtc();
      final a = calcularAdesao(d, [utc], agora: DateTime(2026, 12, 2, 23, 59));
      expect((a.registradas, a.previstas), (1, 1));
    });
  });

  group('pontualidade', () {
    final t = _semanalQuinta();

    test('no horário: até 2h depois, ou antes no mesmo dia', () {
      expect(
        pontualidade(t, DateTime(2026, 11, 26, 20, 5)),
        Pontualidade.noHorario,
      );
      expect(
        pontualidade(t, DateTime(2026, 11, 26, 22)),
        Pontualidade.noHorario,
      );
      expect(
        pontualidade(t, DateTime(2026, 11, 26, 8)),
        Pontualidade.noHorario,
      );
    });

    test('no dia: mesmo dia, mais de 2h depois', () {
      expect(
        pontualidade(t, DateTime(2026, 11, 26, 22, 1)),
        Pontualidade.noDia,
      );
      expect(
        pontualidade(t, DateTime(2026, 11, 26, 23, 59)),
        Pontualidade.noDia,
      );
    });

    test('antes do dia previsto (até 1 dia antes, que vale para a semana): '
        'no horário', () {
      // Quarta, 25/11, para a quinta 26/11.
      expect(
        pontualidade(t, DateTime(2026, 11, 25, 9)),
        Pontualidade.noHorario,
      );
      expect(
        pontualidade(t, DateTime(2026, 11, 25, 23, 30)),
        Pontualidade.noHorario,
      );
    });

    test('atrasada: outro dia', () {
      expect(pontualidade(t, DateTime(2026, 11, 27, 9)), Pontualidade.atrasada);
    });

    test('diária usa o horário do próprio dia', () {
      final d = _diaria();
      expect(pontualidade(d, DateTime(2026, 11, 3, 9)), Pontualidade.noHorario);
      // Mais cedo no mesmo dia (7h para as 8h).
      expect(pontualidade(d, DateTime(2026, 11, 3, 7)), Pontualidade.noHorario);
      expect(pontualidade(d, DateTime(2026, 11, 3, 11)), Pontualidade.noDia);
    });

    test('rótulos', () {
      expect(Pontualidade.noHorario.rotulo, 'No horário');
      expect(Pontualidade.noDia.rotulo, 'No dia');
      expect(Pontualidade.atrasada.rotulo, 'Atrasada');
    });
  });
}
