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

  test(
    'semanal: lembrete repetido no dia e horário, e o de atraso 2h depois',
    () async {
      await lembretes.reagendar(
        _semanal(4),
        ultimaAplicacao: DateTime(2026, 11, 26, 20),
      );
      expect(plugin.chamadas.first, 'cancelarTodos');
      final aplicacao = plugin.ativos[IdsLembrete.aplicacao]!;
      expect(aplicacao.quando, tz.TZDateTime(sp, 2026, 12, 3, 20));
      expect(aplicacao.repetir, Repeticao.semanal);
      expect(aplicacao.titulo, 'Hora da sua aplicação');
      expect(aplicacao.corpo, 'Registre no Caneta+ quando aplicar.');
      final atraso = plugin.ativos[IdsLembrete.atraso]!;
      expect(atraso.quando, tz.TZDateTime(sp, 2026, 12, 3, 22));
      expect(atraso.repetir, Repeticao.nenhuma);
      expect(plugin.ativos, hasLength(2));
    },
  );

  test('mudar de quinta para sábado deixa só os lembretes de sábado '
      '(Review Focus 2)', () async {
    // Quinta, com retorno em 10/12: aplicação, atraso e 2 de retorno.
    await lembretes.reagendar(
      _semanal(4),
      proximoRetorno: DateTime(2026, 12, 10),
    );
    expect(
      plugin.ativos[IdsLembrete.aplicacao]!.quando.weekday,
      DateTime.thursday,
    );
    expect(plugin.ativos, hasLength(4));
    await lembretes.reagendar(_semanal(6));
    expect(plugin.ativos, isNotEmpty);
    for (final l in plugin.ativos.values) {
      expect(l.quando.weekday, DateTime.saturday, reason: l.titulo);
    }
    expect(
      plugin.ativos[IdsLembrete.aplicacao]!.quando,
      tz.TZDateTime(sp, 2026, 12, 5, 20),
    );
    expect(
      plugin.ativos[IdsLembrete.atraso]!.quando,
      tz.TZDateTime(sp, 2026, 12, 5, 22),
    );
    expect(plugin.chamadas.where((c) => c == 'cancelarTodos'), hasLength(2));
  });

  test(
    'aplicação da semana já registrada: sem lembrete de atraso para ela',
    () async {
      // Quinta 20h30: a de hoje foi registrada às 20h.
      agora = tz.TZDateTime(sp, 2026, 12, 3, 20, 30);
      await lembretes.reagendar(
        _semanal(4),
        ultimaAplicacao: DateTime(2026, 12, 3, 20),
      );
      expect(
        plugin.ativos[IdsLembrete.atraso]!.quando,
        tz.TZDateTime(sp, 2026, 12, 10, 22),
      );
    },
  );

  test(
    'atrasada e ainda dentro das 2h: o lembrete de atraso continua',
    () async {
      agora = tz.TZDateTime(sp, 2026, 12, 3, 21);
      await lembretes.reagendar(
        _semanal(4),
        ultimaAplicacao: DateTime(2026, 11, 26, 20),
      );
      expect(
        plugin.ativos[IdsLembrete.atraso]!.quando,
        tz.TZDateTime(sp, 2026, 12, 3, 22),
      );
      expect(
        plugin.ativos[IdsLembrete.aplicacao]!.quando,
        tz.TZDateTime(sp, 2026, 12, 10, 20),
      );
    },
  );

  test('diária: todo dia no horário', () async {
    final diaria = Tratamento(
      medicamento: 'Liraglutida',
      doseTexto: '0,6 mg',
      frequencia: Frequencia.diaria,
      horario: const TimeOfDayLocal(8, 0),
      inicio: DateTime(2026, 11, 1),
    );
    await lembretes.reagendar(
      diaria,
      ultimaAplicacao: DateTime(2026, 12, 1, 8, 5),
    );
    final a = plugin.ativos[IdsLembrete.aplicacao]!;
    expect(a.quando, tz.TZDateTime(sp, 2026, 12, 2, 8));
    expect(a.repetir, Repeticao.diaria);
    expect(
      plugin.ativos[IdsLembrete.atraso]!.quando,
      tz.TZDateTime(sp, 2026, 12, 2, 10),
    );
  });

  test('retorno agenda 2 lembretes: 2 dias antes e no dia, às 9h', () async {
    await lembretes.reagendar(
      _semanal(4),
      proximoRetorno: DateTime(2026, 12, 15),
    );
    final antes = plugin.ativos[IdsLembrete.retornoAntes]!;
    final noDia = plugin.ativos[IdsLembrete.retornoNoDia]!;
    expect(antes.quando, tz.TZDateTime(sp, 2026, 12, 13, 9));
    expect(antes.titulo, 'Consulta de retorno em 2 dias');
    expect(noDia.quando, tz.TZDateTime(sp, 2026, 12, 15, 9));
    expect(noDia.titulo, 'Consulta de retorno hoje');
    expect(plugin.ativos, hasLength(4));
  });

  test('retorno: lembretes que já passaram não são agendados', () async {
    await lembretes.reagendar(
      _semanal(4),
      proximoRetorno: DateTime(2026, 12, 2),
    );
    expect(plugin.ativos.containsKey(IdsLembrete.retornoAntes), isFalse);
    expect(
      plugin.ativos[IdsLembrete.retornoNoDia]!.quando,
      tz.TZDateTime(sp, 2026, 12, 2, 9),
    );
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
      expect(
        plugin.ativos[IdsLembrete.aplicacao]!.quando,
        tz.TZDateTime(sp, 2026, 12, 10, 20),
      );
    },
  );
}
