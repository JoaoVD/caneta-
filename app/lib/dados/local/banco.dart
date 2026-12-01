import 'dart:convert';

import 'package:caneta_plus/dados/local/tabelas.dart';
import 'package:caneta_plus/dominio/datas.dart';
import 'package:caneta_plus/dominio/modelos.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:uuid/uuid.dart';

part 'banco.g.dart';

/// Nomes das tabelas como no servidor.
abstract final class NomeTabela {
  static const aplicacoes = 'aplicacoes';
  static const sintomas = 'sintomas';
  static const pesos = 'pesos';
  static const agua = 'agua';
  static const refeicoes = 'registros_refeicao';
  static const treinos = 'registros_treino';
}

/// Banco local. Instantes são gravados em UTC (o drift devolve horário local);
/// datas (`dia`, `medidoEm`) são meia-noite local.
@DriftDatabase(
  tables: [Aplicacoes, Sintomas, Pesos, Agua, Fila, FalhasSync, Cache],
)
class BancoLocal extends _$BancoLocal {
  /// [pacienteAtual] dá o dono gravado em cada registro novo.
  BancoLocal(super.e, {required this._pacienteAtual});

  factory BancoLocal.emMemoria({required String Function() pacienteAtual}) =>
      BancoLocal(NativeDatabase.memory(), pacienteAtual: pacienteAtual);

  /// Banco do app, no arquivo `caneta_plus.sqlite` da pasta de documentos.
  factory BancoLocal.arquivo({required String Function() pacienteAtual}) =>
      BancoLocal(
        driftDatabase(name: 'caneta_plus'),
        pacienteAtual: pacienteAtual,
      );

  final String Function() _pacienteAtual;

  @override
  int get schemaVersion => 1;

  static const _uuid = Uuid();

  /// Novo id de registro (UUID v4) gerado no aparelho.
  static String novoId() => _uuid.v4();

  /// Apaga todas as linhas de todas as tabelas (registros, fila, falhas e
  /// cache). Usado ao sair da conta: nada do paciente fica no aparelho.
  Future<void> limparTudo() => transaction(() async {
    for (final tabela in allTables) {
      await delete(tabela).go();
    }
  });

  // ---- Registros: gravam a linha e enfileiram na mesma transação ----

  Future<void> salvarAplicacao({
    required String id,
    required DateTime aplicadaEm,
    required String doseTexto,
    required LocalAplicacao local,
  }) => transaction(() async {
    final existe = await _existe(aplicacoes, aplicacoes.id, id);
    await into(aplicacoes).insertOnConflictUpdate(
      AplicacoesCompanion.insert(
        id: id,
        pacienteId: _pacienteAtual(),
        aplicadaEm: aplicadaEm.toUtc(),
        doseTexto: doseTexto,
        local: local,
      ),
    );
    await _enfileirarUpsert(
      NomeTabela.aplicacoes,
      id,
      _pacienteAtual(),
      novo: !existe,
    );
  });

  /// Um sintoma por dia: se o dia já existe, reaproveita o id. Devolve o id.
  Future<String> salvarSintoma({
    required DateTime dia,
    int? nausea,
    int? vomito,
    int? intestinoPreso,
    int? azia,
    int? cansaco,
    int? tontura,
    int? faltaApetite,
    int? diarreia,
    List<String> alarmes = const [],
    String? nota,
  }) => transaction(() async {
    final d = soData(dia);
    final dono = _pacienteAtual();
    final atual =
        await (select(sintomas)
              ..where((s) => s.dia.equals(d) & s.pacienteId.equals(dono)))
            .getSingleOrNull();
    final id = atual?.id ?? novoId();
    await into(sintomas).insertOnConflictUpdate(
      SintomasCompanion.insert(
        id: id,
        pacienteId: dono,
        dia: d,
        nausea: Value(nausea),
        vomito: Value(vomito),
        intestinoPreso: Value(intestinoPreso),
        azia: Value(azia),
        cansaco: Value(cansaco),
        tontura: Value(tontura),
        faltaApetite: Value(faltaApetite),
        diarreia: Value(diarreia),
        alarmes: Value(alarmes),
        nota: Value(nota),
      ),
    );
    await _enfileirarUpsert(NomeTabela.sintomas, id, dono, novo: atual == null);
    return id;
  });

