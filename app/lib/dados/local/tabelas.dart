import 'dart:convert';

import 'package:caneta_plus/dominio/modelos.dart';
import 'package:drift/drift.dart';

/// Guarda o enum pelo valor do banco (ex.: `coxa_esq`), igual ao servidor.
class LocalAplicacaoConversor extends TypeConverter<LocalAplicacao, String> {
  const LocalAplicacaoConversor();

  @override
  LocalAplicacao fromSql(String fromDb) =>
      LocalAplicacao.values.firstWhere((l) => l.valorBanco == fromDb);

  @override
  String toSql(LocalAplicacao value) => value.valorBanco;
}

/// Lista de textos guardada como JSON.
class ListaTextoConversor extends TypeConverter<List<String>, String> {
  const ListaTextoConversor();

  @override
  List<String> fromSql(String fromDb) =>
      (jsonDecode(fromDb) as List).cast<String>();

  @override
  String toSql(List<String> value) => jsonEncode(value);
}

// `pacienteId` é o dono do registro, gravado ao salvar. O envio usa o valor
// guardado (nunca o paciente logado na hora), e só envia o que é do paciente
// atual: troca de conta não leva dado de um paciente para outro.

@DataClassName('Aplicacao')
class Aplicacoes extends Table {
  TextColumn get id => text()();
  TextColumn get pacienteId => text()();
  DateTimeColumn get aplicadaEm => dateTime()();
  TextColumn get doseTexto => text()();
  TextColumn get local => text().map(const LocalAplicacaoConversor())();
  BoolColumn get sincronizado => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('Sintoma')
class Sintomas extends Table {
  TextColumn get id => text()();
  TextColumn get pacienteId => text()();
  DateTimeColumn get dia => dateTime()();
  IntColumn get nausea => integer().nullable()();
  IntColumn get vomito => integer().nullable()();
  IntColumn get intestinoPreso => integer().nullable()();
  IntColumn get azia => integer().nullable()();
  IntColumn get cansaco => integer().nullable()();
  IntColumn get tontura => integer().nullable()();
  IntColumn get faltaApetite => integer().nullable()();
  IntColumn get diarreia => integer().nullable()();
  TextColumn get alarmes => text()
      .map(const ListaTextoConversor())
      .withDefault(const Constant('[]'))();
  TextColumn get nota => text().nullable()();
  BoolColumn get sincronizado => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<Set<Column>> get uniqueKeys => [
    {pacienteId, dia},
  ];
}

@DataClassName('Peso')
class Pesos extends Table {
  TextColumn get id => text()();
  TextColumn get pacienteId => text()();
  DateTimeColumn get medidoEm => dateTime()();
  RealColumn get pesoKg => real()();
  RealColumn get cinturaCm => real().nullable()();
  BoolColumn get sincronizado => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('RegistroAgua')
class Agua extends Table {
  TextColumn get id => text()();
  TextColumn get pacienteId => text()();
  DateTimeColumn get registradoEm => dateTime()();
  IntColumn get ml => integer()();
  BoolColumn get sincronizado => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Operações pendentes de envio. Um item por (tabela, registroId).
@DataClassName('ItemFila')
class Fila extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get pacienteId => text()();
  TextColumn get tabela => text()();
  TextColumn get registroId => text()();

  /// 'upsert' ou 'delete'.
  TextColumn get operacao => text()();
  DateTimeColumn get criadoEm => dateTime()();
  IntColumn get tentativas => integer().withDefault(const Constant(0))();

  /// Nenhuma tentativa de envio feita: o registro certamente não está no
  /// servidor. Qualquer tentativa (mesmo sem resposta) zera este sinalizador.
  BoolColumn get novo => boolean().withDefault(const Constant(false))();
}

/// Itens descartados da fila após 5 erros permanentes (visíveis em log de dev).
@DataClassName('FalhaSync')
class FalhasSync extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get tabela => text()();
  TextColumn get registroId => text()();
  TextColumn get operacao => text()();
  TextColumn get erro => text()();
  DateTimeColumn get falhouEm => dateTime()();
}

@DataClassName('ItemCache')
class Cache extends Table {
  TextColumn get chave => text()();
  TextColumn get json => text()();
  DateTimeColumn get atualizadoEm => dateTime()();

  @override
  Set<Column> get primaryKey => {chave};
}
