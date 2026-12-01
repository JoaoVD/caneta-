import 'package:caneta_plus/dominio/modelos.dart';
import 'package:caneta_plus/notificacoes/lembretes.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest.dart' as tzdados;
import 'package:timezone/timezone.dart' as tz;

import 'plugin_falso.dart';

Tratamento _semanal(int dia) => Tratamento(
  medicamento: 'Semaglutida',
  doseTexto: '0,5 mg',
  frequencia: Frequencia.semanal,
  diaSemana: dia,
  horario: const TimeOfDayLocal(20, 0),
  inicio: DateTime(2026, 10, 1),
);

final _diaria = Tratamento(
  medicamento: 'Liraglutida',
  doseTexto: '0,6 mg',
  frequencia: Frequencia.diaria,
  horario: const TimeOfDayLocal(8, 0),
  inicio: DateTime(2026, 11, 1),
);

void main() {
  late PluginFalso plugin;
  late tz.Location sp;
  // Terça, 01/12/2026, 10h em São Paulo.
  late tz.TZDateTime agora;
  late Lembretes lembretes;

  setUpAll(tzdados.initializeTimeZones);

  setUp(() {
    sp = tz.getLocation('America/Sao_Paulo');
    agora = tz.TZDateTime(sp, 2026, 12, 1, 10);
    plugin = PluginFalso();
    lembretes = Lembretes(plugin, fuso: () async => sp, agora: () => agora);
  });

  tz.TZDateTime em(int mes, int dia, int hora) =>
      tz.TZDateTime(sp, 2026, mes, dia, hora);

  test('semanal: as 4 próximas aplicações, cada uma com o lembrete de atraso '
      '2h depois e o seu texto', () async {
    await lembretes.reagendar(
      _semanal(4),
      ultimaAplicacao: DateTime(2026, 11, 26, 20),
    );
    expect(plugin.chamadas.first, 'cancelarTodos');
    expect(plugin.aplicacoes.map((l) => l.quando), [
      em(12, 3, 20),
      em(12, 10, 20),
      em(12, 17, 20),
      em(12, 24, 20),
    ]);
    expect(plugin.atrasos.map((l) => l.quando), [
      em(12, 3, 22),
      em(12, 10, 22),
      em(12, 17, 22),
      em(12, 24, 22),
    ]);
    final a = plugin.aplicacoes.first;
    expect(
      (a.titulo, a.corpo),
      ('Hora da sua aplicação', 'Registre no Caneta+ quando aplicar.'),
    );
    final r = plugin.atrasos.first;
    expect(
      (r.titulo, r.corpo),
      (
        'Aplicação ainda não registrada',
        'Se você já aplicou, registre no Caneta+.',
      ),
    );
    expect(plugin.ativos, hasLength(8));
    expect(plugin.ativos.keys.toSet(), hasLength(8), reason: 'ids distintos');
  });

  test('fim do tratamento cancela as aplicações e mantém o retorno', () async {
    final retorno = DateTime(2026, 12, 10);
    await lembretes.reagendar(_semanal(4), proximoRetorno: retorno);
    expect(plugin.aplicacoes, isNotEmpty);

    await lembretes.reagendar(null, proximoRetorno: retorno);
    expect(
      plugin.ativos.keys,
      unorderedEquals([IdsLembrete.retornoAntes, IdsLembrete.retornoNoDia]),
    );
  });

  test('registrada um dia antes (semanal): nada para aquela quinta', () async {
    agora = tz.TZDateTime(sp, 2026, 12, 2, 21);
    await lembretes.reagendar(
      _semanal(4),
      ultimaAplicacao: DateTime(2026, 12, 2, 20),
    );
    for (final l in plugin.ativos.values) {
      expect(l.quando.day == 3 && l.quando.month == 12, isFalse);
    }
    expect(plugin.aplicacoes.first.quando, em(12, 10, 20));
    expect(plugin.aplicacoes, hasLength(4));
  });

  test('mudar de quinta para sábado deixa só os lembretes de sábado '
      '(Review Focus 2)', () async {
    // Quinta, com retorno em 10/12: aplicações, atrasos e 2 de retorno.
    await lembretes.reagendar(
      _semanal(4),
      proximoRetorno: DateTime(2026, 12, 10),
    );
    expect(plugin.aplicacoes.first.quando.weekday, DateTime.thursday);
    await lembretes.reagendar(_semanal(6));
    expect(plugin.ativos, isNotEmpty);
    for (final l in plugin.ativos.values) {
      expect(l.quando.weekday, DateTime.saturday, reason: l.titulo);
      expect(l.quando.weekday, isNot(DateTime.thursday));
    }
    expect(plugin.aplicacoes.first.quando, em(12, 5, 20));
    expect(plugin.atrasos.first.quando, em(12, 5, 22));
    expect(plugin.chamadas.where((c) => c == 'cancelarTodos'), hasLength(2));
  });

  test(
    'atrasada e ainda dentro das 2h: só o lembrete de atraso dela',
    () async {
      agora = tz.TZDateTime(sp, 2026, 12, 3, 21);
      await lembretes.reagendar(
        _semanal(4),
        ultimaAplicacao: DateTime(2026, 11, 26, 20),
      );
      expect(plugin.atrasos.first.quando, em(12, 3, 22));
      expect(plugin.aplicacoes.first.quando, em(12, 10, 20));
      // A de 03/12 conta entre as 4: 3 lembretes de aplicação e 4 de atraso.
      expect((plugin.aplicacoes.length, plugin.atrasos.length), (3, 4));
    },
  );

  test('diária: 14 próximas, cada uma com atraso', () async {
    await lembretes.reagendar(
      _diaria,
      ultimaAplicacao: DateTime(2026, 12, 1, 8, 5),
    );
    expect(plugin.aplicacoes, hasLength(14));
    expect(plugin.atrasos, hasLength(14));
    expect(plugin.aplicacoes.first.quando, em(12, 2, 8));
    expect(plugin.aplicacoes.last.quando, em(12, 15, 8));
    expect(plugin.atrasos.first.quando, em(12, 2, 10));
    expect(plugin.ativos.keys.toSet(), hasLength(28));
  });

  test(
    'diária registrada às 7h (horário 8h): nenhum lembrete às 8h de hoje',
    () async {
      agora = tz.TZDateTime(sp, 2026, 12, 1, 7, 10);
      await lembretes.reagendar(
        _diaria,
        ultimaAplicacao: DateTime(2026, 12, 1, 7),
      );
      for (final l in plugin.ativos.values) {
        expect(l.quando.day, isNot(1), reason: '${l.titulo} ${l.quando}');
      }
      expect(plugin.aplicacoes.first.quando, em(12, 2, 8));
    },
  );

  test('retorno agenda 2 lembretes: 2 dias antes e no dia, às 9h', () async {
    await lembretes.reagendar(
      _semanal(4),
      proximoRetorno: DateTime(2026, 12, 15),
    );
    final antes = plugin.ativos[IdsLembrete.retornoAntes]!;
    final noDia = plugin.ativos[IdsLembrete.retornoNoDia]!;
    expect(antes.quando, em(12, 13, 9));
    expect(antes.titulo, 'Consulta de retorno em 2 dias');
    expect(noDia.quando, em(12, 15, 9));
    expect(noDia.titulo, 'Consulta de retorno hoje');
  });

  test('retorno: lembretes que já passaram não são agendados', () async {
    await lembretes.reagendar(
      _semanal(4),
      proximoRetorno: DateTime(2026, 12, 2),
    );
    expect(plugin.ativos.containsKey(IdsLembrete.retornoAntes), isFalse);
    expect(plugin.ativos[IdsLembrete.retornoNoDia]!.quando, em(12, 2, 9));
  });

  test(
    'tratamento que ainda não começou: primeiro lembrete no início',
    () async {
      final futuro = Tratamento(
        medicamento: 'Semaglutida',
        doseTexto: '0,25 mg',
        frequencia: Frequencia.semanal,
        diaSemana: 4,
        horario: const TimeOfDayLocal(20, 0),
        inicio: DateTime(2026, 12, 9),
      );
      await lembretes.reagendar(futuro);
      expect(plugin.aplicacoes.first.quando, em(12, 10, 20));
    },
  );

  test('ids: aplicações, atrasos e retornos nunca se sobrepõem', () {
    final ids = {
      for (var i = 0; i < 14; i++) ...[
        IdsLembrete.aplicacao(i),
        IdsLembrete.atraso(i),
      ],
      IdsLembrete.retornoAntes,
      IdsLembrete.retornoNoDia,
    };
    expect(ids, hasLength(30));
  });
}
