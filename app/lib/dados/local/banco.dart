import 'package:caneta_plus/dados/local/tabelas.dart';
import 'package:caneta_plus/dominio/datas.dart';
import 'package:caneta_plus/dominio/modelos.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:uuid/uuid.dart';

part 'banco.g.dart';

/// Nomes das tabelas como no servidor.
abstract final class NomeTabela {
  static const aplicacoes = 'aplicacoes';
  static const sintomas = 'sintomas';
  static const pesos = 'pesos';
  static const agua = 'agua';
}

/// Banco local. Instantes são gravados em UTC (o drift devolve horário local);
/// datas (`dia`, `medidoEm`) são meia-noite local.
@DriftDatabase(
  tables: [Aplicacoes, Sintomas, Pesos, Agua, Fila, FalhasSync, Cache],
)
class BancoLocal extends _$BancoLocal {
  BancoLocal(super.e);

  factory BancoLocal.emMemoria() => BancoLocal(NativeDatabase.memory());

  @override
  int get schemaVersion => 1;

  static const _uuid = Uuid();

  /// Novo id de registro (UUID v4) gerado no aparelho.
  static String novoId() => _uuid.v4();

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
        aplicadaEm: aplicadaEm.toUtc(),
        doseTexto: doseTexto,
        local: local,
      ),
    );
    await _enfileirarUpsert(NomeTabela.aplicacoes, id, novo: !existe);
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
    final atual = await (select(
      sintomas,
    )..where((s) => s.dia.equals(d))).getSingleOrNull();
    final id = atual?.id ?? novoId();
    await into(sintomas).insertOnConflictUpdate(
      SintomasCompanion.insert(
        id: id,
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
    await _enfileirarUpsert(NomeTabela.sintomas, id, novo: atual == null);
    return id;
  });

  Future<void> salvarPeso({
    required String id,
    required DateTime medidoEm,
    required double pesoKg,
    double? cinturaCm,
  }) => transaction(() async {
    final existe = await _existe(pesos, pesos.id, id);
    await into(pesos).insertOnConflictUpdate(
      PesosCompanion.insert(
        id: id,
        medidoEm: soData(medidoEm),
        pesoKg: pesoKg,
        cinturaCm: Value(cinturaCm),
      ),
    );
    await _enfileirarUpsert(NomeTabela.pesos, id, novo: !existe);
  });

  Future<void> salvarAgua({
    required String id,
    required DateTime registradoEm,
    required int ml,
  }) => transaction(() async {
    final existe = await _existe(agua, agua.id, id);
    await into(agua).insertOnConflictUpdate(
      AguaCompanion.insert(id: id, registradoEm: registradoEm.toUtc(), ml: ml),
    );
    await _enfileirarUpsert(NomeTabela.agua, id, novo: !existe);
  });

  /// Remove o registro localmente. Se ele nunca chegou ao servidor, nada é
  /// enviado; senão só o delete fica na fila.
  Future<void> excluir(String tabela, String id) => transaction(() async {
    final pendente = await _itemPendente(tabela, id);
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
        tabela: tabela,
        registroId: id,
        operacao: 'delete',
        criadoEm: DateTime.now().toUtc(),
      ),
    );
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
    String id, {
    required bool novo,
  }) async {
    final pendente = await _itemPendente(tabela, id);
    await (delete(
      fila,
    )..where((f) => f.tabela.equals(tabela) & f.registroId.equals(id))).go();
    await into(fila).insert(
      FilaCompanion.insert(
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

  Future<List<ItemFila>> filaOrdenada() =>
      (select(fila)..orderBy([(f) => OrderingTerm.asc(f.id)])).get();

  Future<int> contarFila() async => (await select(fila).get()).length;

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

  Future<List<RegistroAgua>> todasAgua() => select(agua).get();

  /// Linha atual como objeto de dados, ou null se não existe mais.
  Future<Object?> linhaAtual(String tabela, String id) async {
    switch (tabela) {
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