  /// Um peso por dia: se o dia já tem peso do paciente, a linha dele é
  /// substituída (mantém o id; o mais novo vale). Devolve o id gravado.
  Future<String> salvarPeso({
    required String id,
    required DateTime medidoEm,
    required double pesoKg,
    double? cinturaCm,
  }) => transaction(() async {
    final d = soData(medidoEm);
    final dono = _pacienteAtual();
    final doDia =
        await (select(pesos)
              ..where((p) => p.medidoEm.equals(d) & p.pacienteId.equals(dono))
              ..limit(1))
            .getSingleOrNull();
    final idFinal = doDia?.id ?? id;
    final existe = doDia != null || await _existe(pesos, pesos.id, idFinal);
    await into(pesos).insertOnConflictUpdate(
      PesosCompanion.insert(
        id: idFinal,
        pacienteId: dono,
        medidoEm: d,
        pesoKg: pesoKg,
        cinturaCm: Value(cinturaCm),
      ),
    );
    await _enfileirarUpsert(NomeTabela.pesos, idFinal, dono, novo: !existe);
    return idFinal;
  });

  Future<void> salvarAgua({
    required String id,
    required DateTime registradoEm,
    required int ml,
  }) => transaction(() async {
    final existe = await _existe(agua, agua.id, id);
    await into(agua).insertOnConflictUpdate(
      AguaCompanion.insert(
        id: id,
        pacienteId: _pacienteAtual(),
        registradoEm: registradoEm.toUtc(),
        ml: ml,
      ),
    );
    await _enfileirarUpsert(
      NomeTabela.agua,
      id,
      _pacienteAtual(),
      novo: !existe,
    );
  });

  /// Remove o registro localmente. Se ele nunca chegou ao servidor, nada é
  /// enviado; senão só o delete fica na fila.
  Future<void> excluir(String tabela, String id) => transaction(() async {
    final pendente = await _itemPendente(tabela, id);
    final dono =
        donoDe(await linhaAtual(tabela, id)) ??
        pendente?.pacienteId ??
        _pacienteAtual();
    await (delete(
      fila,
    )..where((f) => f.tabela.equals(tabela) & f.registroId.equals(id))).go();
    switch (tabela) {
      case NomeTabela.aplicacoes:
        await (delete(aplicacoes)..where((t) => t.id.equals(id))).go();
      case NomeTabela.sintomas:
        await (delete(sintomas)..where((t) => t.id.equals(id))).go();
      case NomeTabela.pesos:
        await (delete(pesos)..where((t) => t.id.equals(id))).go();
      case NomeTabela.agua:
        await (delete(agua)..where((t) => t.id.equals(id))).go();
      default:
        throw ArgumentError('Tabela desconhecida: $tabela');
    }
    if (pendente != null && pendente.novo) return;
    await into(fila).insert(
      FilaCompanion.insert(
        pacienteId: dono,
        tabela: tabela,
        registroId: id,
        operacao: 'delete',
        criadoEm: DateTime.now().toUtc(),
      ),
    );
  });

  /// Registros da rotina usam a mesma fila e o cache transacional do app.
  Future<void> salvarRegistroRotina(
    String tabela,
    String id,
    String dono,
    Map<String, dynamic> linha,
  ) => transaction(() async {
    await gravarCache('registro_rotina:$id', jsonEncode(linha));
    await _enfileirarUpsert(tabela, id, dono, novo: false);
  });

  // ---- Fila ----

  Future<ItemFila?> _itemPendente(String tabela, String id) =>
      (select(fila)
            ..where((f) => f.tabela.equals(tabela) & f.registroId.equals(id)))
          .getSingleOrNull();

