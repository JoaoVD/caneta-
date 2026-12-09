import 'package:caneta_plus/dominio/rotina.dart';
import 'package:caneta_plus/dominio/sugestao.dart';
import 'package:flutter_test/flutter_test.dart';

JsonRotina receitaTeste(String codigo, int proteina, {bool leve = false}) => {
  'codigo': codigo,
  'nome': 'Receita $codigo',
  'preparo': 'Preparo',
  'porcao': '1 prato',
  'minutos': 10,
  'proteina_g': proteina,
  'leve': leve,
  'ingredientes': ['Frango'],
  'momentos': ['almoco'],
};

JsonRotina respostaTeste({
  String estado = 'com_fome',
  String momento = 'almoco',
  bool premium = true,
  bool preferencias = true,
  bool restricaoDesconhecida = false,
  int? meta = 95,
  int proteinaHoje = 0,
  List<JsonRotina> registros = const [],
  List<JsonRotina>? sugestoes,
}) => {
  'estado': estado,
  'dia': '2026-12-09',
  'momento': momento,
  'premium': premium,
  'preferencias': preferencias,
  'restricao_desconhecida': restricaoDesconhecida,
  'meta_proteina': meta,
  'proteina_hoje': proteinaHoje,
  'registros_hoje': registros,
  'sugestoes':
      sugestoes ?? [receitaTeste('frango', 32), receitaTeste('sopa', 15)],
};

void main() {
  group('EstadoAgora', () {
    test('códigos iguais aos do banco e rótulos sem gênero', () {
      expect(
        [for (final e in EstadoAgora.values) e.codigo],
        ['bem', 'enjoo', 'sem_fome', 'com_fome'],
      );
      expect(
        [for (final e in EstadoAgora.values) e.rotulo],
        ['Bem', 'Com enjoo', 'Sem fome', 'Com fome'],
      );
      expect(EstadoAgora.doCodigo('sem_fome'), EstadoAgora.semFome);
    });

    test('cada estado tem um porquê curto e sem números de dose', () {
      for (final e in EstadoAgora.values) {
        expect(e.porque, isNotEmpty);
        expect(e.porque.length, lessThan(90));
        expect(e.porque, isNot(contains('mg')));
      }
    });
  });

  group('SugestaoDoMomento', () {
    test('lê a resposta do banco', () {
      final s = SugestaoDoMomento(respostaTeste());
      expect(s.estado, EstadoAgora.comFome);
      expect(s.momento, MomentoRefeicao.almoco);
      expect(s.dia, '2026-12-09');
      expect(s.premium, isTrue);
      expect(s.temPreferencias, isTrue);
      expect(s.restricaoDesconhecida, isFalse);
      expect(s.meta, 95);
      expect([for (final r in s.sugestoes) r.codigo], ['frango', 'sopa']);
      expect(s.sugestoes.first.proteina, 32);
    });

    test('ideia da vez: "Outra ideia" percorre a lista e volta ao começo', () {
      final s = SugestaoDoMomento(respostaTeste());
      expect(s.ideia(0)?.codigo, 'frango');
      expect(s.ideia(1)?.codigo, 'sopa');
      expect(s.ideia(2)?.codigo, 'frango');
      expect(SugestaoDoMomento(respostaTeste(sugestoes: [])).ideia(0), isNull);
    });

    test('proteína de hoje: servidor, com o registro do aparelho por cima', () {
      final s = SugestaoDoMomento(
        respostaTeste(
          proteinaHoje: 42,
          registros: [
            {
              'dia': '2026-12-09',
              'momento': 'cafe',
              'proteina_g': 32,
              'atualizado_em': '2026-12-09T11:00:00Z',
            },
            {
              'dia': '2026-12-09',
              'momento': 'lanche',
              'proteina_g': 10,
              'atualizado_em': '2026-12-09T12:00:00Z',
            },
          ],
        ),
      );
      expect(s.proteinaHoje(const {}), 42);
      final locais = {
        // mais novo que o do servidor: vale o do aparelho
        'refeicao:2026-12-09:cafe': {
          'momento': 'cafe',
          'proteina_g': 20,
          'atualizado_em': '2026-12-09T13:00:00Z',
        },
        // ainda não enviado
        'refeicao:2026-12-09:almoco': {
          'momento': 'almoco',
          'proteina_g': 15,
          'atualizado_em': '2026-12-09T15:00:00Z',
        },
        // outro dia não conta
        'refeicao:2026-12-08:almoco': {
          'momento': 'almoco',
          'proteina_g': 50,
          'atualizado_em': '2026-12-08T15:00:00Z',
        },
        'nausea:2026-12-09': true,
      };
      expect(s.proteinaHoje(locais), 20 + 10 + 15);
    });

    test('registro do momento: no servidor ou no aparelho', () {
      final s = SugestaoDoMomento(respostaTeste());
      expect(s.registroDoMomento(const {}), isNull);
      final locais = {
        'refeicao:2026-12-09:almoco': {
          'momento': 'almoco',
          'resultado': 'sugerida',
          'receita_codigo': 'frango',
          'proteina_g': 32,
          'atualizado_em': '2026-12-09T15:00:00Z',
        },
      };
      expect(s.registroDoMomento(locais)?['receita_codigo'], 'frango');
    });
  });
}
