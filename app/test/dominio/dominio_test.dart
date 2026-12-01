import 'package:flutter_test/flutter_test.dart';
import 'package:caneta_plus/dominio/alarmes.dart';
import 'package:caneta_plus/dominio/datas.dart';
import 'package:caneta_plus/dominio/meta_agua.dart';
import 'package:caneta_plus/dominio/modelos.dart';
import 'package:caneta_plus/dominio/proxima_aplicacao.dart';
import 'package:caneta_plus/dominio/rodizio.dart';

Tratamento semanalQuinta() => Tratamento(
  medicamento: 'x',
  doseTexto: 'conforme receita',
  frequencia: Frequencia.semanal,
  diaSemana: 4,
  horario: const TimeOfDayLocal(20, 0),
  inicio: DateTime(2026, 11, 30),
);

Tratamento diaria() => Tratamento(
  medicamento: 'x',
  doseTexto: 'conforme receita',
  frequencia: Frequencia.diaria,
  horario: const TimeOfDayLocal(8, 0),
  inicio: DateTime(2026, 11, 1),
);

void main() {
  group('datas', () {
    test('diaSemanaBanco: domingo 0, segunda 1, sábado 6', () {
      expect(diaSemanaBanco(DateTime(2026, 11, 29)), 0);
      expect(diaSemanaBanco(DateTime(2026, 11, 30)), 1);
      expect(diaSemanaBanco(DateTime(2026, 12, 5)), 6);
    });
    test('mesmoDia e soData', () {
      expect(
        mesmoDia(DateTime(2026, 1, 1, 0, 1), DateTime(2026, 1, 1, 23)),
        true,
      );
      expect(
        mesmoDia(DateTime(2026, 1, 1, 23), DateTime(2026, 1, 2, 1)),
        false,
      );
      expect(soData(DateTime(2026, 1, 1, 15, 3)), DateTime(2026, 1, 1));
    });

    test('soData e mesmoDia convertem UTC para o fuso do aparelho', () {
      // 02:30 UTC de 04/12 é quinta 23:30 em America/Sao_Paulo. O app roda com o
      // fuso do aparelho; aqui só garantimos que o UTC passa por toLocal().
      final utc = DateTime.utc(2026, 12, 4, 2, 30);
      expect(soData(utc), soData(utc.toLocal()));
      expect(mesmoDia(utc, utc.toLocal()), isTrue);
      expect(soData(utc).isUtc, isFalse);
    });
  });

  group('eMaiorDeIdade', () {
    test('um dia antes de completar 18', () {
      expect(
        eMaiorDeIdade(DateTime(2008, 12, 31), DateTime(2026, 12, 30)),
        false,
      );
    });
    test('no dia em que completa 18', () {
      expect(
        eMaiorDeIdade(DateTime(2008, 12, 31), DateTime(2026, 12, 31)),
        true,
      );
    });
    test('29/02 vira 28/02 em ano não bissexto', () {
      expect(
        eMaiorDeIdade(DateTime(2008, 2, 29), DateTime(2026, 2, 28)),
        false,
      );
      expect(eMaiorDeIdade(DateTime(2008, 2, 29), DateTime(2026, 3, 1)), true);
    });
    test('hoje 29/02 bissexto: limite 29/02 de 18 anos antes', () {
      expect(
        eMaiorDeIdade(DateTime(2008, 2, 29), DateTime(2026, 2, 28)),
        false,
      );
      expect(
        eMaiorDeIdade(DateTime(2012, 2, 29), DateTime(2030, 2, 28)),
        false,
      );
      expect(eMaiorDeIdade(DateTime(2012, 2, 28), DateTime(2030, 2, 28)), true);
    });
  });

  group('proximaAplicacao semanal (quinta 20h)', () {
    test('terça, sem aplicação, início na segunda → quinta 3/12 20h', () {
      expect(
        proximaAplicacao(semanalQuinta(), agora: DateTime(2026, 12, 1, 10)),
        DateTime(2026, 12, 3, 20),
      );
    });
    test('quinta antes do horário → hoje 20h', () {
      expect(
        proximaAplicacao(semanalQuinta(), agora: DateTime(2026, 12, 3, 18)),
        DateTime(2026, 12, 3, 20),
      );
    });
    test('aplicou quinta 23h30, sexta → quinta 10/12 20h', () {
      expect(
        proximaAplicacao(
          semanalQuinta(),
          agora: DateTime(2026, 12, 4),
          ultimaAplicacao: DateTime(2026, 12, 3, 23, 30),
        ),
        DateTime(2026, 12, 10, 20),
      );
    });
    test('atrasada: quinta passou sem aplicação, sábado → quinta 3/12 20h', () {
      expect(
        proximaAplicacao(semanalQuinta(), agora: DateTime(2026, 12, 5, 9)),
        DateTime(2026, 12, 3, 20),
      );
    });
    test('atrasada com aplicação da semana anterior', () {
      expect(
        proximaAplicacao(
          semanalQuinta(),
          agora: DateTime(2026, 12, 5, 9),
          ultimaAplicacao: DateTime(2026, 11, 26, 20),
        ),
        DateTime(2026, 12, 3, 20),
      );
    });
    test('aplicação na quarta (um dia antes) vale para a semana', () {
      // Quinta passou; aplicou quarta 2/12 → próxima é 10/12.
      expect(
        proximaAplicacao(
          semanalQuinta(),
          agora: DateTime(2026, 12, 4, 9),
          ultimaAplicacao: DateTime(2026, 12, 2, 20),
        ),
        DateTime(2026, 12, 10, 20),
      );
      // Ainda na quarta à noite, depois de aplicar → 10/12.
      expect(
        proximaAplicacao(
          semanalQuinta(),
          agora: DateTime(2026, 12, 2, 22),
          ultimaAplicacao: DateTime(2026, 12, 2, 20),
        ),
        DateTime(2026, 12, 10, 20),
      );
    });
    test('antes do início → primeira ocorrência em/após o início', () {
      expect(
        proximaAplicacao(semanalQuinta(), agora: DateTime(2026, 11, 20, 10)),
        DateTime(2026, 12, 3, 20),
      );
    });
    test('início na própria quinta → quinta do início', () {
      final t = Tratamento(
        medicamento: 'x',
        doseTexto: 'd',
        frequencia: Frequencia.semanal,
        diaSemana: 4,
        horario: const TimeOfDayLocal(20, 0),
        inicio: DateTime(2026, 12, 3),
      );
      expect(
        proximaAplicacao(t, agora: DateTime(2026, 12, 1)),
        DateTime(2026, 12, 3, 20),
      );
    });
    test('domingo (0) funciona', () {
      final t = Tratamento(
        medicamento: 'x',
        doseTexto: 'd',
        frequencia: Frequencia.semanal,
        diaSemana: 0,
        horario: const TimeOfDayLocal(9, 0),
        inicio: DateTime(2026, 11, 1),
      );
      expect(
        proximaAplicacao(
          t,
          agora: DateTime(2026, 11, 30, 10),
          ultimaAplicacao: DateTime(2026, 11, 29, 9),
        ),
        DateTime(2026, 12, 6, 9),
      );
    });
  });

  group('proximaAplicacao diária (8h)', () {
    test('9h sem aplicação hoje → hoje 8h (atrasada)', () {
      expect(
        proximaAplicacao(diaria(), agora: DateTime(2026, 12, 1, 9)),
        DateTime(2026, 12, 1, 8),
      );
    });
    test('6h sem aplicação hoje → hoje 8h', () {
      expect(
        proximaAplicacao(diaria(), agora: DateTime(2026, 12, 1, 6)),
        DateTime(2026, 12, 1, 8),
      );
    });
    test('com aplicação hoje → amanhã 8h', () {
      expect(
        proximaAplicacao(
          diaria(),
          agora: DateTime(2026, 12, 1, 9),
          ultimaAplicacao: DateTime(2026, 12, 1, 8, 5),
        ),
        DateTime(2026, 12, 2, 8),
      );
    });
    test('virada de mês', () {
      expect(
        proximaAplicacao(
          diaria(),
          agora: DateTime(2026, 12, 31, 9),
          ultimaAplicacao: DateTime(2026, 12, 31, 8),
        ),
        DateTime(2027, 1, 1, 8),
      );
    });
  });

  group('proximoLocal', () {
    test('sem histórico → abdomeEsq', () {
      expect(proximoLocal([]), LocalAplicacao.abdomeEsq);
    });
    test('após abdomeDir → coxaEsq', () {
      expect(
        proximoLocal([LocalAplicacao.abdomeDir, LocalAplicacao.abdomeEsq]),
        LocalAplicacao.coxaEsq,
      );
    });
    test('após bracoDir → abdomeEsq', () {
      expect(proximoLocal([LocalAplicacao.bracoDir]), LocalAplicacao.abdomeEsq);
    });
    test('valores de banco e rótulos', () {
      expect(LocalAplicacao.abdomeEsq.valorBanco, 'abdome_esq');
      expect(LocalAplicacao.bracoDir.valorBanco, 'braco_dir');
      expect(LocalAplicacao.values.map((e) => e.rotulo).toList(), [
        'Abdome esq.',
        'Abdome dir.',
        'Coxa esq.',
        'Coxa dir.',
        'Braço esq.',
        'Braço dir.',
      ]);
    });
  });

  group('metaAguaMl', () {
    int meta(double kg) =>
        metaAguaMl(pesoKg: kg, mlPorKg: 35, minMl: 1500, maxMl: 3500);
    test('70 kg → 2500', () => expect(meta(70), 2500));
    test('arredonda para baixo: 2449 → 2400', () {
      expect(
        metaAguaMl(pesoKg: 69.97, mlPorKg: 35, minMl: 1500, maxMl: 3500),
        2400,
      );
    });
    test('30 kg → mínimo 1500', () => expect(meta(30), 1500));
    test('120 kg → máximo 3500', () => expect(meta(120), 3500));
  });

  group('alarmes', () {
    test('exigeAtendimento', () {
      expect(exigeAtendimento([]), false);
      expect(exigeAtendimento(['dor_abdominal_intensa']), true);
    });
    test('texto fixo', () {
      expect(
        textoAlarme,
        'Procure atendimento médico agora. Seu médico vinculado também será avisado.',
      );
    });
    test('sugerirModoNausea', () {
      expect(sugerirModoNausea(2), true);
      expect(sugerirModoNausea(3), true);
      expect(sugerirModoNausea(1), false);
      expect(sugerirModoNausea(0), false);
      expect(sugerirModoNausea(null), false);
    });
  });
}