  /// Substitui o item pendente do registro (vai para o fim da fila). O novo
  /// item herda `novo` se o anterior ainda era uma criação não enviada.
  Future<void> _enfileirarUpsert(
    String tabela,
    String id,
    String dono, {
    required bool novo,
  }) async {
    final pendente = await _itemPendente(tabela, id);
    await (delete(
      fila,
    )..where((f) => f.tabela.equals(tabela) & f.registroId.equals(id))).go();
    await into(fila).insert(
      FilaCompanion.insert(
        pacienteId: dono,
        tabela: tabela,
        registroId: id,
        operacao: 'upsert',
        criadoEm: DateTime.now().toUtc(),
        novo: Value(novo || (pendente?.novo ?? false)),
      ),
    );
  }

  Future<bool> _existe<T extends Table, D>(
    TableInfo<T, D> tabela,
    GeneratedColumn<String> coluna,
    String id,
  ) async {
    final linha = await (select(
      tabela,
    )..where((_) => coluna.equals(id))).getSingleOrNull();
    return linha != null;
  }

  /// Itens da fila em ordem de id; com [paciente], só os desse dono.
  Future<List<ItemFila>> filaOrdenada({String? paciente}) =>
      (select(fila)
            ..where(
              (f) => paciente == null
                  ? const Constant(true)
                  : f.pacienteId.equals(paciente),
            )
            ..orderBy([(f) => OrderingTerm.asc(f.id)]))
          .get();

  /// Quantos itens de [paciente] esperam envio, a cada mudança da fila.
  Stream<int> observarContagemFila({required String paciente}) =>
      (select(fila)..where((f) => f.pacienteId.equals(paciente))).watch().map(
        (itens) => itens.length,
      );

  Future<int> contarFila({String? paciente}) async =>
      (await filaOrdenada(paciente: paciente)).length;

  /// Qualquer tentativa de envio pode ter chegado ao servidor.
  Future<void> marcarTentativaDeEnvio(int id) =>
      (update(fila)..where((f) => f.id.equals(id))).write(
        const FilaCompanion(novo: Value(false)),
      );

  static String? donoDe(Object? linha) => switch (linha) {
    Aplicacao a => a.pacienteId,
    Sintoma s => s.pacienteId,
    Peso p => p.pacienteId,
    RegistroAgua g => g.pacienteId,
    _ => null,
  };

  Future<bool> itemNaFila(int id) async =>
      (await (select(fila)..where((f) => f.id.equals(id))).getSingleOrNull()) !=
      null;

  Future<bool> registroTemPendencia(String tabela, String id) async =>
      (await _itemPendente(tabela, id)) != null;

  Future<void> removerItem(int id) =>
      (delete(fila)..where((f) => f.id.equals(id))).go();

  Future<void> somarTentativa(int id) => customUpdate(
    'UPDATE fila SET tentativas = tentativas + 1 WHERE id = ?',
    variables: [Variable.withInt(id)],
    updates: {fila},
  );

  Future<void> moverParaFalhas(ItemFila item, String erro) =>
      transaction(() async {
        await into(falhasSync).insert(
          FalhasSyncCompanion.insert(
            tabela: item.tabela,
            registroId: item.registroId,
            operacao: item.operacao,
            erro: erro,
            falhouEm: DateTime.now().toUtc(),
          ),
        );
        await removerItem(item.id);
      });

  Future<List<FalhaSync>> falhas() => select(falhasSync).get();

  // ---- Leitura (para sincronizador e telas) ----

  // Observadores: do [paciente] dado (ou do atual), mais recente primeiro;
  // atualizam sozinhos.

  /// Aplicações, mais recente primeiro.
  Stream<List<Aplicacao>> observarAplicacoes({String? paciente}) =>
      (select(aplicacoes)
            ..where((t) => t.pacienteId.equals(paciente ?? _pacienteAtual()))
            ..orderBy([(t) => OrderingTerm.desc(t.aplicadaEm)]))
          .watch();

  /// Última aplicação registrada pelo paciente atual.
  Future<Aplicacao?> ultimaAplicacao() =>
      (select(aplicacoes)
            ..where((t) => t.pacienteId.equals(_pacienteAtual()))
            ..orderBy([(t) => OrderingTerm.desc(t.aplicadaEm)])
            ..limit(1))
          .getSingleOrNull();

