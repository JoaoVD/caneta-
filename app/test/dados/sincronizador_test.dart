import 'dart:async';
import 'dart:io';

import 'package:drift/native.dart';

import 'package:caneta_plus/dados/local/banco.dart';
import 'package:caneta_plus/dados/sync/mapeamento.dart';
import 'package:caneta_plus/dados/sync/remoto.dart';
import 'package:caneta_plus/dados/sync/sincronizador.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;
import 'package:caneta_plus/dominio/modelos.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class RemotoFalso extends Mock implements Remoto {}

const _paciente = '11111111-1111-4111-8111-111111111111';
const _outro = '22222222-2222-4222-8222-222222222222';
const _id1 = 'aaaaaaaa-0000-4000-8000-000000000001';
const _id2 = 'aaaaaaaa-0000-4000-8000-000000000002';
const _id3 = 'aaaaaaaa-0000-4000-8000-000000000003';

/// Banco cuja leitura da linha falha com um erro local transitório.
class _BancoFragil extends BancoLocal {
  _BancoFragil(String Function() dono)
    : super(NativeDatabase.memory(), pacienteAtual: dono);

  @override
  Future<Object?> linhaAtual(String tabela, String id) =>
      throw const FileSystemException('disco ocupado');
}

void main() {
  late BancoLocal banco;
  late RemotoFalso remoto;
  late Sincronizador sync;
  var atual = _paciente;

  setUp(() {
    atual = _paciente;
    banco = BancoLocal.emMemoria(pacienteAtual: () => atual);
    remoto = RemotoFalso();
    when(
      () => remoto.upsert(any(), any(), onConflict: any(named: 'onConflict')),
    ).thenAnswer((_) async {});
    when(() => remoto.excluir(any(), any())).thenAnswer((_) async {});
    sync = Sincronizador(banco, remoto, pacienteAtual: () => atual);
  });

  tearDown(() => banco.close());

  Future<void> agua(String id, int ml, {int hora = 10}) => banco.salvarAgua(
    id: id,
    registradoEm: DateTime.utc(2026, 12, 1, hora),
    ml: ml,
  );

  group('envio', () {
    test('registro entra na fila e é enviado; fila esvazia e linha fica sincronizada', () async {
      await agua(_id1, 250);
      expect(await banco.contarFila(), 1);

      final r = await sync.sincronizar();

      expect((r.enviados, r.pendentes, r.falhas), (1, 0, 0));
      verify(() => remoto.upsert('agua', any(), onConflict: 'id')).called(1);
      expect((await banco.todasAgua()).single.sincronizado, isTrue);
    });

    test(
      'mapeia JSON: snake_case, enum do banco, data YYYY-MM-DD, timestamp UTC',
      () async {
        await banco.salvarAplicacao(
          id: _id1,
          aplicadaEm: DateTime.utc(2026, 12, 4, 2, 30),
          doseTexto: '0,5 mg',
          local: LocalAplicacao.coxaEsq,
        );
        await banco.salvarPeso(
          id: _id2,
          medidoEm: DateTime(2026, 3, 5),
          pesoKg: 82.4,
          cinturaCm: null,
        );
        await sync.sincronizar();

        final linhas = [
          verify(
            () => remoto.upsert('aplicacoes', captureAny(), onConflict: 'id'),
          ).captured.single,
          verify(
            () => remoto.upsert(
              'pesos',
              captureAny(),
              onConflict: 'paciente_id,medido_em',
            ),
          ).captured.single,
        ].cast<Map<String, dynamic>>();
        expect(linhas[0], {
          'id': _id1,
          'paciente_id': _paciente,
          'aplicada_em': '2026-12-04T02:30:00.000Z',
          'dose_texto': '0,5 mg',
          'local': 'coxa_esq',
        });
        expect(linhas[1], {
          'id': _id2,
          'paciente_id': _paciente,
          'medido_em': '2026-03-05',
          'peso_kg': 82.4,
          'cintura_cm': null,
        });
      },
    );

    test(
      'o mesmo item enviado duas vezes resulta em upsert com o mesmo id',
      () async {
        await agua(_id1, 250);
        var tentativa = 0;
        when(
          () =>
              remoto.upsert(any(), any(), onConflict: any(named: 'onConflict')),
        ).thenAnswer((_) async {
          // 1ª: o servidor grava mas a resposta se perde (rede cai).
          if (tentativa++ == 0) throw const ErroRede('resposta perdida');
        });

        final r1 = await sync.sincronizar();
        expect((r1.enviados, r1.pendentes), (0, 1));
        final r2 = await sync.sincronizar();
        expect((r2.enviados, r2.pendentes), (1, 0));

        final linhas = verify(
          () => remoto.upsert('agua', captureAny(), onConflict: 'id'),
        ).captured.cast<Map<String, dynamic>>();
        expect(linhas, hasLength(2));
        expect(linhas[0]['id'], _id1);
        expect(linhas[1]['id'], _id1);
      },
    );

    test(
      'sintomas usa onConflict paciente_id,dia e envia a data sem hora',
      () async {
        await banco.salvarSintoma(dia: DateTime(2026, 12, 1), nausea: 2);
        await sync.sincronizar();
        final linha =
            verify(
                  () => remoto.upsert(
                    'sintomas',
                    captureAny(),
                    onConflict: 'paciente_id,dia',
                  ),
                ).captured.single
                as Map<String, dynamic>;
        expect(linha['dia'], '2026-12-01');
        expect(linha['nausea'], 2);
        expect(linha['vomito'], isNull);
        expect(linha['alarmes'], <String>[]);
      },
    );
  });

  test('onConflict: um por dia em sintomas e pesos; id nos demais', () {
    expect(onConflictDe(NomeTabela.sintomas), 'paciente_id,dia');
    expect(onConflictDe(NomeTabela.pesos), 'paciente_id,medido_em');
    expect(onConflictDe(NomeTabela.aplicacoes), 'id');
    expect(onConflictDe(NomeTabela.agua), 'id');
  });

  group('erros', () {
    test(
      'rede cai no 2º item: 1 enviado, 2 pendentes, ordem preservada',
      () async {
        await agua(_id1, 100);
        await agua(_id2, 200);
        await agua(_id3, 300);
        when(
          () =>
              remoto.upsert(any(), any(), onConflict: any(named: 'onConflict')),
        ).thenAnswer((i) async {
          if ((i.positionalArguments[1] as Map)['id'] == _id2) {
            throw const ErroRede('sem sinal');
          }
        });

        final r = await sync.sincronizar();

        expect((r.enviados, r.pendentes, r.falhas), (1, 2, 0));
        final fila = await banco.filaOrdenada();
        expect(fila.map((f) => f.registroId), [_id2, _id3]);
        expect(fila.first.tentativas, 0, reason: 'rede não conta tentativa');
        verifyNever(
          () => remoto.upsert(
            'agua',
            any(that: containsPair('id', _id3)),
            onConflict: 'id',
          ),
        );
      },
    );

    test('erro permanente não trava a fila', () async {
      await agua(_id1, 100);
      await agua(_id2, 200);
      when(
        () => remoto.upsert(any(), any(), onConflict: any(named: 'onConflict')),
      ).thenAnswer((i) async {
        if ((i.positionalArguments[1] as Map)['id'] == _id1) {
          throw const ErroPermanente('23514', 'check violado');
        }
      });

      final r = await sync.sincronizar();

      expect((r.enviados, r.pendentes, r.falhas), (1, 1, 1));
      final fila = await banco.filaOrdenada();
      expect(fila.single.registroId, _id1);
      expect(fila.single.tentativas, 1);
    });

    test(
      'após 5 tentativas o item vai para FalhasSync e sai da fila',
      () async {
        await agua(_id1, 100);
        when(
          () =>
              remoto.upsert(any(), any(), onConflict: any(named: 'onConflict')),
        ).thenThrow(const ErroPermanente('42501', 'RLS'));

        for (var i = 1; i <= 4; i++) {
          final r = await sync.sincronizar();
          expect(r.pendentes, 1, reason: 'tentativa $i');
          expect(await banco.falhas(), isEmpty);
        }
        final r = await sync.sincronizar();

        expect((r.enviados, r.pendentes, r.falhas), (0, 0, 1));
        final falhas = await banco.falhas();
        expect(falhas, hasLength(1));
        expect(falhas.single.tabela, 'agua');
        expect(falhas.single.registroId, _id1);
        expect(falhas.single.erro, contains('42501'));
        expect((await banco.todasAgua()).single.sincronizado, isFalse);
      },
    );

    test(
      'item que não monta o envio (erro local) é permanente e não trava a fila',
      () async {
        await banco
            .into(banco.fila)
            .insert(
              FilaCompanion.insert(
                pacienteId: _paciente,
                tabela: 'tabela_inexistente',
                registroId: 'x',
                operacao: 'upsert',
                criadoEm: DateTime.utc(2026, 12, 1),
              ),
            );
        await agua(_id1, 100);

        final r = await sync.sincronizar();

        expect((r.enviados, r.falhas, r.pendentes), (1, 1, 1));
        expect((await banco.filaOrdenada()).single.tentativas, 1);
      },
    );

    test('erro local que não é de programação continua transitório', () async {
      final fragil = _BancoFragil(() => atual);
      addTearDown(fragil.close);
      await fragil.salvarAgua(
        id: _id1,
        registradoEm: DateTime.utc(2026, 12, 1, 10),
        ml: 100,
      );
      final s = Sincronizador(fragil, remoto, pacienteAtual: () => atual);

      final r = await s.sincronizar();

      expect((r.enviados, r.falhas, r.pendentes), (0, 0, 1));
      expect(await fragil.falhas(), isEmpty);
      expect((await fragil.filaOrdenada()).single.tentativas, 0);
    });

    test(
      'rejeição do servidor com código de dado (22P02) não trava a fila',
      () async {
        await agua(_id1, 100);
        await agua(_id2, 200);
        when(
          () =>
              remoto.upsert(any(), any(), onConflict: any(named: 'onConflict')),
        ).thenAnswer((i) async {
          if ((i.positionalArguments[1] as Map)['id'] == _id1) {
            throw classificarErro(
              PostgrestException(message: 'm', code: '22P02'),
            );
          }
        });
        final r = await sync.sincronizar();
        expect((r.enviados, r.falhas, r.pendentes), (1, 1, 1));
      },
    );

    test('sintoma recusado por gatilho com P0001 (alarme desconhecido) soma '
        'tentativa e não trava os registros seguintes', () async {
      final idSintoma = await banco.salvarSintoma(
        dia: DateTime(2026, 12, 1),
        alarmes: const ['codigo_antigo'],
      );
      await agua(_id1, 100);
      when(
        () => remoto.upsert(any(), any(), onConflict: any(named: 'onConflict')),
      ).thenAnswer((i) async {
        if (i.positionalArguments[0] == NomeTabela.sintomas) {
          throw classificarErro(
            PostgrestException(
              message: 'sinal de alarme desconhecido',
              code: 'P0001',
            ),
          );
        }
      });

      final r = await sync.sincronizar();

      expect((r.enviados, r.falhas, r.pendentes), (1, 1, 1));
      final fila = await banco.filaOrdenada();
      expect(fila.single.registroId, idSintoma);
      expect(fila.single.tentativas, 1);
      verify(
        () => remoto.upsert(
          NomeTabela.agua,
          any(),
          onConflict: any(named: 'onConflict'),
        ),
      ).called(1);
    });
  });

  group('dono do registro', () {
    test('troca de conta: nada do paciente A é enviado como B', () async {
      await agua(_id1, 100);
      await banco.salvarSintoma(dia: DateTime(2026, 12, 1), nausea: 2);
      atual = _outro;

      final r = await sync.sincronizar();

      expect((r.enviados, r.pendentes), (0, 0));
      verifyNever(
        () => remoto.upsert(any(), any(), onConflict: any(named: 'onConflict')),
      );
      expect(
        await banco.todasAgua(),
        isEmpty,
        reason: 'UI só vê o paciente atual',
      );
      expect(await banco.contarFila(), 2, reason: 'A continua pendente');

      atual = _paciente; // A volta: o que ficou pendente é enviado como A
      final r2 = await sync.sincronizar();
      expect(r2.enviados, 2);
      final linhas = verify(
        () => remoto.upsert(
          any(),
          captureAny(),
          onConflict: any(named: 'onConflict'),
        ),
      ).captured.cast<Map<String, dynamic>>();
      expect(linhas.map((l) => l['paciente_id']), everyElement(_paciente));
    });

    test('sintoma do mesmo dia para outro paciente é outro registro', () async {
      final a = await banco.salvarSintoma(
        dia: DateTime(2026, 12, 1),
        nausea: 1,
      );
      atual = _outro;
      final b = await banco.salvarSintoma(
        dia: DateTime(2026, 12, 1),
        nausea: 2,
      );
      expect(b, isNot(a));
    });
  });

  group('exclusão com envio incerto', () {
    test('upsert chegou ao servidor mas a resposta se perdeu: excluir ainda envia o delete', () async {
      await agua(_id1, 100);
      when(
        () => remoto.upsert(any(), any(), onConflict: any(named: 'onConflict')),
      ).thenThrow(const ErroRede('resposta perdida'));
      await sync.sincronizar();

      await banco.excluir('agua', _id1);
      expect(await banco.contarFila(), 1);

      when(
        () => remoto.upsert(any(), any(), onConflict: any(named: 'onConflict')),
      ).thenAnswer((_) async {});
      final r = await sync.sincronizar();

      expect(r.enviados, 1);
      verify(() => remoto.excluir('agua', _id1)).called(1);
    });

    test(
      'excluir enquanto o upsert aguarda a rede também envia o delete',
      () async {
        await agua(_id1, 100);
        final liberar = Completer<void>();
        when(
          () =>
              remoto.upsert(any(), any(), onConflict: any(named: 'onConflict')),
        ).thenAnswer((_) => liberar.future);
        final envio = sync.sincronizar();
        await Future<void>.delayed(const Duration(milliseconds: 50));

        await banco.excluir('agua', _id1);
        liberar.complete();
        await envio;
        await sync.sincronizar();

        verify(() => remoto.excluir('agua', _id1)).called(1);
      },
    );
  });

  group('coalescência da fila', () {
    test('sintoma do mesmo dia editado offline duas vezes: um upsert com valores mais recentes', () async {
      await banco.salvarSintoma(
        dia: DateTime(2026, 12, 1),
        nausea: 1,
        nota: 'a',
      );
      await banco.salvarSintoma(
        dia: DateTime(2026, 12, 1),
        nausea: 3,
        azia: 2,
        nota: 'b',
        alarmes: ['vomito_persistente'],
      );
      expect(await banco.contarFila(), 1);

      await sync.sincronizar();

      final linha =
          verify(
                () => remoto.upsert(
                  'sintomas',
                  captureAny(),
                  onConflict: 'paciente_id,dia',
                ),
              ).captured.single
              as Map<String, dynamic>;
      expect(linha['nausea'], 3);
      expect(linha['azia'], 2);
      expect(linha['nota'], 'b');
      expect(linha['alarmes'], ['vomito_persistente']);
    });

    test('mesmo registro editado duas vezes mantém um item só', () async {
      await agua(_id1, 100);
      await agua(_id1, 400);
      expect(await banco.contarFila(), 1);
      await sync.sincronizar();
      final linha =
          verify(() => remoto.upsert('agua', captureAny(), onConflict: 'id'))
                  .captured
                  .single
              as Map<String, dynamic>;
      expect(linha['ml'], 400);
    });

    test(
      'excluir após criar (nunca sincronizado): remove local e não envia nada',
      () async {
        await agua(_id1, 100);
        await banco.excluir('agua', _id1);

        expect(await banco.contarFila(), 0);
        expect(await banco.todasAgua(), isEmpty);
        final r = await sync.sincronizar();
        expect(r.enviados, 0);
        verifyNever(
          () =>
              remoto.upsert(any(), any(), onConflict: any(named: 'onConflict')),
        );
        verifyNever(() => remoto.excluir(any(), any()));
      },
    );

    test(
      'excluir após edição de linha já sincronizada: só o delete é enviado',
      () async {
        await agua(_id1, 100);
        await sync.sincronizar();
        clearInteractions(remoto);

        await agua(_id1, 500); // edição pendente
        await banco.excluir('agua', _id1);
        expect(await banco.contarFila(), 1);

        final r = await sync.sincronizar();

        expect(r.enviados, 1);
        verify(() => remoto.excluir('agua', _id1)).called(1);
        verifyNever(
          () =>
              remoto.upsert(any(), any(), onConflict: any(named: 'onConflict')),
        );
        expect(await banco.todasAgua(), isEmpty);
      },
    );

    test(
      'edição durante o envio não se perde e a linha continua pendente',
      () async {
        await agua(_id1, 100);
        when(
          () =>
              remoto.upsert(any(), any(), onConflict: any(named: 'onConflict')),
        ).thenAnswer((_) async {
          await agua(_id1, 999);
        });

        final r = await sync.sincronizar();
        expect(r.pendentes, 1);
        expect((await banco.todasAgua()).single.sincronizado, isFalse);

        when(
          () =>
              remoto.upsert(any(), any(), onConflict: any(named: 'onConflict')),
        ).thenAnswer((_) async {});
        await sync.sincronizar();
        final ultima =
            verify(() => remoto.upsert('agua', captureAny(), onConflict: 'id'))
                    .captured
                    .last
                as Map<String, dynamic>;
        expect(ultima['ml'], 999);
      },
    );
  });

  test(
    'sincronizar concorrente: a segunda chamada só devolve os pendentes',
    () async {
      await agua(_id1, 100);
      await agua(_id2, 200);
      final liberar = Completer<void>();
      when(
        () => remoto.upsert(any(), any(), onConflict: any(named: 'onConflict')),
      ).thenAnswer((_) => liberar.future);

      final primeira = sync.sincronizar();
      await Future<void>.delayed(const Duration(milliseconds: 50));
      final segunda = await sync.sincronizar();

      expect((segunda.enviados, segunda.pendentes), (0, 2));
      liberar.complete();
      final r = await primeira;
      expect(r.enviados, 2);
      verify(() => remoto.upsert('agua', any(), onConflict: 'id')).called(2);
    },
  );
}
