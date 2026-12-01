import 'dart:convert';

import 'package:caneta_plus/dados/local/banco.dart';
import 'package:caneta_plus/dados/repositorios/conteudo_repositorio.dart';
import 'package:caneta_plus/dominio/alarmes.dart';
import 'package:flutter_test/flutter_test.dart';

import 'conteudo_falso.dart';

List<(String, String, int)> _tuplas(List<SinalAlarme> l) => [
  for (final s in l) (s.codigo, s.texto, s.ordem),
];

/// Seeds de `20261130000007_preferencias_conteudo.sql`.
const _seedSinais = [
  ('dor_abdominal_forte', 'Dor forte na barriga que não passa', 1),
  ('vomitos_sem_hidratar', 'Vômitos que impedem beber líquidos', 2),
  ('dor_febre_ictericia', 'Dor forte com febre ou pele amarelada', 3),
];
const _seedParametros = {
  'agua_ml_por_kg': 35.0,
  'agua_ml_min': 1500.0,
  'agua_ml_max': 3500.0,
};

void main() {
  late BancoLocal banco;
  late ConteudoRemotoFalso remoto;
  late ConteudoRepositorio repo;

  setUp(() {
    banco = BancoLocal.emMemoria(pacienteAtual: () => 'u1');
    remoto = ConteudoRemotoFalso();
    repo = ConteudoRepositorio(banco, remoto);
  });
  tearDown(() => banco.close());

  test('cópia embutida idêntica ao seed do servidor', () {
    expect(_tuplas(sinaisAlarmeEmbutidos), _seedSinais);
    expect(parametrosEmbutidos, _seedParametros);
  });

  group('online', () {
    test('sinais vêm do servidor, em ordem, e ficam no cache', () async {
      remoto.sinais = [
        {'codigo': 'b', 'texto': 'Segundo', 'ordem': 2},
        {'codigo': 'a', 'texto': 'Primeiro', 'ordem': 1},
      ];
      expect(_tuplas(await repo.sinaisAlarme()), [
        ('a', 'Primeiro', 1),
        ('b', 'Segundo', 2),
      ]);
      expect(await banco.lerCache(ConteudoRepositorio.chaveSinais), isNotNull);
      remoto.erro = Exception('offline');
      expect(_tuplas(await repo.sinaisAlarme()), [
        ('a', 'Primeiro', 1),
        ('b', 'Segundo', 2),
      ]);
    });

    test(
      'parâmetros vêm do servidor (número ou texto) e ficam no cache',
      () async {
        remoto.parametrosServidor = [
          {'chave': 'agua_ml_por_kg', 'valor': 30},
          {'chave': 'agua_ml_min', 'valor': '1200.5'},
        ];
        expect(await repo.parametros(), {
          'agua_ml_por_kg': 30.0,
          'agua_ml_min': 1200.5,
        });
        remoto.erro = Exception('offline');
        expect(await repo.parametros(), {
          'agua_ml_por_kg': 30.0,
          'agua_ml_min': 1200.5,
        });
      },
    );

    test('atualizar grava os dois no cache (chaves globais)', () async {
      remoto.sinais = [
        {'codigo': 'x', 'texto': 'X', 'ordem': 1},
      ];
      remoto.parametrosServidor = [
        {'chave': 'agua_ml_min', 'valor': 1000},
      ];
      await repo.atualizar();
      expect(jsonDecode((await banco.lerCache('conteudo:sinais_alarme'))!), [
        {'codigo': 'x', 'texto': 'X', 'ordem': 1},
      ]);
      expect(jsonDecode((await banco.lerCache('conteudo:parametros'))!), {
        'agua_ml_min': 1000.0,
      });
      expect(_tuplas(await repo.sinaisAlarmeSalvos()), [('x', 'X', 1)]);
    });

    test('lista vazia ou inválida do servidor não apaga a cópia', () async {
      await banco.gravarCache(
        ConteudoRepositorio.chaveSinais,
        jsonEncode([
          {'codigo': 'x', 'texto': 'X', 'ordem': 1},
        ]),
      );
      remoto.sinais = const [];
      expect(_tuplas(await repo.sinaisAlarme()), [('x', 'X', 1)]);
      remoto.sinais = [
        {'codigo': 'y', 'ordem': 1},
      ];
      expect(_tuplas(await repo.sinaisAlarme()), [('x', 'X', 1)]);
    });
  });

  group('offline', () {
    setUp(() => remoto.erro = Exception('offline'));

    test('com cópia: devolve a última cópia', () async {
      await banco.gravarCache(
        ConteudoRepositorio.chaveSinais,
        jsonEncode([
          {'codigo': 'x', 'texto': 'X', 'ordem': 1},
        ]),
      );
      await banco.gravarCache(
        ConteudoRepositorio.chaveParametros,
        jsonEncode({'agua_ml_min': 1000}),
      );
      expect(_tuplas(await repo.sinaisAlarme()), [('x', 'X', 1)]);
      expect(await repo.parametros(), {'agua_ml_min': 1000.0});
    });

    test('sem cópia: usa a cópia embutida, sem lançar erro', () async {
      expect(_tuplas(await repo.sinaisAlarme()), _seedSinais);
      expect(await repo.parametros(), _seedParametros);
      await repo.atualizar();
      expect(_tuplas(await repo.sinaisAlarmeSalvos()), _seedSinais);
      expect(await repo.observarSinaisAlarme().first, hasLength(3));
    });

    test('cópia corrompida: usa a cópia embutida', () async {
      await banco.gravarCache(ConteudoRepositorio.chaveSinais, '{quebrado');
      await banco.gravarCache(ConteudoRepositorio.chaveParametros, '[1]');
      expect(_tuplas(await repo.sinaisAlarme()), _seedSinais);
      expect(await repo.parametros(), _seedParametros);
    });

    test('servidor que não responde: desiste e usa a cópia', () async {
      final lento = ConteudoRepositorio(
        banco,
        _RemotoParado(),
        limite: const Duration(milliseconds: 20),
      );
      expect(_tuplas(await lento.sinaisAlarme()), _seedSinais);
    });
  });

  test('parâmetros observados: a cópia, completada pela embutida', () async {
    final valores = repo.observarParametros();
    expect(await valores.first, _seedParametros);
    await banco.gravarCache(
      ConteudoRepositorio.chaveParametros,
      jsonEncode({'agua_ml_min': 1000, 'agua_ml_por_kg': 30}),
    );
    expect(await repo.observarParametros().first, {
      'agua_ml_por_kg': 30.0,
      'agua_ml_min': 1000.0,
      'agua_ml_max': 3500.0,
    });
  });
}

class _RemotoParado implements ConteudoRemoto {
  @override
  Future<List<Map<String, Object?>>> sinaisAlarme() =>
      Future.delayed(const Duration(minutes: 1), () => const []);

  @override
  Future<List<Map<String, Object?>>> parametros() =>
      Future.delayed(const Duration(minutes: 1), () => const []);
}
