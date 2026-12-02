import 'package:caneta_plus/dominio/lembretes_habitos.dart';
import 'package:caneta_plus/notificacoes/lembretes.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest.dart' as dados_fuso;
import 'package:timezone/timezone.dart' as tz;

import 'plugin_falso.dart';

void main() {
  late PluginFalso plugin;
  late Lembretes lembretes;
  late tz.Location fuso;

  final preferencias = PreferenciasLembretesHabitos(
    agua: HorariosLembrete(ativo: true, minutos: [480, 720]),
    refeicoes: HorariosLembrete(ativo: true, minutos: [450, 720, 1140]),
  );

  setUpAll(dados_fuso.initializeTimeZones);
  setUp(() {
    fuso = tz.getLocation('America/Sao_Paulo');
    plugin = PluginFalso();
    lembretes = Lembretes(
      plugin,
      fuso: () async => fuso,
      agora: () => tz.TZDateTime(fuso, 2026, 12, 2, 10),
    );
  });

  test(
    'plano gratuito agenda água diariamente, inclusive sem tratamento',
    () async {
      await lembretes.reagendar(null, habitos: preferencias);
      expect(plugin.ativos.values.map((n) => n.titulo), [
        TextosLembrete.aguaTitulo,
        TextosLembrete.aguaTitulo,
      ]);
      expect(plugin.ativos.values.map((n) => n.quando), [
        tz.TZDateTime(fuso, 2026, 12, 3, 8),
        tz.TZDateTime(fuso, 2026, 12, 2, 12),
      ]);
      expect(plugin.ativos.values.every((n) => n.repetirDiariamente), isTrue);
    },
  );

  test('refeições são agendadas só antes da validade confirmada', () async {
    final expira = tz.TZDateTime(fuso, 2026, 12, 3, 12);
    await lembretes.reagendar(null, habitos: preferencias, premiumAte: expira);
    final refeicoes = plugin.ativos.values.where(
      (n) => n.titulo == TextosLembrete.refeicaoTitulo,
    );
    expect(refeicoes.map((n) => n.quando), [
      tz.TZDateTime(fuso, 2026, 12, 2, 12),
      tz.TZDateTime(fuso, 2026, 12, 2, 19),
      tz.TZDateTime(fuso, 2026, 12, 3, 7, 30),
    ]);
    expect(refeicoes.any((n) => n.repetirDiariamente), isFalse);
    await lembretes.reagendar(null, habitos: preferencias);
    expect(
      plugin.ativos.values.any(
        (n) => n.titulo == TextosLembrete.refeicaoTitulo,
      ),
      isFalse,
    );
  });

  test(
    'usa até 24 refeições futuras e conserva o lembrete de retorno',
    () async {
      final seis = HorariosLembrete(
        ativo: true,
        minutos: [660, 720, 780, 840, 900, 960],
      );
      await lembretes.reagendar(
        null,
        proximoRetorno: DateTime(2026, 12, 5),
        habitos: PreferenciasLembretesHabitos(agua: seis, refeicoes: seis),
        premiumAte: tz.TZDateTime(fuso, 2027, 12, 2),
      );
      expect(
        plugin.ativos.values.where(
          (n) => n.titulo == TextosLembrete.refeicaoTitulo,
        ),
        hasLength(24),
      );
      expect(plugin.ativos[IdsLembrete.retornoNoDia], isNotNull);
    },
  );

  test('validação local ordena e descarta horários inválidos ou repetidos', () {
    final horarios = HorariosLembrete(
      ativo: true,
      minutos: [720, -1, 480, 720, 1440],
    );
    expect(horarios.minutos, [480, 720]);
    expect(horarios.ativo, isTrue);
    expect(HorariosLembrete(ativo: true, minutos: []).ativo, isFalse);
  });
}