  /// Sintomas do paciente atual, dia mais recente primeiro.
  Stream<List<Sintoma>> observarSintomas({String? paciente}) =>
      (select(sintomas)
            ..where((t) => t.pacienteId.equals(paciente ?? _pacienteAtual()))
            ..orderBy([(t) => OrderingTerm.desc(t.dia)]))
          .watch();

  /// Sintoma do [dia] (meia-noite local) do [paciente] dado ou do atual.
  Future<Sintoma?> sintomaDoDia(DateTime dia, {String? paciente}) =>
      (select(sintomas)..where(
            (s) =>
                s.dia.equals(soData(dia)) &
                s.pacienteId.equals(paciente ?? _pacienteAtual()),
          ))
          .getSingleOrNull();

  /// Pesos do paciente atual, mais recente primeiro.
  Stream<List<Peso>> observarPesos({String? paciente}) =>
      (select(pesos)
            ..where((t) => t.pacienteId.equals(paciente ?? _pacienteAtual()))
            ..orderBy([(t) => OrderingTerm.desc(t.medidoEm)]))
          .watch();

  /// Água do paciente atual, mais recente primeiro.
  Stream<List<RegistroAgua>> observarAgua({String? paciente}) =>
      (select(agua)
            ..where((t) => t.pacienteId.equals(paciente ?? _pacienteAtual()))
            ..orderBy([(t) => OrderingTerm.desc(t.registradoEm)]))
          .watch();

  // ---- Cache (JSON por chave) ----

  Future<void> gravarCache(String chave, String json) => into(cache)
      .insertOnConflictUpdate(
        CacheCompanion.insert(
          chave: chave,
          json: json,
          atualizadoEm: DateTime.now().toUtc(),
        ),
      );

  Future<String?> lerCache(String chave) async => (await (select(
    cache,
  )..where((c) => c.chave.equals(chave))).getSingleOrNull())?.json;

  Future<void> apagarCache(String chave) =>
      (delete(cache)..where((c) => c.chave.equals(chave))).go();

  /// JSON guardado em [chave] (null se não há), a cada mudança.
  Stream<String?> observarCache(String chave) =>
      (select(cache)..where((c) => c.chave.equals(chave)))
          .watchSingleOrNull()
          .map((l) => l?.json);

  /// Água do paciente atual.
  Future<List<RegistroAgua>> todasAgua() =>
      (select(agua)..where((t) => t.pacienteId.equals(_pacienteAtual()))).get();

  /// Linha atual como objeto de dados, ou null se não existe mais.
  Future<Object?> linhaAtual(String tabela, String id) async {
    switch (tabela) {
      case NomeTabela.refeicoes || NomeTabela.treinos:
        final json = await lerCache('registro_rotina:$id');
        return json == null ? null : jsonDecode(json) as Map<String, dynamic>;
      case NomeTabela.aplicacoes:
        return (select(
          aplicacoes,
        )..where((t) => t.id.equals(id))).getSingleOrNull();
      case NomeTabela.sintomas:
        return (select(
          sintomas,
        )..where((t) => t.id.equals(id))).getSingleOrNull();
      case NomeTabela.pesos:
        return (select(pesos)..where((t) => t.id.equals(id))).getSingleOrNull();
      case NomeTabela.agua:
        return (select(agua)..where((t) => t.id.equals(id))).getSingleOrNull();
    }
    throw ArgumentError('Tabela desconhecida: $tabela');
  }

  Future<void> marcarSincronizado(String tabela, String id) async {
    switch (tabela) {
      case NomeTabela.refeicoes || NomeTabela.treinos:
        break;
      case NomeTabela.aplicacoes:
        await (update(aplicacoes)..where((t) => t.id.equals(id))).write(
          const AplicacoesCompanion(sincronizado: Value(true)),
        );
      case NomeTabela.sintomas:
        await (update(sintomas)..where((t) => t.id.equals(id))).write(
          const SintomasCompanion(sincronizado: Value(true)),
        );
      case NomeTabela.pesos:
        await (update(pesos)..where((t) => t.id.equals(id))).write(
          const PesosCompanion(sincronizado: Value(true)),
        );
      case NomeTabela.agua:
        await (update(agua)..where((t) => t.id.equals(id))).write(
          const AguaCompanion(sincronizado: Value(true)),
        );
    }
  }
}
