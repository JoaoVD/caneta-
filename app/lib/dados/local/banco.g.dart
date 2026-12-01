// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'banco.dart';

// ignore_for_file: type=lint
class $AplicacoesTable extends Aplicacoes
    with TableInfo<$AplicacoesTable, Aplicacao> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AplicacoesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _pacienteIdMeta = const VerificationMeta(
    'pacienteId',
  );
  @override
  late final GeneratedColumn<String> pacienteId = GeneratedColumn<String>(
    'paciente_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _aplicadaEmMeta = const VerificationMeta(
    'aplicadaEm',
  );
  @override
  late final GeneratedColumn<DateTime> aplicadaEm = GeneratedColumn<DateTime>(
    'aplicada_em',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _doseTextoMeta = const VerificationMeta(
    'doseTexto',
  );
  @override
  late final GeneratedColumn<String> doseTexto = GeneratedColumn<String>(
    'dose_texto',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<LocalAplicacao, String> local =
      GeneratedColumn<String>(
        'local',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<LocalAplicacao>($AplicacoesTable.$converterlocal);
  static const VerificationMeta _sincronizadoMeta = const VerificationMeta(
    'sincronizado',
  );
  @override
  late final GeneratedColumn<bool> sincronizado = GeneratedColumn<bool>(
    'sincronizado',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("sincronizado" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    pacienteId,
    aplicadaEm,
    doseTexto,
    local,
    sincronizado,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'aplicacoes';
  @override
  VerificationContext validateIntegrity(
    Insertable<Aplicacao> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('paciente_id')) {
      context.handle(
        _pacienteIdMeta,
        pacienteId.isAcceptableOrUnknown(data['paciente_id']!, _pacienteIdMeta),
      );
    } else if (isInserting) {
      context.missing(_pacienteIdMeta);
    }
    if (data.containsKey('aplicada_em')) {
      context.handle(
        _aplicadaEmMeta,
        aplicadaEm.isAcceptableOrUnknown(data['aplicada_em']!, _aplicadaEmMeta),
      );
    } else if (isInserting) {
      context.missing(_aplicadaEmMeta);
    }
    if (data.containsKey('dose_texto')) {
      context.handle(
        _doseTextoMeta,
        doseTexto.isAcceptableOrUnknown(data['dose_texto']!, _doseTextoMeta),
      );
    } else if (isInserting) {
      context.missing(_doseTextoMeta);
    }
    if (data.containsKey('sincronizado')) {
      context.handle(
        _sincronizadoMeta,
        sincronizado.isAcceptableOrUnknown(
          data['sincronizado']!,
          _sincronizadoMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Aplicacao map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Aplicacao(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      pacienteId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}paciente_id'],
      )!,
      aplicadaEm: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}aplicada_em'],
      )!,
      doseTexto: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}dose_texto'],
      )!,
      local: $AplicacoesTable.$converterlocal.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}local'],
        )!,
      ),
      sincronizado: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}sincronizado'],
      )!,
    );
  }

  @override
  $AplicacoesTable createAlias(String alias) {
    return $AplicacoesTable(attachedDatabase, alias);
  }

  static TypeConverter<LocalAplicacao, String> $converterlocal =
      const LocalAplicacaoConversor();
}

class Aplicacao extends DataClass implements Insertable<Aplicacao> {
  final String id;
  final String pacienteId;
  final DateTime aplicadaEm;
  final String doseTexto;
  final LocalAplicacao local;
  final bool sincronizado;
  const Aplicacao({
    required this.id,
    required this.pacienteId,
    required this.aplicadaEm,
    required this.doseTexto,
    required this.local,
    required this.sincronizado,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['paciente_id'] = Variable<String>(pacienteId);
    map['aplicada_em'] = Variable<DateTime>(aplicadaEm);
    map['dose_texto'] = Variable<String>(doseTexto);
    {
      map['local'] = Variable<String>(
        $AplicacoesTable.$converterlocal.toSql(local),
      );
    }
    map['sincronizado'] = Variable<bool>(sincronizado);
    return map;
  }

  AplicacoesCompanion toCompanion(bool nullToAbsent) {
    return AplicacoesCompanion(
      id: Value(id),
      pacienteId: Value(pacienteId),
      aplicadaEm: Value(aplicadaEm),
      doseTexto: Value(doseTexto),
      local: Value(local),
      sincronizado: Value(sincronizado),
    );
  }

  factory Aplicacao.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Aplicacao(
      id: serializer.fromJson<String>(json['id']),
      pacienteId: serializer.fromJson<String>(json['pacienteId']),
      aplicadaEm: serializer.fromJson<DateTime>(json['aplicadaEm']),
      doseTexto: serializer.fromJson<String>(json['doseTexto']),
      local: serializer.fromJson<LocalAplicacao>(json['local']),
      sincronizado: serializer.fromJson<bool>(json['sincronizado']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'pacienteId': serializer.toJson<String>(pacienteId),
      'aplicadaEm': serializer.toJson<DateTime>(aplicadaEm),
      'doseTexto': serializer.toJson<String>(doseTexto),
      'local': serializer.toJson<LocalAplicacao>(local),
      'sincronizado': serializer.toJson<bool>(sincronizado),
    };
  }

  Aplicacao copyWith({
    String? id,
    String? pacienteId,
    DateTime? aplicadaEm,
    String? doseTexto,
    LocalAplicacao? local,
    bool? sincronizado,
  }) => Aplicacao(
    id: id ?? this.id,
    pacienteId: pacienteId ?? this.pacienteId,
    aplicadaEm: aplicadaEm ?? this.aplicadaEm,
    doseTexto: doseTexto ?? this.doseTexto,
    local: local ?? this.local,
    sincronizado: sincronizado ?? this.sincronizado,
  );
  Aplicacao copyWithCompanion(AplicacoesCompanion data) {
    return Aplicacao(
      id: data.id.present ? data.id.value : this.id,
      pacienteId: data.pacienteId.present
          ? data.pacienteId.value
          : this.pacienteId,
      aplicadaEm: data.aplicadaEm.present
          ? data.aplicadaEm.value
          : this.aplicadaEm,
      doseTexto: data.doseTexto.present ? data.doseTexto.value : this.doseTexto,
      local: data.local.present ? data.local.value : this.local,
      sincronizado: data.sincronizado.present
          ? data.sincronizado.value
          : this.sincronizado,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Aplicacao(')
          ..write('id: $id, ')
          ..write('pacienteId: $pacienteId, ')
          ..write('aplicadaEm: $aplicadaEm, ')
          ..write('doseTexto: $doseTexto, ')
          ..write('local: $local, ')
          ..write('sincronizado: $sincronizado')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, pacienteId, aplicadaEm, doseTexto, local, sincronizado);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Aplicacao &&
          other.id == this.id &&
          other.pacienteId == this.pacienteId &&
          other.aplicadaEm == this.aplicadaEm &&
          other.doseTexto == this.doseTexto &&
          other.local == this.local &&
          other.sincronizado == this.sincronizado);
}

class AplicacoesCompanion extends UpdateCompanion<Aplicacao> {
  final Value<String> id;
  final Value<String> pacienteId;
  final Value<DateTime> aplicadaEm;
  final Value<String> doseTexto;
  final Value<LocalAplicacao> local;
  final Value<bool> sincronizado;
  final Value<int> rowid;
  const AplicacoesCompanion({
    this.id = const Value.absent(),
    this.pacienteId = const Value.absent(),
    this.aplicadaEm = const Value.absent(),
    this.doseTexto = const Value.absent(),
    this.local = const Value.absent(),
    this.sincronizado = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AplicacoesCompanion.insert({
    required String id,
    required String pacienteId,
    required DateTime aplicadaEm,
    required String doseTexto,
    required LocalAplicacao local,
    this.sincronizado = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       pacienteId = Value(pacienteId),
       aplicadaEm = Value(aplicadaEm),
       doseTexto = Value(doseTexto),
       local = Value(local);
  static Insertable<Aplicacao> custom({
    Expression<String>? id,
    Expression<String>? pacienteId,
    Expression<DateTime>? aplicadaEm,
    Expression<String>? doseTexto,
    Expression<String>? local,
    Expression<bool>? sincronizado,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (pacienteId != null) 'paciente_id': pacienteId,
      if (aplicadaEm != null) 'aplicada_em': aplicadaEm,
      if (doseTexto != null) 'dose_texto': doseTexto,
      if (local != null) 'local': local,
      if (sincronizado != null) 'sincronizado': sincronizado,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AplicacoesCompanion copyWith({
    Value<String>? id,
    Value<String>? pacienteId,
    Value<DateTime>? aplicadaEm,
    Value<String>? doseTexto,
    Value<LocalAplicacao>? local,
    Value<bool>? sincronizado,
    Value<int>? rowid,
  }) {
    return AplicacoesCompanion(
      id: id ?? this.id,
      pacienteId: pacienteId ?? this.pacienteId,
      aplicadaEm: aplicadaEm ?? this.aplicadaEm,
      doseTexto: doseTexto ?? this.doseTexto,
      local: local ?? this.local,
      sincronizado: sincronizado ?? this.sincronizado,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (pacienteId.present) {
      map['paciente_id'] = Variable<String>(pacienteId.value);
    }
    if (aplicadaEm.present) {
      map['aplicada_em'] = Variable<DateTime>(aplicadaEm.value);
    }
    if (doseTexto.present) {
      map['dose_texto'] = Variable<String>(doseTexto.value);
    }
    if (local.present) {
      map['local'] = Variable<String>(
        $AplicacoesTable.$converterlocal.toSql(local.value),
      );
    }
    if (sincronizado.present) {
      map['sincronizado'] = Variable<bool>(sincronizado.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AplicacoesCompanion(')
          ..write('id: $id, ')
          ..write('pacienteId: $pacienteId, ')
          ..write('aplicadaEm: $aplicadaEm, ')
          ..write('doseTexto: $doseTexto, ')
          ..write('local: $local, ')
          ..write('sincronizado: $sincronizado, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SintomasTable extends Sintomas with TableInfo<$SintomasTable, Sintoma> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SintomasTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _pacienteIdMeta = const VerificationMeta(
    'pacienteId',
  );
  @override
  late final GeneratedColumn<String> pacienteId = GeneratedColumn<String>(
    'paciente_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _diaMeta = const VerificationMeta('dia');
  @override
  late final GeneratedColumn<DateTime> dia = GeneratedColumn<DateTime>(
    'dia',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nauseaMeta = const VerificationMeta('nausea');
  @override
  late final GeneratedColumn<int> nausea = GeneratedColumn<int>(
    'nausea',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _vomitoMeta = const VerificationMeta('vomito');
  @override
  late final GeneratedColumn<int> vomito = GeneratedColumn<int>(
    'vomito',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _intestinoPresoMeta = const VerificationMeta(
    'intestinoPreso',
  );
  @override
  late final GeneratedColumn<int> intestinoPreso = GeneratedColumn<int>(
    'intestino_preso',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _aziaMeta = const VerificationMeta('azia');
  @override
  late final GeneratedColumn<int> azia = GeneratedColumn<int>(
    'azia',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _cansacoMeta = const VerificationMeta(
    'cansaco',
  );
  @override
  late final GeneratedColumn<int> cansaco = GeneratedColumn<int>(
    'cansaco',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _tonturaMeta = const VerificationMeta(
    'tontura',
  );
  @override
  late final GeneratedColumn<int> tontura = GeneratedColumn<int>(
    'tontura',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _faltaApetiteMeta = const VerificationMeta(
    'faltaApetite',
  );
  @override
  late final GeneratedColumn<int> faltaApetite = GeneratedColumn<int>(
    'falta_apetite',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _diarreiaMeta = const VerificationMeta(
    'diarreia',
  );
  @override
  late final GeneratedColumn<int> diarreia = GeneratedColumn<int>(
    'diarreia',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<List<String>, String> alarmes =
      GeneratedColumn<String>(
        'alarmes',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant('[]'),
      ).withConverter<List<String>>($SintomasTable.$converteralarmes);
  static const VerificationMeta _notaMeta = const VerificationMeta('nota');
  @override
  late final GeneratedColumn<String> nota = GeneratedColumn<String>(
    'nota',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sincronizadoMeta = const VerificationMeta(
    'sincronizado',
  );
  @override
  late final GeneratedColumn<bool> sincronizado = GeneratedColumn<bool>(
    'sincronizado',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("sincronizado" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    pacienteId,
    dia,
    nausea,
    vomito,
    intestinoPreso,
    azia,
    cansaco,
    tontura,
    faltaApetite,
    diarreia,
    alarmes,
    nota,
    sincronizado,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sintomas';
  @override
  VerificationContext validateIntegrity(
    Insertable<Sintoma> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('paciente_id')) {
      context.handle(
        _pacienteIdMeta,
        pacienteId.isAcceptableOrUnknown(data['paciente_id']!, _pacienteIdMeta),
      );
    } else if (isInserting) {
      context.missing(_pacienteIdMeta);
    }
    if (data.containsKey('dia')) {
      context.handle(
        _diaMeta,
        dia.isAcceptableOrUnknown(data['dia']!, _diaMeta),
      );
    } else if (isInserting) {
      context.missing(_diaMeta);
    }
    if (data.containsKey('nausea')) {
      context.handle(
        _nauseaMeta,
        nausea.isAcceptableOrUnknown(data['nausea']!, _nauseaMeta),
      );
    }
    if (data.containsKey('vomito')) {
      context.handle(
        _vomitoMeta,
        vomito.isAcceptableOrUnknown(data['vomito']!, _vomitoMeta),
      );
    }
    if (data.containsKey('intestino_preso')) {
      context.handle(
        _intestinoPresoMeta,
        intestinoPreso.isAcceptableOrUnknown(
          data['intestino_preso']!,
          _intestinoPresoMeta,
        ),
      );
    }
    if (data.containsKey('azia')) {
      context.handle(
        _aziaMeta,
        azia.isAcceptableOrUnknown(data['azia']!, _aziaMeta),
      );
    }
    if (data.containsKey('cansaco')) {
      context.handle(
        _cansacoMeta,
        cansaco.isAcceptableOrUnknown(data['cansaco']!, _cansacoMeta),
      );
    }
    if (data.containsKey('tontura')) {
      context.handle(
        _tonturaMeta,
        tontura.isAcceptableOrUnknown(data['tontura']!, _tonturaMeta),
      );
    }
    if (data.containsKey('falta_apetite')) {
      context.handle(
        _faltaApetiteMeta,
        faltaApetite.isAcceptableOrUnknown(
          data['falta_apetite']!,
          _faltaApetiteMeta,
        ),
      );
    }
    if (data.containsKey('diarreia')) {
      context.handle(
        _diarreiaMeta,
        diarreia.isAcceptableOrUnknown(data['diarreia']!, _diarreiaMeta),
      );
    }
    if (data.containsKey('nota')) {
      context.handle(
        _notaMeta,
        nota.isAcceptableOrUnknown(data['nota']!, _notaMeta),
      );
    }
    if (data.containsKey('sincronizado')) {
      context.handle(
        _sincronizadoMeta,
        sincronizado.isAcceptableOrUnknown(
          data['sincronizado']!,
          _sincronizadoMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {pacienteId, dia},
  ];
  @override
  Sintoma map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Sintoma(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      pacienteId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}paciente_id'],
      )!,
      dia: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}dia'],
      )!,
      nausea: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}nausea'],
      ),
      vomito: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}vomito'],
      ),
      intestinoPreso: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}intestino_preso'],
      ),
      azia: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}azia'],
      ),
      cansaco: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}cansaco'],
      ),
      tontura: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}tontura'],
      ),
      faltaApetite: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}falta_apetite'],
      ),
      diarreia: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}diarreia'],
      ),
      alarmes: $SintomasTable.$converteralarmes.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}alarmes'],
        )!,
      ),
      nota: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}nota'],
      ),
      sincronizado: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}sincronizado'],
      )!,
    );
  }

  @override
  $SintomasTable createAlias(String alias) {
    return $SintomasTable(attachedDatabase, alias);
  }

  static TypeConverter<List<String>, String> $converteralarmes =
      const ListaTextoConversor();
}

class Sintoma extends DataClass implements Insertable<Sintoma> {
  final String id;
  final String pacienteId;
  final DateTime dia;
  final int? nausea;
  final int? vomito;
  final int? intestinoPreso;
  final int? azia;
  final int? cansaco;
  final int? tontura;
  final int? faltaApetite;
  final int? diarreia;
  final List<String> alarmes;
  final String? nota;
  final bool sincronizado;
  const Sintoma({
    required this.id,
    required this.pacienteId,
    required this.dia,
    this.nausea,
    this.vomito,
    this.intestinoPreso,
    this.azia,
    this.cansaco,
    this.tontura,
    this.faltaApetite,
    this.diarreia,
    required this.alarmes,
    this.nota,
    required this.sincronizado,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['paciente_id'] = Variable<String>(pacienteId);
    map['dia'] = Variable<DateTime>(dia);
    if (!nullToAbsent || nausea != null) {
      map['nausea'] = Variable<int>(nausea);
    }
    if (!nullToAbsent || vomito != null) {
      map['vomito'] = Variable<int>(vomito);
    }
    if (!nullToAbsent || intestinoPreso != null) {
      map['intestino_preso'] = Variable<int>(intestinoPreso);
    }
    if (!nullToAbsent || azia != null) {
      map['azia'] = Variable<int>(azia);
    }
    if (!nullToAbsent || cansaco != null) {
      map['cansaco'] = Variable<int>(cansaco);
    }
    if (!nullToAbsent || tontura != null) {
      map['tontura'] = Variable<int>(tontura);
    }
    if (!nullToAbsent || faltaApetite != null) {
      map['falta_apetite'] = Variable<int>(faltaApetite);
    }
    if (!nullToAbsent || diarreia != null) {
      map['diarreia'] = Variable<int>(diarreia);
    }
    {
      map['alarmes'] = Variable<String>(
        $SintomasTable.$converteralarmes.toSql(alarmes),
      );
    }
    if (!nullToAbsent || nota != null) {
      map['nota'] = Variable<String>(nota);
    }
    map['sincronizado'] = Variable<bool>(sincronizado);
    return map;
  }

  SintomasCompanion toCompanion(bool nullToAbsent) {
    return SintomasCompanion(
      id: Value(id),
      pacienteId: Value(pacienteId),
      dia: Value(dia),
      nausea: nausea == null && nullToAbsent
          ? const Value.absent()
          : Value(nausea),
      vomito: vomito == null && nullToAbsent
          ? const Value.absent()
          : Value(vomito),
      intestinoPreso: intestinoPreso == null && nullToAbsent
          ? const Value.absent()
          : Value(intestinoPreso),
      azia: azia == null && nullToAbsent ? const Value.absent() : Value(azia),
      cansaco: cansaco == null && nullToAbsent
          ? const Value.absent()
          : Value(cansaco),
      tontura: tontura == null && nullToAbsent
          ? const Value.absent()
          : Value(tontura),
      faltaApetite: faltaApetite == null && nullToAbsent
          ? const Value.absent()
          : Value(faltaApetite),
      diarreia: diarreia == null && nullToAbsent
          ? const Value.absent()
          : Value(diarreia),
      alarmes: Value(alarmes),
      nota: nota == null && nullToAbsent ? const Value.absent() : Value(nota),
      sincronizado: Value(sincronizado),
    );
  }

  factory Sintoma.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Sintoma(
      id: serializer.fromJson<String>(json['id']),
      pacienteId: serializer.fromJson<String>(json['pacienteId']),
      dia: serializer.fromJson<DateTime>(json['dia']),
      nausea: serializer.fromJson<int?>(json['nausea']),
      vomito: serializer.fromJson<int?>(json['vomito']),
      intestinoPreso: serializer.fromJson<int?>(json['intestinoPreso']),
      azia: serializer.fromJson<int?>(json['azia']),
      cansaco: serializer.fromJson<int?>(json['cansaco']),
      tontura: serializer.fromJson<int?>(json['tontura']),
      faltaApetite: serializer.fromJson<int?>(json['faltaApetite']),
      diarreia: serializer.fromJson<int?>(json['diarreia']),
      alarmes: serializer.fromJson<List<String>>(json['alarmes']),
      nota: serializer.fromJson<String?>(json['nota']),
      sincronizado: serializer.fromJson<bool>(json['sincronizado']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'pacienteId': serializer.toJson<String>(pacienteId),
      'dia': serializer.toJson<DateTime>(dia),
      'nausea': serializer.toJson<int?>(nausea),
      'vomito': serializer.toJson<int?>(vomito),
      'intestinoPreso': serializer.toJson<int?>(intestinoPreso),
      'azia': serializer.toJson<int?>(azia),
      'cansaco': serializer.toJson<int?>(cansaco),
      'tontura': serializer.toJson<int?>(tontura),
      'faltaApetite': serializer.toJson<int?>(faltaApetite),
      'diarreia': serializer.toJson<int?>(diarreia),
      'alarmes': serializer.toJson<List<String>>(alarmes),
      'nota': serializer.toJson<String?>(nota),
      'sincronizado': serializer.toJson<bool>(sincronizado),
    };
  }

  Sintoma copyWith({
    String? id,
    String? pacienteId,
    DateTime? dia,
    Value<int?> nausea = const Value.absent(),
    Value<int?> vomito = const Value.absent(),
    Value<int?> intestinoPreso = const Value.absent(),
    Value<int?> azia = const Value.absent(),
    Value<int?> cansaco = const Value.absent(),
    Value<int?> tontura = const Value.absent(),
    Value<int?> faltaApetite = const Value.absent(),
    Value<int?> diarreia = const Value.absent(),
    List<String>? alarmes,
    Value<String?> nota = const Value.absent(),
    bool? sincronizado,
  }) => Sintoma(
    id: id ?? this.id,
    pacienteId: pacienteId ?? this.pacienteId,
    dia: dia ?? this.dia,
    nausea: nausea.present ? nausea.value : this.nausea,
    vomito: vomito.present ? vomito.value : this.vomito,
    intestinoPreso: intestinoPreso.present
        ? intestinoPreso.value
        : this.intestinoPreso,
    azia: azia.present ? azia.value : this.azia,
    cansaco: cansaco.present ? cansaco.value : this.cansaco,
    tontura: tontura.present ? tontura.value : this.tontura,
    faltaApetite: faltaApetite.present ? faltaApetite.value : this.faltaApetite,
    diarreia: diarreia.present ? diarreia.value : this.diarreia,
    alarmes: alarmes ?? this.alarmes,
    nota: nota.present ? nota.value : this.nota,
    sincronizado: sincronizado ?? this.sincronizado,
  );
  Sintoma copyWithCompanion(SintomasCompanion data) {
    return Sintoma(
      id: data.id.present ? data.id.value : this.id,
      pacienteId: data.pacienteId.present
          ? data.pacienteId.value
          : this.pacienteId,
      dia: data.dia.present ? data.dia.value : this.dia,
      nausea: data.nausea.present ? data.nausea.value : this.nausea,
      vomito: data.vomito.present ? data.vomito.value : this.vomito,
      intestinoPreso: data.intestinoPreso.present
          ? data.intestinoPreso.value
          : this.intestinoPreso,
      azia: data.azia.present ? data.azia.value : this.azia,
      cansaco: data.cansaco.present ? data.cansaco.value : this.cansaco,
      tontura: data.tontura.present ? data.tontura.value : this.tontura,
      faltaApetite: data.faltaApetite.present
          ? data.faltaApetite.value
          : this.faltaApetite,
      diarreia: data.diarreia.present ? data.diarreia.value : this.diarreia,
      alarmes: data.alarmes.present ? data.alarmes.value : this.alarmes,
      nota: data.nota.present ? data.nota.value : this.nota,
      sincronizado: data.sincronizado.present
          ? data.sincronizado.value
          : this.sincronizado,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Sintoma(')
          ..write('id: $id, ')
          ..write('pacienteId: $pacienteId, ')
          ..write('dia: $dia, ')
          ..write('nausea: $nausea, ')
          ..write('vomito: $vomito, ')
          ..write('intestinoPreso: $intestinoPreso, ')
          ..write('azia: $azia, ')
          ..write('cansaco: $cansaco, ')
          ..write('tontura: $tontura, ')
          ..write('faltaApetite: $faltaApetite, ')
          ..write('diarreia: $diarreia, ')
          ..write('alarmes: $alarmes, ')
          ..write('nota: $nota, ')
          ..write('sincronizado: $sincronizado')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    pacienteId,
    dia,
    nausea,
    vomito,
    intestinoPreso,
    azia,
    cansaco,
    tontura,
    faltaApetite,
    diarreia,
    alarmes,
    nota,
    sincronizado,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Sintoma &&
          other.id == this.id &&
          other.pacienteId == this.pacienteId &&
          other.dia == this.dia &&
          other.nausea == this.nausea &&
          other.vomito == this.vomito &&
          other.intestinoPreso == this.intestinoPreso &&
          other.azia == this.azia &&
          other.cansaco == this.cansaco &&
          other.tontura == this.tontura &&
          other.faltaApetite == this.faltaApetite &&
          other.diarreia == this.diarreia &&
          other.alarmes == this.alarmes &&
          other.nota == this.nota &&
          other.sincronizado == this.sincronizado);
}

class SintomasCompanion extends UpdateCompanion<Sintoma> {
  final Value<String> id;
  final Value<String> pacienteId;
  final Value<DateTime> dia;
  final Value<int?> nausea;
  final Value<int?> vomito;
  final Value<int?> intestinoPreso;
  final Value<int?> azia;
  final Value<int?> cansaco;
  final Value<int?> tontura;
  final Value<int?> faltaApetite;
  final Value<int?> diarreia;
  final Value<List<String>> alarmes;
  final Value<String?> nota;
  final Value<bool> sincronizado;
  final Value<int> rowid;
  const SintomasCompanion({
    this.id = const Value.absent(),
    this.pacienteId = const Value.absent(),
    this.dia = const Value.absent(),
    this.nausea = const Value.absent(),
    this.vomito = const Value.absent(),
    this.intestinoPreso = const Value.absent(),
    this.azia = const Value.absent(),
    this.cansaco = const Value.absent(),
    this.tontura = const Value.absent(),
    this.faltaApetite = const Value.absent(),
    this.diarreia = const Value.absent(),
    this.alarmes = const Value.absent(),
    this.nota = const Value.absent(),
    this.sincronizado = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SintomasCompanion.insert({
    required String id,
    required String pacienteId,
    required DateTime dia,
    this.nausea = const Value.absent(),
    this.vomito = const Value.absent(),
    this.intestinoPreso = const Value.absent(),
    this.azia = const Value.absent(),
    this.cansaco = const Value.absent(),
    this.tontura = const Value.absent(),
    this.faltaApetite = const Value.absent(),
    this.diarreia = const Value.absent(),
    this.alarmes = const Value.absent(),
    this.nota = const Value.absent(),
    this.sincronizado = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       pacienteId = Value(pacienteId),
       dia = Value(dia);
  static Insertable<Sintoma> custom({
    Expression<String>? id,
    Expression<String>? pacienteId,
    Expression<DateTime>? dia,
    Expression<int>? nausea,
    Expression<int>? vomito,
    Expression<int>? intestinoPreso,
    Expression<int>? azia,
    Expression<int>? cansaco,
    Expression<int>? tontura,
    Expression<int>? faltaApetite,
    Expression<int>? diarreia,
    Expression<String>? alarmes,
    Expression<String>? nota,
    Expression<bool>? sincronizado,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (pacienteId != null) 'paciente_id': pacienteId,
      if (dia != null) 'dia': dia,
      if (nausea != null) 'nausea': nausea,
      if (vomito != null) 'vomito': vomito,
      if (intestinoPreso != null) 'intestino_preso': intestinoPreso,
      if (azia != null) 'azia': azia,
      if (cansaco != null) 'cansaco': cansaco,
      if (tontura != null) 'tontura': tontura,
      if (faltaApetite != null) 'falta_apetite': faltaApetite,
      if (diarreia != null) 'diarreia': diarreia,
      if (alarmes != null) 'alarmes': alarmes,
      if (nota != null) 'nota': nota,
      if (sincronizado != null) 'sincronizado': sincronizado,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SintomasCompanion copyWith({
    Value<String>? id,
    Value<String>? pacienteId,
    Value<DateTime>? dia,
    Value<int?>? nausea,
    Value<int?>? vomito,
    Value<int?>? intestinoPreso,
    Value<int?>? azia,
    Value<int?>? cansaco,
    Value<int?>? tontura,
    Value<int?>? faltaApetite,
    Value<int?>? diarreia,
    Value<List<String>>? alarmes,
    Value<String?>? nota,
    Value<bool>? sincronizado,
    Value<int>? rowid,
  }) {
    return SintomasCompanion(
      id: id ?? this.id,
      pacienteId: pacienteId ?? this.pacienteId,
      dia: dia ?? this.dia,
      nausea: nausea ?? this.nausea,
      vomito: vomito ?? this.vomito,
      intestinoPreso: intestinoPreso ?? this.intestinoPreso,
      azia: azia ?? this.azia,
      cansaco: cansaco ?? this.cansaco,
      tontura: tontura ?? this.tontura,
      faltaApetite: faltaApetite ?? this.faltaApetite,
      diarreia: diarreia ?? this.diarreia,
      alarmes: alarmes ?? this.alarmes,
      nota: nota ?? this.nota,
      sincronizado: sincronizado ?? this.sincronizado,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (pacienteId.present) {
      map['paciente_id'] = Variable<String>(pacienteId.value);
    }
    if (dia.present) {
      map['dia'] = Variable<DateTime>(dia.value);
    }
    if (nausea.present) {
      map['nausea'] = Variable<int>(nausea.value);
    }
    if (vomito.present) {
      map['vomito'] = Variable<int>(vomito.value);
    }
    if (intestinoPreso.present) {
      map['intestino_preso'] = Variable<int>(intestinoPreso.value);
    }
    if (azia.present) {
      map['azia'] = Variable<int>(azia.value);
    }
    if (cansaco.present) {
      map['cansaco'] = Variable<int>(cansaco.value);
    }
    if (tontura.present) {
      map['tontura'] = Variable<int>(tontura.value);
    }
    if (faltaApetite.present) {
      map['falta_apetite'] = Variable<int>(faltaApetite.value);
    }
    if (diarreia.present) {
      map['diarreia'] = Variable<int>(diarreia.value);
    }
    if (alarmes.present) {
      map['alarmes'] = Variable<String>(
        $SintomasTable.$converteralarmes.toSql(alarmes.value),
      );
    }
    if (nota.present) {
      map['nota'] = Variable<String>(nota.value);
    }
    if (sincronizado.present) {
      map['sincronizado'] = Variable<bool>(sincronizado.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SintomasCompanion(')
          ..write('id: $id, ')
          ..write('pacienteId: $pacienteId, ')
          ..write('dia: $dia, ')
          ..write('nausea: $nausea, ')
          ..write('vomito: $vomito, ')
          ..write('intestinoPreso: $intestinoPreso, ')
          ..write('azia: $azia, ')
          ..write('cansaco: $cansaco, ')
          ..write('tontura: $tontura, ')
          ..write('faltaApetite: $faltaApetite, ')
          ..write('diarreia: $diarreia, ')
          ..write('alarmes: $alarmes, ')
          ..write('nota: $nota, ')
          ..write('sincronizado: $sincronizado, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PesosTable extends Pesos with TableInfo<$PesosTable, Peso> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PesosTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _pacienteIdMeta = const VerificationMeta(
    'pacienteId',
  );
  @override
  late final GeneratedColumn<String> pacienteId = GeneratedColumn<String>(
    'paciente_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _medidoEmMeta = const VerificationMeta(
    'medidoEm',
  );
  @override
  late final GeneratedColumn<DateTime> medidoEm = GeneratedColumn<DateTime>(
    'medido_em',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _pesoKgMeta = const VerificationMeta('pesoKg');
  @override
  late final GeneratedColumn<double> pesoKg = GeneratedColumn<double>(
    'peso_kg',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _cinturaCmMeta = const VerificationMeta(
    'cinturaCm',
  );
  @override
  late final GeneratedColumn<double> cinturaCm = GeneratedColumn<double>(
    'cintura_cm',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sincronizadoMeta = const VerificationMeta(
    'sincronizado',
  );
  @override
  late final GeneratedColumn<bool> sincronizado = GeneratedColumn<bool>(
    'sincronizado',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("sincronizado" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    pacienteId,
    medidoEm,
    pesoKg,
    cinturaCm,
    sincronizado,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'pesos';
  @override
  VerificationContext validateIntegrity(
    Insertable<Peso> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('paciente_id')) {
      context.handle(
        _pacienteIdMeta,
        pacienteId.isAcceptableOrUnknown(data['paciente_id']!, _pacienteIdMeta),
      );
    } else if (isInserting) {
      context.missing(_pacienteIdMeta);
    }
    if (data.containsKey('medido_em')) {
      context.handle(
        _medidoEmMeta,
        medidoEm.isAcceptableOrUnknown(data['medido_em']!, _medidoEmMeta),
      );
    } else if (isInserting) {
      context.missing(_medidoEmMeta);
    }
    if (data.containsKey('peso_kg')) {
      context.handle(
        _pesoKgMeta,
        pesoKg.isAcceptableOrUnknown(data['peso_kg']!, _pesoKgMeta),
      );
    } else if (isInserting) {
      context.missing(_pesoKgMeta);
    }
    if (data.containsKey('cintura_cm')) {
      context.handle(
        _cinturaCmMeta,
        cinturaCm.isAcceptableOrUnknown(data['cintura_cm']!, _cinturaCmMeta),
      );
    }
    if (data.containsKey('sincronizado')) {
      context.handle(
        _sincronizadoMeta,
        sincronizado.isAcceptableOrUnknown(
          data['sincronizado']!,
          _sincronizadoMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Peso map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Peso(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      pacienteId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}paciente_id'],
      )!,
      medidoEm: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}medido_em'],
      )!,
      pesoKg: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}peso_kg'],
      )!,
      cinturaCm: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}cintura_cm'],
      ),
      sincronizado: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}sincronizado'],
      )!,
    );
  }

  @override
  $PesosTable createAlias(String alias) {
    return $PesosTable(attachedDatabase, alias);
  }
}

class Peso extends DataClass implements Insertable<Peso> {
  final String id;
  final String pacienteId;
  final DateTime medidoEm;
  final double pesoKg;
  final double? cinturaCm;
  final bool sincronizado;
  const Peso({
    required this.id,
    required this.pacienteId,
    required this.medidoEm,
    required this.pesoKg,
    this.cinturaCm,
    required this.sincronizado,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['paciente_id'] = Variable<String>(pacienteId);
    map['medido_em'] = Variable<DateTime>(medidoEm);
    map['peso_kg'] = Variable<double>(pesoKg);
    if (!nullToAbsent || cinturaCm != null) {
      map['cintura_cm'] = Variable<double>(cinturaCm);
    }
    map['sincronizado'] = Variable<bool>(sincronizado);
    return map;
  }

  PesosCompanion toCompanion(bool nullToAbsent) {
    return PesosCompanion(
      id: Value(id),
      pacienteId: Value(pacienteId),
      medidoEm: Value(medidoEm),
      pesoKg: Value(pesoKg),
      cinturaCm: cinturaCm == null && nullToAbsent
          ? const Value.absent()
          : Value(cinturaCm),
      sincronizado: Value(sincronizado),
    );
  }

  factory Peso.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Peso(
      id: serializer.fromJson<String>(json['id']),
      pacienteId: serializer.fromJson<String>(json['pacienteId']),
      medidoEm: serializer.fromJson<DateTime>(json['medidoEm']),
      pesoKg: serializer.fromJson<double>(json['pesoKg']),
      cinturaCm: serializer.fromJson<double?>(json['cinturaCm']),
      sincronizado: serializer.fromJson<bool>(json['sincronizado']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'pacienteId': serializer.toJson<String>(pacienteId),
      'medidoEm': serializer.toJson<DateTime>(medidoEm),
      'pesoKg': serializer.toJson<double>(pesoKg),
      'cinturaCm': serializer.toJson<double?>(cinturaCm),
      'sincronizado': serializer.toJson<bool>(sincronizado),
    };
  }

  Peso copyWith({
    String? id,
    String? pacienteId,
    DateTime? medidoEm,
    double? pesoKg,
    Value<double?> cinturaCm = const Value.absent(),
    bool? sincronizado,
  }) => Peso(
    id: id ?? this.id,
    pacienteId: pacienteId ?? this.pacienteId,
    medidoEm: medidoEm ?? this.medidoEm,
    pesoKg: pesoKg ?? this.pesoKg,
    cinturaCm: cinturaCm.present ? cinturaCm.value : this.cinturaCm,
    sincronizado: sincronizado ?? this.sincronizado,
  );
  Peso copyWithCompanion(PesosCompanion data) {
    return Peso(
      id: data.id.present ? data.id.value : this.id,
      pacienteId: data.pacienteId.present
          ? data.pacienteId.value
          : this.pacienteId,
      medidoEm: data.medidoEm.present ? data.medidoEm.value : this.medidoEm,
      pesoKg: data.pesoKg.present ? data.pesoKg.value : this.pesoKg,
      cinturaCm: data.cinturaCm.present ? data.cinturaCm.value : this.cinturaCm,
      sincronizado: data.sincronizado.present
          ? data.sincronizado.value
          : this.sincronizado,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Peso(')
          ..write('id: $id, ')
          ..write('pacienteId: $pacienteId, ')
          ..write('medidoEm: $medidoEm, ')
          ..write('pesoKg: $pesoKg, ')
          ..write('cinturaCm: $cinturaCm, ')
          ..write('sincronizado: $sincronizado')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, pacienteId, medidoEm, pesoKg, cinturaCm, sincronizado);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Peso &&
          other.id == this.id &&
          other.pacienteId == this.pacienteId &&
          other.medidoEm == this.medidoEm &&
          other.pesoKg == this.pesoKg &&
          other.cinturaCm == this.cinturaCm &&
          other.sincronizado == this.sincronizado);
}

class PesosCompanion extends UpdateCompanion<Peso> {
  final Value<String> id;
  final Value<String> pacienteId;
  final Value<DateTime> medidoEm;
  final Value<double> pesoKg;
  final Value<double?> cinturaCm;
  final Value<bool> sincronizado;
  final Value<int> rowid;
  const PesosCompanion({
    this.id = const Value.absent(),
    this.pacienteId = const Value.absent(),
    this.medidoEm = const Value.absent(),
    this.pesoKg = const Value.absent(),
    this.cinturaCm = const Value.absent(),
    this.sincronizado = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PesosCompanion.insert({
    required String id,
    required String pacienteId,
    required DateTime medidoEm,
    required double pesoKg,
    this.cinturaCm = const Value.absent(),
    this.sincronizado = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       pacienteId = Value(pacienteId),
       medidoEm = Value(medidoEm),
       pesoKg = Value(pesoKg);
  static Insertable<Peso> custom({
    Expression<String>? id,
    Expression<String>? pacienteId,
    Expression<DateTime>? medidoEm,
    Expression<double>? pesoKg,
    Expression<double>? cinturaCm,
    Expression<bool>? sincronizado,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (pacienteId != null) 'paciente_id': pacienteId,
      if (medidoEm != null) 'medido_em': medidoEm,
      if (pesoKg != null) 'peso_kg': pesoKg,
      if (cinturaCm != null) 'cintura_cm': cinturaCm,
      if (sincronizado != null) 'sincronizado': sincronizado,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PesosCompanion copyWith({
    Value<String>? id,
    Value<String>? pacienteId,
    Value<DateTime>? medidoEm,
    Value<double>? pesoKg,
    Value<double?>? cinturaCm,
    Value<bool>? sincronizado,
    Value<int>? rowid,
  }) {
    return PesosCompanion(
      id: id ?? this.id,
      pacienteId: pacienteId ?? this.pacienteId,
      medidoEm: medidoEm ?? this.medidoEm,
      pesoKg: pesoKg ?? this.pesoKg,
      cinturaCm: cinturaCm ?? this.cinturaCm,
      sincronizado: sincronizado ?? this.sincronizado,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (pacienteId.present) {
      map['paciente_id'] = Variable<String>(pacienteId.value);
    }
    if (medidoEm.present) {
      map['medido_em'] = Variable<DateTime>(medidoEm.value);
    }
    if (pesoKg.present) {
      map['peso_kg'] = Variable<double>(pesoKg.value);
    }
    if (cinturaCm.present) {
      map['cintura_cm'] = Variable<double>(cinturaCm.value);
    }
    if (sincronizado.present) {
      map['sincronizado'] = Variable<bool>(sincronizado.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PesosCompanion(')
          ..write('id: $id, ')
          ..write('pacienteId: $pacienteId, ')
          ..write('medidoEm: $medidoEm, ')
          ..write('pesoKg: $pesoKg, ')
          ..write('cinturaCm: $cinturaCm, ')
          ..write('sincronizado: $sincronizado, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AguaTable extends Agua with TableInfo<$AguaTable, RegistroAgua> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AguaTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _pacienteIdMeta = const VerificationMeta(
    'pacienteId',
  );
  @override
  late final GeneratedColumn<String> pacienteId = GeneratedColumn<String>(
    'paciente_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _registradoEmMeta = const VerificationMeta(
    'registradoEm',
  );
  @override
  late final GeneratedColumn<DateTime> registradoEm = GeneratedColumn<DateTime>(
    'registrado_em',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _mlMeta = const VerificationMeta('ml');
  @override
  late final GeneratedColumn<int> ml = GeneratedColumn<int>(
    'ml',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sincronizadoMeta = const VerificationMeta(
    'sincronizado',
  );
  @override
  late final GeneratedColumn<bool> sincronizado = GeneratedColumn<bool>(
    'sincronizado',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("sincronizado" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    pacienteId,
    registradoEm,
    ml,
    sincronizado,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'agua';
  @override
  VerificationContext validateIntegrity(
    Insertable<RegistroAgua> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('paciente_id')) {
      context.handle(
        _pacienteIdMeta,
        pacienteId.isAcceptableOrUnknown(data['paciente_id']!, _pacienteIdMeta),
      );
    } else if (isInserting) {
      context.missing(_pacienteIdMeta);
    }
    if (data.containsKey('registrado_em')) {
      context.handle(
        _registradoEmMeta,
        registradoEm.isAcceptableOrUnknown(
          data['registrado_em']!,
          _registradoEmMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_registradoEmMeta);
    }
    if (data.containsKey('ml')) {
      context.handle(_mlMeta, ml.isAcceptableOrUnknown(data['ml']!, _mlMeta));
    } else if (isInserting) {
      context.missing(_mlMeta);
    }
    if (data.containsKey('sincronizado')) {
      context.handle(
        _sincronizadoMeta,
        sincronizado.isAcceptableOrUnknown(
          data['sincronizado']!,
          _sincronizadoMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  RegistroAgua map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RegistroAgua(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      pacienteId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}paciente_id'],
      )!,
      registradoEm: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}registrado_em'],
      )!,
      ml: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}ml'],
      )!,
      sincronizado: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}sincronizado'],
      )!,
    );
  }

  @override
  $AguaTable createAlias(String alias) {
    return $AguaTable(attachedDatabase, alias);
  }
}

class RegistroAgua extends DataClass implements Insertable<RegistroAgua> {
  final String id;
  final String pacienteId;
  final DateTime registradoEm;
  final int ml;
  final bool sincronizado;
  const RegistroAgua({
    required this.id,
    required this.pacienteId,
    required this.registradoEm,
    required this.ml,
    required this.sincronizado,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['paciente_id'] = Variable<String>(pacienteId);
    map['registrado_em'] = Variable<DateTime>(registradoEm);
    map['ml'] = Variable<int>(ml);
    map['sincronizado'] = Variable<bool>(sincronizado);
    return map;
  }

  AguaCompanion toCompanion(bool nullToAbsent) {
    return AguaCompanion(
      id: Value(id),
      pacienteId: Value(pacienteId),
      registradoEm: Value(registradoEm),
      ml: Value(ml),
      sincronizado: Value(sincronizado),
    );
  }

  factory RegistroAgua.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RegistroAgua(
      id: serializer.fromJson<String>(json['id']),
      pacienteId: serializer.fromJson<String>(json['pacienteId']),
      registradoEm: serializer.fromJson<DateTime>(json['registradoEm']),
      ml: serializer.fromJson<int>(json['ml']),
      sincronizado: serializer.fromJson<bool>(json['sincronizado']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'pacienteId': serializer.toJson<String>(pacienteId),
      'registradoEm': serializer.toJson<DateTime>(registradoEm),
      'ml': serializer.toJson<int>(ml),
      'sincronizado': serializer.toJson<bool>(sincronizado),
    };
  }

  RegistroAgua copyWith({
    String? id,
    String? pacienteId,
    DateTime? registradoEm,
    int? ml,
    bool? sincronizado,
  }) => RegistroAgua(
    id: id ?? this.id,
    pacienteId: pacienteId ?? this.pacienteId,
    registradoEm: registradoEm ?? this.registradoEm,
    ml: ml ?? this.ml,
    sincronizado: sincronizado ?? this.sincronizado,
  );
  RegistroAgua copyWithCompanion(AguaCompanion data) {
    return RegistroAgua(
      id: data.id.present ? data.id.value : this.id,
      pacienteId: data.pacienteId.present
          ? data.pacienteId.value
          : this.pacienteId,
      registradoEm: data.registradoEm.present
          ? data.registradoEm.value
          : this.registradoEm,
      ml: data.ml.present ? data.ml.value : this.ml,
      sincronizado: data.sincronizado.present
          ? data.sincronizado.value
          : this.sincronizado,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RegistroAgua(')
          ..write('id: $id, ')
          ..write('pacienteId: $pacienteId, ')
          ..write('registradoEm: $registradoEm, ')
          ..write('ml: $ml, ')
          ..write('sincronizado: $sincronizado')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, pacienteId, registradoEm, ml, sincronizado);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RegistroAgua &&
          other.id == this.id &&
          other.pacienteId == this.pacienteId &&
          other.registradoEm == this.registradoEm &&
          other.ml == this.ml &&
          other.sincronizado == this.sincronizado);
}

class AguaCompanion extends UpdateCompanion<RegistroAgua> {
  final Value<String> id;
  final Value<String> pacienteId;
  final Value<DateTime> registradoEm;
  final Value<int> ml;
  final Value<bool> sincronizado;
  final Value<int> rowid;
  const AguaCompanion({
    this.id = const Value.absent(),
    this.pacienteId = const Value.absent(),
    this.registradoEm = const Value.absent(),
    this.ml = const Value.absent(),
    this.sincronizado = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AguaCompanion.insert({
    required String id,
    required String pacienteId,
    required DateTime registradoEm,
    required int ml,
    this.sincronizado = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       pacienteId = Value(pacienteId),
       registradoEm = Value(registradoEm),
       ml = Value(ml);
  static Insertable<RegistroAgua> custom({
    Expression<String>? id,
    Expression<String>? pacienteId,
    Expression<DateTime>? registradoEm,
    Expression<int>? ml,
    Expression<bool>? sincronizado,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (pacienteId != null) 'paciente_id': pacienteId,
      if (registradoEm != null) 'registrado_em': registradoEm,
      if (ml != null) 'ml': ml,
      if (sincronizado != null) 'sincronizado': sincronizado,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AguaCompanion copyWith({
    Value<String>? id,
    Value<String>? pacienteId,
    Value<DateTime>? registradoEm,
    Value<int>? ml,
    Value<bool>? sincronizado,
    Value<int>? rowid,
  }) {
    return AguaCompanion(
      id: id ?? this.id,
      pacienteId: pacienteId ?? this.pacienteId,
      registradoEm: registradoEm ?? this.registradoEm,
      ml: ml ?? this.ml,
      sincronizado: sincronizado ?? this.sincronizado,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (pacienteId.present) {
      map['paciente_id'] = Variable<String>(pacienteId.value);
    }
    if (registradoEm.present) {
      map['registrado_em'] = Variable<DateTime>(registradoEm.value);
    }
    if (ml.present) {
      map['ml'] = Variable<int>(ml.value);
    }
    if (sincronizado.present) {
      map['sincronizado'] = Variable<bool>(sincronizado.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AguaCompanion(')
          ..write('id: $id, ')
          ..write('pacienteId: $pacienteId, ')
          ..write('registradoEm: $registradoEm, ')
          ..write('ml: $ml, ')
          ..write('sincronizado: $sincronizado, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $FilaTable extends Fila with TableInfo<$FilaTable, ItemFila> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FilaTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _pacienteIdMeta = const VerificationMeta(
    'pacienteId',
  );
  @override
  late final GeneratedColumn<String> pacienteId = GeneratedColumn<String>(
    'paciente_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _tabelaMeta = const VerificationMeta('tabela');
  @override
  late final GeneratedColumn<String> tabela = GeneratedColumn<String>(
    'tabela',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _registroIdMeta = const VerificationMeta(
    'registroId',
  );
  @override
  late final GeneratedColumn<String> registroId = GeneratedColumn<String>(
    'registro_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _operacaoMeta = const VerificationMeta(
    'operacao',
  );
  @override
  late final GeneratedColumn<String> operacao = GeneratedColumn<String>(
    'operacao',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _criadoEmMeta = const VerificationMeta(
    'criadoEm',
  );
  @override
  late final GeneratedColumn<DateTime> criadoEm = GeneratedColumn<DateTime>(
    'criado_em',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _tentativasMeta = const VerificationMeta(
    'tentativas',
  );
  @override
  late final GeneratedColumn<int> tentativas = GeneratedColumn<int>(
    'tentativas',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _novoMeta = const VerificationMeta('novo');
  @override
  late final GeneratedColumn<bool> novo = GeneratedColumn<bool>(
    'novo',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("novo" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    pacienteId,
    tabela,
    registroId,
    operacao,
    criadoEm,
    tentativas,
    novo,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'fila';
  @override
  VerificationContext validateIntegrity(
    Insertable<ItemFila> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('paciente_id')) {
      context.handle(
        _pacienteIdMeta,
        pacienteId.isAcceptableOrUnknown(data['paciente_id']!, _pacienteIdMeta),
      );
    } else if (isInserting) {
      context.missing(_pacienteIdMeta);
    }
    if (data.containsKey('tabela')) {
      context.handle(
        _tabelaMeta,
        tabela.isAcceptableOrUnknown(data['tabela']!, _tabelaMeta),
      );
    } else if (isInserting) {
      context.missing(_tabelaMeta);
    }
    if (data.containsKey('registro_id')) {
      context.handle(
        _registroIdMeta,
        registroId.isAcceptableOrUnknown(data['registro_id']!, _registroIdMeta),
      );
    } else if (isInserting) {
      context.missing(_registroIdMeta);
    }
    if (data.containsKey('operacao')) {
      context.handle(
        _operacaoMeta,
        operacao.isAcceptableOrUnknown(data['operacao']!, _operacaoMeta),
      );
    } else if (isInserting) {
      context.missing(_operacaoMeta);
    }
    if (data.containsKey('criado_em')) {
      context.handle(
        _criadoEmMeta,
        criadoEm.isAcceptableOrUnknown(data['criado_em']!, _criadoEmMeta),
      );
    } else if (isInserting) {
      context.missing(_criadoEmMeta);
    }
    if (data.containsKey('tentativas')) {
      context.handle(
        _tentativasMeta,
        tentativas.isAcceptableOrUnknown(data['tentativas']!, _tentativasMeta),
      );
    }
    if (data.containsKey('novo')) {
      context.handle(
        _novoMeta,
        novo.isAcceptableOrUnknown(data['novo']!, _novoMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ItemFila map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ItemFila(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      pacienteId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}paciente_id'],
      )!,
      tabela: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tabela'],
      )!,
      registroId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}registro_id'],
      )!,
      operacao: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}operacao'],
      )!,
      criadoEm: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}criado_em'],
      )!,
      tentativas: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}tentativas'],
      )!,
      novo: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}novo'],
      )!,
    );
  }

  @override
  $FilaTable createAlias(String alias) {
    return $FilaTable(attachedDatabase, alias);
  }
}

class ItemFila extends DataClass implements Insertable<ItemFila> {
  final int id;
  final String pacienteId;
  final String tabela;
  final String registroId;

  /// 'upsert' ou 'delete'.
  final String operacao;
  final DateTime criadoEm;
  final int tentativas;

  /// Nenhuma tentativa de envio feita: o registro certamente não está no
  /// servidor. Qualquer tentativa (mesmo sem resposta) zera este sinalizador.
  final bool novo;
  const ItemFila({
    required this.id,
    required this.pacienteId,
    required this.tabela,
    required this.registroId,
    required this.operacao,
    required this.criadoEm,
    required this.tentativas,
    required this.novo,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['paciente_id'] = Variable<String>(pacienteId);
    map['tabela'] = Variable<String>(tabela);
    map['registro_id'] = Variable<String>(registroId);
    map['operacao'] = Variable<String>(operacao);
    map['criado_em'] = Variable<DateTime>(criadoEm);
    map['tentativas'] = Variable<int>(tentativas);
    map['novo'] = Variable<bool>(novo);
    return map;
  }

  FilaCompanion toCompanion(bool nullToAbsent) {
    return FilaCompanion(
      id: Value(id),
      pacienteId: Value(pacienteId),
      tabela: Value(tabela),
      registroId: Value(registroId),
      operacao: Value(operacao),
      criadoEm: Value(criadoEm),
      tentativas: Value(tentativas),
      novo: Value(novo),
    );
  }

  factory ItemFila.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ItemFila(
      id: serializer.fromJson<int>(json['id']),
      pacienteId: serializer.fromJson<String>(json['pacienteId']),
      tabela: serializer.fromJson<String>(json['tabela']),
      registroId: serializer.fromJson<String>(json['registroId']),
      operacao: serializer.fromJson<String>(json['operacao']),
      criadoEm: serializer.fromJson<DateTime>(json['criadoEm']),
      tentativas: serializer.fromJson<int>(json['tentativas']),
      novo: serializer.fromJson<bool>(json['novo']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'pacienteId': serializer.toJson<String>(pacienteId),
      'tabela': serializer.toJson<String>(tabela),
      'registroId': serializer.toJson<String>(registroId),
      'operacao': serializer.toJson<String>(operacao),
      'criadoEm': serializer.toJson<DateTime>(criadoEm),
      'tentativas': serializer.toJson<int>(tentativas),
      'novo': serializer.toJson<bool>(novo),
    };
  }

  ItemFila copyWith({
    int? id,
    String? pacienteId,
    String? tabela,
    String? registroId,
    String? operacao,
    DateTime? criadoEm,
    int? tentativas,
    bool? novo,
  }) => ItemFila(
    id: id ?? this.id,
    pacienteId: pacienteId ?? this.pacienteId,
    tabela: tabela ?? this.tabela,
    registroId: registroId ?? this.registroId,
    operacao: operacao ?? this.operacao,
    criadoEm: criadoEm ?? this.criadoEm,
    tentativas: tentativas ?? this.tentativas,
    novo: novo ?? this.novo,
  );
  ItemFila copyWithCompanion(FilaCompanion data) {
    return ItemFila(
      id: data.id.present ? data.id.value : this.id,
      pacienteId: data.pacienteId.present
          ? data.pacienteId.value
          : this.pacienteId,
      tabela: data.tabela.present ? data.tabela.value : this.tabela,
      registroId: data.registroId.present
          ? data.registroId.value
          : this.registroId,
      operacao: data.operacao.present ? data.operacao.value : this.operacao,
      criadoEm: data.criadoEm.present ? data.criadoEm.value : this.criadoEm,
      tentativas: data.tentativas.present
          ? data.tentativas.value
          : this.tentativas,
      novo: data.novo.present ? data.novo.value : this.novo,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ItemFila(')
          ..write('id: $id, ')
          ..write('pacienteId: $pacienteId, ')
          ..write('tabela: $tabela, ')
          ..write('registroId: $registroId, ')
          ..write('operacao: $operacao, ')
          ..write('criadoEm: $criadoEm, ')
          ..write('tentativas: $tentativas, ')
          ..write('novo: $novo')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    pacienteId,
    tabela,
    registroId,
    operacao,
    criadoEm,
    tentativas,
    novo,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ItemFila &&
          other.id == this.id &&
          other.pacienteId == this.pacienteId &&
          other.tabela == this.tabela &&
          other.registroId == this.registroId &&
          other.operacao == this.operacao &&
          other.criadoEm == this.criadoEm &&
          other.tentativas == this.tentativas &&
          other.novo == this.novo);
}

class FilaCompanion extends UpdateCompanion<ItemFila> {
  final Value<int> id;
  final Value<String> pacienteId;
  final Value<String> tabela;
  final Value<String> registroId;
  final Value<String> operacao;
  final Value<DateTime> criadoEm;
  final Value<int> tentativas;
  final Value<bool> novo;
  const FilaCompanion({
    this.id = const Value.absent(),
    this.pacienteId = const Value.absent(),
    this.tabela = const Value.absent(),
    this.registroId = const Value.absent(),
    this.operacao = const Value.absent(),
    this.criadoEm = const Value.absent(),
    this.tentativas = const Value.absent(),
    this.novo = const Value.absent(),
  });
  FilaCompanion.insert({
    this.id = const Value.absent(),
    required String pacienteId,
    required String tabela,
    required String registroId,
    required String operacao,
    required DateTime criadoEm,
    this.tentativas = const Value.absent(),
    this.novo = const Value.absent(),
  }) : pacienteId = Value(pacienteId),
       tabela = Value(tabela),
       registroId = Value(registroId),
       operacao = Value(operacao),
       criadoEm = Value(criadoEm);
  static Insertable<ItemFila> custom({
    Expression<int>? id,
    Expression<String>? pacienteId,
    Expression<String>? tabela,
    Expression<String>? registroId,
    Expression<String>? operacao,
    Expression<DateTime>? criadoEm,
    Expression<int>? tentativas,
    Expression<bool>? novo,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (pacienteId != null) 'paciente_id': pacienteId,
      if (tabela != null) 'tabela': tabela,
      if (registroId != null) 'registro_id': registroId,
      if (operacao != null) 'operacao': operacao,
      if (criadoEm != null) 'criado_em': criadoEm,
      if (tentativas != null) 'tentativas': tentativas,
      if (novo != null) 'novo': novo,
    });
  }

  FilaCompanion copyWith({
    Value<int>? id,
    Value<String>? pacienteId,
    Value<String>? tabela,
    Value<String>? registroId,
    Value<String>? operacao,
    Value<DateTime>? criadoEm,
    Value<int>? tentativas,
    Value<bool>? novo,
  }) {
    return FilaCompanion(
      id: id ?? this.id,
      pacienteId: pacienteId ?? this.pacienteId,
      tabela: tabela ?? this.tabela,
      registroId: registroId ?? this.registroId,
      operacao: operacao ?? this.operacao,
      criadoEm: criadoEm ?? this.criadoEm,
      tentativas: tentativas ?? this.tentativas,
      novo: novo ?? this.novo,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (pacienteId.present) {
      map['paciente_id'] = Variable<String>(pacienteId.value);
    }
    if (tabela.present) {
      map['tabela'] = Variable<String>(tabela.value);
    }
    if (registroId.present) {
      map['registro_id'] = Variable<String>(registroId.value);
    }
    if (operacao.present) {
      map['operacao'] = Variable<String>(operacao.value);
    }
    if (criadoEm.present) {
      map['criado_em'] = Variable<DateTime>(criadoEm.value);
    }
    if (tentativas.present) {
      map['tentativas'] = Variable<int>(tentativas.value);
    }
    if (novo.present) {
      map['novo'] = Variable<bool>(novo.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FilaCompanion(')
          ..write('id: $id, ')
          ..write('pacienteId: $pacienteId, ')
          ..write('tabela: $tabela, ')
          ..write('registroId: $registroId, ')
          ..write('operacao: $operacao, ')
          ..write('criadoEm: $criadoEm, ')
          ..write('tentativas: $tentativas, ')
          ..write('novo: $novo')
          ..write(')'))
        .toString();
  }
}

class $FalhasSyncTable extends FalhasSync
    with TableInfo<$FalhasSyncTable, FalhaSync> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FalhasSyncTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _tabelaMeta = const VerificationMeta('tabela');
  @override
  late final GeneratedColumn<String> tabela = GeneratedColumn<String>(
    'tabela',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _registroIdMeta = const VerificationMeta(
    'registroId',
  );
  @override
  late final GeneratedColumn<String> registroId = GeneratedColumn<String>(
    'registro_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _operacaoMeta = const VerificationMeta(
    'operacao',
  );
  @override
  late final GeneratedColumn<String> operacao = GeneratedColumn<String>(
    'operacao',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _erroMeta = const VerificationMeta('erro');
  @override
  late final GeneratedColumn<String> erro = GeneratedColumn<String>(
    'erro',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _falhouEmMeta = const VerificationMeta(
    'falhouEm',
  );
  @override
  late final GeneratedColumn<DateTime> falhouEm = GeneratedColumn<DateTime>(
    'falhou_em',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    tabela,
    registroId,
    operacao,
    erro,
    falhouEm,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'falhas_sync';
  @override
  VerificationContext validateIntegrity(
    Insertable<FalhaSync> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('tabela')) {
      context.handle(
        _tabelaMeta,
        tabela.isAcceptableOrUnknown(data['tabela']!, _tabelaMeta),
      );
    } else if (isInserting) {
      context.missing(_tabelaMeta);
    }
    if (data.containsKey('registro_id')) {
      context.handle(
        _registroIdMeta,
        registroId.isAcceptableOrUnknown(data['registro_id']!, _registroIdMeta),
      );
    } else if (isInserting) {
      context.missing(_registroIdMeta);
    }
    if (data.containsKey('operacao')) {
      context.handle(
        _operacaoMeta,
        operacao.isAcceptableOrUnknown(data['operacao']!, _operacaoMeta),
      );
    } else if (isInserting) {
      context.missing(_operacaoMeta);
    }
    if (data.containsKey('erro')) {
      context.handle(
        _erroMeta,
        erro.isAcceptableOrUnknown(data['erro']!, _erroMeta),
      );
    } else if (isInserting) {
      context.missing(_erroMeta);
    }
    if (data.containsKey('falhou_em')) {
      context.handle(
        _falhouEmMeta,
        falhouEm.isAcceptableOrUnknown(data['falhou_em']!, _falhouEmMeta),
      );
    } else if (isInserting) {
      context.missing(_falhouEmMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  FalhaSync map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FalhaSync(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      tabela: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tabela'],
      )!,
      registroId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}registro_id'],
      )!,
      operacao: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}operacao'],
      )!,
      erro: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}erro'],
      )!,
      falhouEm: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}falhou_em'],
      )!,
    );
  }

  @override
  $FalhasSyncTable createAlias(String alias) {
    return $FalhasSyncTable(attachedDatabase, alias);
  }
}

class FalhaSync extends DataClass implements Insertable<FalhaSync> {
  final int id;
  final String tabela;
  final String registroId;
  final String operacao;
  final String erro;
  final DateTime falhouEm;
  const FalhaSync({
    required this.id,
    required this.tabela,
    required this.registroId,
    required this.operacao,
    required this.erro,
    required this.falhouEm,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['tabela'] = Variable<String>(tabela);
    map['registro_id'] = Variable<String>(registroId);
    map['operacao'] = Variable<String>(operacao);
    map['erro'] = Variable<String>(erro);
    map['falhou_em'] = Variable<DateTime>(falhouEm);
    return map;
  }

  FalhasSyncCompanion toCompanion(bool nullToAbsent) {
    return FalhasSyncCompanion(
      id: Value(id),
      tabela: Value(tabela),
      registroId: Value(registroId),
      operacao: Value(operacao),
      erro: Value(erro),
      falhouEm: Value(falhouEm),
    );
  }

  factory FalhaSync.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FalhaSync(
      id: serializer.fromJson<int>(json['id']),
      tabela: serializer.fromJson<String>(json['tabela']),
      registroId: serializer.fromJson<String>(json['registroId']),
      operacao: serializer.fromJson<String>(json['operacao']),
      erro: serializer.fromJson<String>(json['erro']),
      falhouEm: serializer.fromJson<DateTime>(json['falhouEm']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'tabela': serializer.toJson<String>(tabela),
      'registroId': serializer.toJson<String>(registroId),
      'operacao': serializer.toJson<String>(operacao),
      'erro': serializer.toJson<String>(erro),
      'falhouEm': serializer.toJson<DateTime>(falhouEm),
    };
  }

  FalhaSync copyWith({
    int? id,
    String? tabela,
    String? registroId,
    String? operacao,
    String? erro,
    DateTime? falhouEm,
  }) => FalhaSync(
    id: id ?? this.id,
    tabela: tabela ?? this.tabela,
    registroId: registroId ?? this.registroId,
    operacao: operacao ?? this.operacao,
    erro: erro ?? this.erro,
    falhouEm: falhouEm ?? this.falhouEm,
  );
  FalhaSync copyWithCompanion(FalhasSyncCompanion data) {
    return FalhaSync(
      id: data.id.present ? data.id.value : this.id,
      tabela: data.tabela.present ? data.tabela.value : this.tabela,
      registroId: data.registroId.present
          ? data.registroId.value
          : this.registroId,
      operacao: data.operacao.present ? data.operacao.value : this.operacao,
      erro: data.erro.present ? data.erro.value : this.erro,
      falhouEm: data.falhouEm.present ? data.falhouEm.value : this.falhouEm,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FalhaSync(')
          ..write('id: $id, ')
          ..write('tabela: $tabela, ')
          ..write('registroId: $registroId, ')
          ..write('operacao: $operacao, ')
          ..write('erro: $erro, ')
          ..write('falhouEm: $falhouEm')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, tabela, registroId, operacao, erro, falhouEm);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FalhaSync &&
          other.id == this.id &&
          other.tabela == this.tabela &&
          other.registroId == this.registroId &&
          other.operacao == this.operacao &&
          other.erro == this.erro &&
          other.falhouEm == this.falhouEm);
}

class FalhasSyncCompanion extends UpdateCompanion<FalhaSync> {
  final Value<int> id;
  final Value<String> tabela;
  final Value<String> registroId;
  final Value<String> operacao;
  final Value<String> erro;
  final Value<DateTime> falhouEm;
  const FalhasSyncCompanion({
    this.id = const Value.absent(),
    this.tabela = const Value.absent(),
    this.registroId = const Value.absent(),
    this.operacao = const Value.absent(),
    this.erro = const Value.absent(),
    this.falhouEm = const Value.absent(),
  });
  FalhasSyncCompanion.insert({
    this.id = const Value.absent(),
    required String tabela,
    required String registroId,
    required String operacao,
    required String erro,
    required DateTime falhouEm,
  }) : tabela = Value(tabela),
       registroId = Value(registroId),
       operacao = Value(operacao),
       erro = Value(erro),
       falhouEm = Value(falhouEm);
  static Insertable<FalhaSync> custom({
    Expression<int>? id,
    Expression<String>? tabela,
    Expression<String>? registroId,
    Expression<String>? operacao,
    Expression<String>? erro,
    Expression<DateTime>? falhouEm,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (tabela != null) 'tabela': tabela,
      if (registroId != null) 'registro_id': registroId,
      if (operacao != null) 'operacao': operacao,
      if (erro != null) 'erro': erro,
      if (falhouEm != null) 'falhou_em': falhouEm,
    });
  }

  FalhasSyncCompanion copyWith({
    Value<int>? id,
    Value<String>? tabela,
    Value<String>? registroId,
    Value<String>? operacao,
    Value<String>? erro,
    Value<DateTime>? falhouEm,
  }) {
    return FalhasSyncCompanion(
      id: id ?? this.id,
      tabela: tabela ?? this.tabela,
      registroId: registroId ?? this.registroId,
      operacao: operacao ?? this.operacao,
      erro: erro ?? this.erro,
      falhouEm: falhouEm ?? this.falhouEm,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (tabela.present) {
      map['tabela'] = Variable<String>(tabela.value);
    }
    if (registroId.present) {
      map['registro_id'] = Variable<String>(registroId.value);
    }
    if (operacao.present) {
      map['operacao'] = Variable<String>(operacao.value);
    }
    if (erro.present) {
      map['erro'] = Variable<String>(erro.value);
    }
    if (falhouEm.present) {
      map['falhou_em'] = Variable<DateTime>(falhouEm.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FalhasSyncCompanion(')
          ..write('id: $id, ')
          ..write('tabela: $tabela, ')
          ..write('registroId: $registroId, ')
          ..write('operacao: $operacao, ')
          ..write('erro: $erro, ')
          ..write('falhouEm: $falhouEm')
          ..write(')'))
        .toString();
  }
}

class $CacheTable extends Cache with TableInfo<$CacheTable, ItemCache> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CacheTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _chaveMeta = const VerificationMeta('chave');
  @override
  late final GeneratedColumn<String> chave = GeneratedColumn<String>(
    'chave',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _jsonMeta = const VerificationMeta('json');
  @override
  late final GeneratedColumn<String> json = GeneratedColumn<String>(
    'json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _atualizadoEmMeta = const VerificationMeta(
    'atualizadoEm',
  );
  @override
  late final GeneratedColumn<DateTime> atualizadoEm = GeneratedColumn<DateTime>(
    'atualizado_em',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [chave, json, atualizadoEm];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cache';
  @override
  VerificationContext validateIntegrity(
    Insertable<ItemCache> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('chave')) {
      context.handle(
        _chaveMeta,
        chave.isAcceptableOrUnknown(data['chave']!, _chaveMeta),
      );
    } else if (isInserting) {
      context.missing(_chaveMeta);
    }
    if (data.containsKey('json')) {
      context.handle(
        _jsonMeta,
        json.isAcceptableOrUnknown(data['json']!, _jsonMeta),
      );
    } else if (isInserting) {
      context.missing(_jsonMeta);
    }
    if (data.containsKey('atualizado_em')) {
      context.handle(
        _atualizadoEmMeta,
        atualizadoEm.isAcceptableOrUnknown(
          data['atualizado_em']!,
          _atualizadoEmMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_atualizadoEmMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {chave};
  @override
  ItemCache map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ItemCache(
      chave: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}chave'],
      )!,
      json: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}json'],
      )!,
      atualizadoEm: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}atualizado_em'],
      )!,
    );
  }

  @override
  $CacheTable createAlias(String alias) {
    return $CacheTable(attachedDatabase, alias);
  }
}

class ItemCache extends DataClass implements Insertable<ItemCache> {
  final String chave;
  final String json;
  final DateTime atualizadoEm;
  const ItemCache({
    required this.chave,
    required this.json,
    required this.atualizadoEm,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['chave'] = Variable<String>(chave);
    map['json'] = Variable<String>(json);
    map['atualizado_em'] = Variable<DateTime>(atualizadoEm);
    return map;
  }

  CacheCompanion toCompanion(bool nullToAbsent) {
    return CacheCompanion(
      chave: Value(chave),
      json: Value(json),
      atualizadoEm: Value(atualizadoEm),
    );
  }

  factory ItemCache.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ItemCache(
      chave: serializer.fromJson<String>(json['chave']),
      json: serializer.fromJson<String>(json['json']),
      atualizadoEm: serializer.fromJson<DateTime>(json['atualizadoEm']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'chave': serializer.toJson<String>(chave),
      'json': serializer.toJson<String>(json),
      'atualizadoEm': serializer.toJson<DateTime>(atualizadoEm),
    };
  }

  ItemCache copyWith({String? chave, String? json, DateTime? atualizadoEm}) =>
      ItemCache(
        chave: chave ?? this.chave,
        json: json ?? this.json,
        atualizadoEm: atualizadoEm ?? this.atualizadoEm,
      );
  ItemCache copyWithCompanion(CacheCompanion data) {
    return ItemCache(
      chave: data.chave.present ? data.chave.value : this.chave,
      json: data.json.present ? data.json.value : this.json,
      atualizadoEm: data.atualizadoEm.present
          ? data.atualizadoEm.value
          : this.atualizadoEm,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ItemCache(')
          ..write('chave: $chave, ')
          ..write('json: $json, ')
          ..write('atualizadoEm: $atualizadoEm')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(chave, json, atualizadoEm);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ItemCache &&
          other.chave == this.chave &&
          other.json == this.json &&
          other.atualizadoEm == this.atualizadoEm);
}

class CacheCompanion extends UpdateCompanion<ItemCache> {
  final Value<String> chave;
  final Value<String> json;
  final Value<DateTime> atualizadoEm;
  final Value<int> rowid;
  const CacheCompanion({
    this.chave = const Value.absent(),
    this.json = const Value.absent(),
    this.atualizadoEm = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CacheCompanion.insert({
    required String chave,
    required String json,
    required DateTime atualizadoEm,
    this.rowid = const Value.absent(),
  }) : chave = Value(chave),
       json = Value(json),
       atualizadoEm = Value(atualizadoEm);
  static Insertable<ItemCache> custom({
    Expression<String>? chave,
    Expression<String>? json,
    Expression<DateTime>? atualizadoEm,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (chave != null) 'chave': chave,
      if (json != null) 'json': json,
      if (atualizadoEm != null) 'atualizado_em': atualizadoEm,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CacheCompanion copyWith({
    Value<String>? chave,
    Value<String>? json,
    Value<DateTime>? atualizadoEm,
    Value<int>? rowid,
  }) {
    return CacheCompanion(
      chave: chave ?? this.chave,
      json: json ?? this.json,
      atualizadoEm: atualizadoEm ?? this.atualizadoEm,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (chave.present) {
      map['chave'] = Variable<String>(chave.value);
    }
    if (json.present) {
      map['json'] = Variable<String>(json.value);
    }
    if (atualizadoEm.present) {
      map['atualizado_em'] = Variable<DateTime>(atualizadoEm.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CacheCompanion(')
          ..write('chave: $chave, ')
          ..write('json: $json, ')
          ..write('atualizadoEm: $atualizadoEm, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$BancoLocal extends GeneratedDatabase {
  _$BancoLocal(QueryExecutor e) : super(e);
  $BancoLocalManager get managers => $BancoLocalManager(this);
  late final $AplicacoesTable aplicacoes = $AplicacoesTable(this);
  late final $SintomasTable sintomas = $SintomasTable(this);
  late final $PesosTable pesos = $PesosTable(this);
  late final $AguaTable agua = $AguaTable(this);
  late final $FilaTable fila = $FilaTable(this);
  late final $FalhasSyncTable falhasSync = $FalhasSyncTable(this);
  late final $CacheTable cache = $CacheTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    aplicacoes,
    sintomas,
    pesos,
    agua,
    fila,
    falhasSync,
    cache,
  ];
}

typedef $$AplicacoesTableCreateCompanionBuilder = AplicacoesCompanion Function({
  required String id,
  required String pacienteId,
  required DateTime aplicadaEm,
  required String doseTexto,
  required LocalAplicacao local,
  Value<bool> sincronizado,
  Value<int> rowid,
});
typedef $$AplicacoesTableUpdateCompanionBuilder = AplicacoesCompanion Function({
  Value<String> id,
  Value<String> pacienteId,
  Value<DateTime> aplicadaEm,
  Value<String> doseTexto,
  Value<LocalAplicacao> local,
  Value<bool> sincronizado,
  Value<int> rowid,
});

class $$AplicacoesTableFilterComposer
    extends Composer<_$BancoLocal, $AplicacoesTable> {
  $$AplicacoesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get pacienteId => $composableBuilder(
    column: $table.pacienteId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get aplicadaEm => $composableBuilder(
    column: $table.aplicadaEm,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get doseTexto => $composableBuilder(
    column: $table.doseTexto,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<LocalAplicacao, LocalAplicacao, String>
  get local => $composableBuilder(
    column: $table.local,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<bool> get sincronizado => $composableBuilder(
    column: $table.sincronizado,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AplicacoesTableOrderingComposer
    extends Composer<_$BancoLocal, $AplicacoesTable> {
  $$AplicacoesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get pacienteId => $composableBuilder(
    column: $table.pacienteId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get aplicadaEm => $composableBuilder(
    column: $table.aplicadaEm,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get doseTexto => $composableBuilder(
    column: $table.doseTexto,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get local => $composableBuilder(
    column: $table.local,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get sincronizado => $composableBuilder(
    column: $table.sincronizado,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AplicacoesTableAnnotationComposer
    extends Composer<_$BancoLocal, $AplicacoesTable> {
  $$AplicacoesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get pacienteId => $composableBuilder(
    column: $table.pacienteId,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get aplicadaEm => $composableBuilder(
    column: $table.aplicadaEm,
    builder: (column) => column,
  );

  GeneratedColumn<String> get doseTexto =>
      $composableBuilder(column: $table.doseTexto, builder: (column) => column);

  GeneratedColumnWithTypeConverter<LocalAplicacao, String> get local =>
      $composableBuilder(column: $table.local, builder: (column) => column);

  GeneratedColumn<bool> get sincronizado => $composableBuilder(
    column: $table.sincronizado,
    builder: (column) => column,
  );
}

class $$AplicacoesTableTableManager
    extends
        RootTableManager<
          _$BancoLocal,
          $AplicacoesTable,
          Aplicacao,
          $$AplicacoesTableFilterComposer,
          $$AplicacoesTableOrderingComposer,
          $$AplicacoesTableAnnotationComposer,
          $$AplicacoesTableCreateCompanionBuilder,
          $$AplicacoesTableUpdateCompanionBuilder,
          (
            Aplicacao,
            BaseReferences<_$BancoLocal, $AplicacoesTable, Aplicacao>,
          ),
          Aplicacao,
          PrefetchHooks Function()
        > {
  $$AplicacoesTableTableManager(_$BancoLocal db, $AplicacoesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AplicacoesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AplicacoesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AplicacoesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> pacienteId = const Value.absent(),
                Value<DateTime> aplicadaEm = const Value.absent(),
                Value<String> doseTexto = const Value.absent(),
                Value<LocalAplicacao> local = const Value.absent(),
                Value<bool> sincronizado = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AplicacoesCompanion(
                id: id,
                pacienteId: pacienteId,
                aplicadaEm: aplicadaEm,
                doseTexto: doseTexto,
                local: local,
                sincronizado: sincronizado,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String pacienteId,
                required DateTime aplicadaEm,
                required String doseTexto,
                required LocalAplicacao local,
                Value<bool> sincronizado = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AplicacoesCompanion.insert(
                id: id,
                pacienteId: pacienteId,
                aplicadaEm: aplicadaEm,
                doseTexto: doseTexto,
                local: local,
                sincronizado: sincronizado,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AplicacoesTable, Aplicacao>(table),
                  BaseReferences<_$BancoLocal, $AplicacoesTable, Aplicacao>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AplicacoesTableProcessedTableManager =
    ProcessedTableManager<
      _$BancoLocal,
      $AplicacoesTable,
      Aplicacao,
      $$AplicacoesTableFilterComposer,
      $$AplicacoesTableOrderingComposer,
      $$AplicacoesTableAnnotationComposer,
      $$AplicacoesTableCreateCompanionBuilder,
      $$AplicacoesTableUpdateCompanionBuilder,
      (Aplicacao, BaseReferences<_$BancoLocal, $AplicacoesTable, Aplicacao>),
      Aplicacao,
      PrefetchHooks Function()
    >;
typedef $$SintomasTableCreateCompanionBuilder = SintomasCompanion Function({
  required String id,
  required String pacienteId,
  required DateTime dia,
  Value<int?> nausea,
  Value<int?> vomito,
  Value<int?> intestinoPreso,
  Value<int?> azia,
  Value<int?> cansaco,
  Value<int?> tontura,
  Value<int?> faltaApetite,
  Value<int?> diarreia,
  Value<List<String>> alarmes,
  Value<String?> nota,
  Value<bool> sincronizado,
  Value<int> rowid,
});
typedef $$SintomasTableUpdateCompanionBuilder = SintomasCompanion Function({
  Value<String> id,
  Value<String> pacienteId,
  Value<DateTime> dia,
  Value<int?> nausea,
  Value<int?> vomito,
  Value<int?> intestinoPreso,
  Value<int?> azia,
  Value<int?> cansaco,
  Value<int?> tontura,
  Value<int?> faltaApetite,
  Value<int?> diarreia,
  Value<List<String>> alarmes,
  Value<String?> nota,
  Value<bool> sincronizado,
  Value<int> rowid,
});

class $$SintomasTableFilterComposer
    extends Composer<_$BancoLocal, $SintomasTable> {
  $$SintomasTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get pacienteId => $composableBuilder(
    column: $table.pacienteId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get dia => $composableBuilder(
    column: $table.dia,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get nausea => $composableBuilder(
    column: $table.nausea,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get vomito => $composableBuilder(
    column: $table.vomito,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get intestinoPreso => $composableBuilder(
    column: $table.intestinoPreso,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get azia => $composableBuilder(
    column: $table.azia,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get cansaco => $composableBuilder(
    column: $table.cansaco,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get tontura => $composableBuilder(
    column: $table.tontura,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get faltaApetite => $composableBuilder(
    column: $table.faltaApetite,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get diarreia => $composableBuilder(
    column: $table.diarreia,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<List<String>, List<String>, String>
  get alarmes => $composableBuilder(
    column: $table.alarmes,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<String> get nota => $composableBuilder(
    column: $table.nota,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get sincronizado => $composableBuilder(
    column: $table.sincronizado,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SintomasTableOrderingComposer
    extends Composer<_$BancoLocal, $SintomasTable> {
  $$SintomasTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get pacienteId => $composableBuilder(
    column: $table.pacienteId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get dia => $composableBuilder(
    column: $table.dia,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get nausea => $composableBuilder(
    column: $table.nausea,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get vomito => $composableBuilder(
    column: $table.vomito,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get intestinoPreso => $composableBuilder(
    column: $table.intestinoPreso,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get azia => $composableBuilder(
    column: $table.azia,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get cansaco => $composableBuilder(
    column: $table.cansaco,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get tontura => $composableBuilder(
    column: $table.tontura,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get faltaApetite => $composableBuilder(
    column: $table.faltaApetite,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get diarreia => $composableBuilder(
    column: $table.diarreia,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get alarmes => $composableBuilder(
    column: $table.alarmes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nota => $composableBuilder(
    column: $table.nota,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get sincronizado => $composableBuilder(
    column: $table.sincronizado,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SintomasTableAnnotationComposer
    extends Composer<_$BancoLocal, $SintomasTable> {
  $$SintomasTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get pacienteId => $composableBuilder(
    column: $table.pacienteId,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get dia =>
      $composableBuilder(column: $table.dia, builder: (column) => column);

  GeneratedColumn<int> get nausea =>
      $composableBuilder(column: $table.nausea, builder: (column) => column);

  GeneratedColumn<int> get vomito =>
      $composableBuilder(column: $table.vomito, builder: (column) => column);

  GeneratedColumn<int> get intestinoPreso => $composableBuilder(
    column: $table.intestinoPreso,
    builder: (column) => column,
  );

  GeneratedColumn<int> get azia =>
      $composableBuilder(column: $table.azia, builder: (column) => column);

  GeneratedColumn<int> get cansaco =>
      $composableBuilder(column: $table.cansaco, builder: (column) => column);

  GeneratedColumn<int> get tontura =>
      $composableBuilder(column: $table.tontura, builder: (column) => column);

  GeneratedColumn<int> get faltaApetite => $composableBuilder(
    column: $table.faltaApetite,
    builder: (column) => column,
  );

  GeneratedColumn<int> get diarreia =>
      $composableBuilder(column: $table.diarreia, builder: (column) => column);

  GeneratedColumnWithTypeConverter<List<String>, String> get alarmes =>
      $composableBuilder(column: $table.alarmes, builder: (column) => column);

  GeneratedColumn<String> get nota =>
      $composableBuilder(column: $table.nota, builder: (column) => column);

  GeneratedColumn<bool> get sincronizado => $composableBuilder(
    column: $table.sincronizado,
    builder: (column) => column,
  );
}

class $$SintomasTableTableManager
    extends
        RootTableManager<
          _$BancoLocal,
          $SintomasTable,
          Sintoma,
          $$SintomasTableFilterComposer,
          $$SintomasTableOrderingComposer,
          $$SintomasTableAnnotationComposer,
          $$SintomasTableCreateCompanionBuilder,
          $$SintomasTableUpdateCompanionBuilder,
          (Sintoma, BaseReferences<_$BancoLocal, $SintomasTable, Sintoma>),
          Sintoma,
          PrefetchHooks Function()
        > {
  $$SintomasTableTableManager(_$BancoLocal db, $SintomasTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SintomasTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SintomasTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SintomasTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> pacienteId = const Value.absent(),
                Value<DateTime> dia = const Value.absent(),
                Value<int?> nausea = const Value.absent(),
                Value<int?> vomito = const Value.absent(),
                Value<int?> intestinoPreso = const Value.absent(),
                Value<int?> azia = const Value.absent(),
                Value<int?> cansaco = const Value.absent(),
                Value<int?> tontura = const Value.absent(),
                Value<int?> faltaApetite = const Value.absent(),
                Value<int?> diarreia = const Value.absent(),
                Value<List<String>> alarmes = const Value.absent(),
                Value<String?> nota = const Value.absent(),
                Value<bool> sincronizado = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SintomasCompanion(
                id: id,
                pacienteId: pacienteId,
                dia: dia,
                nausea: nausea,
                vomito: vomito,
                intestinoPreso: intestinoPreso,
                azia: azia,
                cansaco: cansaco,
                tontura: tontura,
                faltaApetite: faltaApetite,
                diarreia: diarreia,
                alarmes: alarmes,
                nota: nota,
                sincronizado: sincronizado,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String pacienteId,
                required DateTime dia,
                Value<int?> nausea = const Value.absent(),
                Value<int?> vomito = const Value.absent(),
                Value<int?> intestinoPreso = const Value.absent(),
                Value<int?> azia = const Value.absent(),
                Value<int?> cansaco = const Value.absent(),
                Value<int?> tontura = const Value.absent(),
                Value<int?> faltaApetite = const Value.absent(),
                Value<int?> diarreia = const Value.absent(),
                Value<List<String>> alarmes = const Value.absent(),
                Value<String?> nota = const Value.absent(),
                Value<bool> sincronizado = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SintomasCompanion.insert(
                id: id,
                pacienteId: pacienteId,
                dia: dia,
                nausea: nausea,
                vomito: vomito,
                intestinoPreso: intestinoPreso,
                azia: azia,
                cansaco: cansaco,
                tontura: tontura,
                faltaApetite: faltaApetite,
                diarreia: diarreia,
                alarmes: alarmes,
                nota: nota,
                sincronizado: sincronizado,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SintomasTable, Sintoma>(table),
                  BaseReferences<_$BancoLocal, $SintomasTable, Sintoma>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SintomasTableProcessedTableManager =
    ProcessedTableManager<
      _$BancoLocal,
      $SintomasTable,
      Sintoma,
      $$SintomasTableFilterComposer,
      $$SintomasTableOrderingComposer,
      $$SintomasTableAnnotationComposer,
      $$SintomasTableCreateCompanionBuilder,
      $$SintomasTableUpdateCompanionBuilder,
      (Sintoma, BaseReferences<_$BancoLocal, $SintomasTable, Sintoma>),
      Sintoma,
      PrefetchHooks Function()
    >;
typedef $$PesosTableCreateCompanionBuilder = PesosCompanion Function({
  required String id,
  required String pacienteId,
  required DateTime medidoEm,
  required double pesoKg,
  Value<double?> cinturaCm,
  Value<bool> sincronizado,
  Value<int> rowid,
});
typedef $$PesosTableUpdateCompanionBuilder = PesosCompanion Function({
  Value<String> id,
  Value<String> pacienteId,
  Value<DateTime> medidoEm,
  Value<double> pesoKg,
  Value<double?> cinturaCm,
  Value<bool> sincronizado,
  Value<int> rowid,
});

class $$PesosTableFilterComposer extends Composer<_$BancoLocal, $PesosTable> {
  $$PesosTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get pacienteId => $composableBuilder(
    column: $table.pacienteId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get medidoEm => $composableBuilder(
    column: $table.medidoEm,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get pesoKg => $composableBuilder(
    column: $table.pesoKg,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get cinturaCm => $composableBuilder(
    column: $table.cinturaCm,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get sincronizado => $composableBuilder(
    column: $table.sincronizado,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PesosTableOrderingComposer extends Composer<_$BancoLocal, $PesosTable> {
  $$PesosTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get pacienteId => $composableBuilder(
    column: $table.pacienteId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get medidoEm => $composableBuilder(
    column: $table.medidoEm,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get pesoKg => $composableBuilder(
    column: $table.pesoKg,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get cinturaCm => $composableBuilder(
    column: $table.cinturaCm,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get sincronizado => $composableBuilder(
    column: $table.sincronizado,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PesosTableAnnotationComposer
    extends Composer<_$BancoLocal, $PesosTable> {
  $$PesosTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get pacienteId => $composableBuilder(
    column: $table.pacienteId,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get medidoEm =>
      $composableBuilder(column: $table.medidoEm, builder: (column) => column);

  GeneratedColumn<double> get pesoKg =>
      $composableBuilder(column: $table.pesoKg, builder: (column) => column);

  GeneratedColumn<double> get cinturaCm =>
      $composableBuilder(column: $table.cinturaCm, builder: (column) => column);

  GeneratedColumn<bool> get sincronizado => $composableBuilder(
    column: $table.sincronizado,
    builder: (column) => column,
  );
}

class $$PesosTableTableManager
    extends
        RootTableManager<
          _$BancoLocal,
          $PesosTable,
          Peso,
          $$PesosTableFilterComposer,
          $$PesosTableOrderingComposer,
          $$PesosTableAnnotationComposer,
          $$PesosTableCreateCompanionBuilder,
          $$PesosTableUpdateCompanionBuilder,
          (Peso, BaseReferences<_$BancoLocal, $PesosTable, Peso>),
          Peso,
          PrefetchHooks Function()
        > {
  $$PesosTableTableManager(_$BancoLocal db, $PesosTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PesosTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PesosTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PesosTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> pacienteId = const Value.absent(),
                Value<DateTime> medidoEm = const Value.absent(),
                Value<double> pesoKg = const Value.absent(),
                Value<double?> cinturaCm = const Value.absent(),
                Value<bool> sincronizado = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PesosCompanion(
                id: id,
                pacienteId: pacienteId,
                medidoEm: medidoEm,
                pesoKg: pesoKg,
                cinturaCm: cinturaCm,
                sincronizado: sincronizado,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String pacienteId,
                required DateTime medidoEm,
                required double pesoKg,
                Value<double?> cinturaCm = const Value.absent(),
                Value<bool> sincronizado = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PesosCompanion.insert(
                id: id,
                pacienteId: pacienteId,
                medidoEm: medidoEm,
                pesoKg: pesoKg,
                cinturaCm: cinturaCm,
                sincronizado: sincronizado,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PesosTable, Peso>(table),
                  BaseReferences<_$BancoLocal, $PesosTable, Peso>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PesosTableProcessedTableManager =
    ProcessedTableManager<
      _$BancoLocal,
      $PesosTable,
      Peso,
      $$PesosTableFilterComposer,
      $$PesosTableOrderingComposer,
      $$PesosTableAnnotationComposer,
      $$PesosTableCreateCompanionBuilder,
      $$PesosTableUpdateCompanionBuilder,
      (Peso, BaseReferences<_$BancoLocal, $PesosTable, Peso>),
      Peso,
      PrefetchHooks Function()
    >;
typedef $$AguaTableCreateCompanionBuilder = AguaCompanion Function({
  required String id,
  required String pacienteId,
  required DateTime registradoEm,
  required int ml,
  Value<bool> sincronizado,
  Value<int> rowid,
});
typedef $$AguaTableUpdateCompanionBuilder = AguaCompanion Function({
  Value<String> id,
  Value<String> pacienteId,
  Value<DateTime> registradoEm,
  Value<int> ml,
  Value<bool> sincronizado,
  Value<int> rowid,
});

class $$AguaTableFilterComposer extends Composer<_$BancoLocal, $AguaTable> {
  $$AguaTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get pacienteId => $composableBuilder(
    column: $table.pacienteId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get registradoEm => $composableBuilder(
    column: $table.registradoEm,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get ml => $composableBuilder(
    column: $table.ml,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get sincronizado => $composableBuilder(
    column: $table.sincronizado,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AguaTableOrderingComposer extends Composer<_$BancoLocal, $AguaTable> {
  $$AguaTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get pacienteId => $composableBuilder(
    column: $table.pacienteId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get registradoEm => $composableBuilder(
    column: $table.registradoEm,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get ml => $composableBuilder(
    column: $table.ml,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get sincronizado => $composableBuilder(
    column: $table.sincronizado,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AguaTableAnnotationComposer extends Composer<_$BancoLocal, $AguaTable> {
  $$AguaTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get pacienteId => $composableBuilder(
    column: $table.pacienteId,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get registradoEm => $composableBuilder(
    column: $table.registradoEm,
    builder: (column) => column,
  );

  GeneratedColumn<int> get ml =>
      $composableBuilder(column: $table.ml, builder: (column) => column);

  GeneratedColumn<bool> get sincronizado => $composableBuilder(
    column: $table.sincronizado,
    builder: (column) => column,
  );
}

class $$AguaTableTableManager
    extends
        RootTableManager<
          _$BancoLocal,
          $AguaTable,
          RegistroAgua,
          $$AguaTableFilterComposer,
          $$AguaTableOrderingComposer,
          $$AguaTableAnnotationComposer,
          $$AguaTableCreateCompanionBuilder,
          $$AguaTableUpdateCompanionBuilder,
          (
            RegistroAgua,
            BaseReferences<_$BancoLocal, $AguaTable, RegistroAgua>,
          ),
          RegistroAgua,
          PrefetchHooks Function()
        > {
  $$AguaTableTableManager(_$BancoLocal db, $AguaTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AguaTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AguaTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AguaTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> pacienteId = const Value.absent(),
                Value<DateTime> registradoEm = const Value.absent(),
                Value<int> ml = const Value.absent(),
                Value<bool> sincronizado = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AguaCompanion(
                id: id,
                pacienteId: pacienteId,
                registradoEm: registradoEm,
                ml: ml,
                sincronizado: sincronizado,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String pacienteId,
                required DateTime registradoEm,
                required int ml,
                Value<bool> sincronizado = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AguaCompanion.insert(
                id: id,
                pacienteId: pacienteId,
                registradoEm: registradoEm,
                ml: ml,
                sincronizado: sincronizado,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AguaTable, RegistroAgua>(table),
                  BaseReferences<_$BancoLocal, $AguaTable, RegistroAgua>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AguaTableProcessedTableManager =
    ProcessedTableManager<
      _$BancoLocal,
      $AguaTable,
      RegistroAgua,
      $$AguaTableFilterComposer,
      $$AguaTableOrderingComposer,
      $$AguaTableAnnotationComposer,
      $$AguaTableCreateCompanionBuilder,
      $$AguaTableUpdateCompanionBuilder,
      (RegistroAgua, BaseReferences<_$BancoLocal, $AguaTable, RegistroAgua>),
      RegistroAgua,
      PrefetchHooks Function()
    >;
typedef $$FilaTableCreateCompanionBuilder = FilaCompanion Function({
  Value<int> id,
  required String pacienteId,
  required String tabela,
  required String registroId,
  required String operacao,
  required DateTime criadoEm,
  Value<int> tentativas,
  Value<bool> novo,
});
typedef $$FilaTableUpdateCompanionBuilder = FilaCompanion Function({
  Value<int> id,
  Value<String> pacienteId,
  Value<String> tabela,
  Value<String> registroId,
  Value<String> operacao,
  Value<DateTime> criadoEm,
  Value<int> tentativas,
  Value<bool> novo,
});

class $$FilaTableFilterComposer extends Composer<_$BancoLocal, $FilaTable> {
  $$FilaTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get pacienteId => $composableBuilder(
    column: $table.pacienteId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tabela => $composableBuilder(
    column: $table.tabela,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get registroId => $composableBuilder(
    column: $table.registroId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get operacao => $composableBuilder(
    column: $table.operacao,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get criadoEm => $composableBuilder(
    column: $table.criadoEm,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get tentativas => $composableBuilder(
    column: $table.tentativas,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get novo => $composableBuilder(
    column: $table.novo,
    builder: (column) => ColumnFilters(column),
  );
}

class $$FilaTableOrderingComposer extends Composer<_$BancoLocal, $FilaTable> {
  $$FilaTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get pacienteId => $composableBuilder(
    column: $table.pacienteId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tabela => $composableBuilder(
    column: $table.tabela,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get registroId => $composableBuilder(
    column: $table.registroId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get operacao => $composableBuilder(
    column: $table.operacao,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get criadoEm => $composableBuilder(
    column: $table.criadoEm,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get tentativas => $composableBuilder(
    column: $table.tentativas,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get novo => $composableBuilder(
    column: $table.novo,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$FilaTableAnnotationComposer extends Composer<_$BancoLocal, $FilaTable> {
  $$FilaTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get pacienteId => $composableBuilder(
    column: $table.pacienteId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get tabela =>
      $composableBuilder(column: $table.tabela, builder: (column) => column);

  GeneratedColumn<String> get registroId => $composableBuilder(
    column: $table.registroId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get operacao =>
      $composableBuilder(column: $table.operacao, builder: (column) => column);

  GeneratedColumn<DateTime> get criadoEm =>
      $composableBuilder(column: $table.criadoEm, builder: (column) => column);

  GeneratedColumn<int> get tentativas => $composableBuilder(
    column: $table.tentativas,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get novo =>
      $composableBuilder(column: $table.novo, builder: (column) => column);
}

class $$FilaTableTableManager
    extends
        RootTableManager<
          _$BancoLocal,
          $FilaTable,
          ItemFila,
          $$FilaTableFilterComposer,
          $$FilaTableOrderingComposer,
          $$FilaTableAnnotationComposer,
          $$FilaTableCreateCompanionBuilder,
          $$FilaTableUpdateCompanionBuilder,
          (ItemFila, BaseReferences<_$BancoLocal, $FilaTable, ItemFila>),
          ItemFila,
          PrefetchHooks Function()
        > {
  $$FilaTableTableManager(_$BancoLocal db, $FilaTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FilaTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$FilaTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$FilaTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> pacienteId = const Value.absent(),
                Value<String> tabela = const Value.absent(),
                Value<String> registroId = const Value.absent(),
                Value<String> operacao = const Value.absent(),
                Value<DateTime> criadoEm = const Value.absent(),
                Value<int> tentativas = const Value.absent(),
                Value<bool> novo = const Value.absent(),
              }) => FilaCompanion(
                id: id,
                pacienteId: pacienteId,
                tabela: tabela,
                registroId: registroId,
                operacao: operacao,
                criadoEm: criadoEm,
                tentativas: tentativas,
                novo: novo,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String pacienteId,
                required String tabela,
                required String registroId,
                required String operacao,
                required DateTime criadoEm,
                Value<int> tentativas = const Value.absent(),
                Value<bool> novo = const Value.absent(),
              }) => FilaCompanion.insert(
                id: id,
                pacienteId: pacienteId,
                tabela: tabela,
                registroId: registroId,
                operacao: operacao,
                criadoEm: criadoEm,
                tentativas: tentativas,
                novo: novo,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$FilaTable, ItemFila>(table),
                  BaseReferences<_$BancoLocal, $FilaTable, ItemFila>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$FilaTableProcessedTableManager =
    ProcessedTableManager<
      _$BancoLocal,
      $FilaTable,
      ItemFila,
      $$FilaTableFilterComposer,
      $$FilaTableOrderingComposer,
      $$FilaTableAnnotationComposer,
      $$FilaTableCreateCompanionBuilder,
      $$FilaTableUpdateCompanionBuilder,
      (ItemFila, BaseReferences<_$BancoLocal, $FilaTable, ItemFila>),
      ItemFila,
      PrefetchHooks Function()
    >;
typedef $$FalhasSyncTableCreateCompanionBuilder = FalhasSyncCompanion Function({
  Value<int> id,
  required String tabela,
  required String registroId,
  required String operacao,
  required String erro,
  required DateTime falhouEm,
});
typedef $$FalhasSyncTableUpdateCompanionBuilder = FalhasSyncCompanion Function({
  Value<int> id,
  Value<String> tabela,
  Value<String> registroId,
  Value<String> operacao,
  Value<String> erro,
  Value<DateTime> falhouEm,
});

class $$FalhasSyncTableFilterComposer
    extends Composer<_$BancoLocal, $FalhasSyncTable> {
  $$FalhasSyncTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tabela => $composableBuilder(
    column: $table.tabela,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get registroId => $composableBuilder(
    column: $table.registroId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get operacao => $composableBuilder(
    column: $table.operacao,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get erro => $composableBuilder(
    column: $table.erro,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get falhouEm => $composableBuilder(
    column: $table.falhouEm,
    builder: (column) => ColumnFilters(column),
  );
}

class $$FalhasSyncTableOrderingComposer
    extends Composer<_$BancoLocal, $FalhasSyncTable> {
  $$FalhasSyncTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tabela => $composableBuilder(
    column: $table.tabela,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get registroId => $composableBuilder(
    column: $table.registroId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get operacao => $composableBuilder(
    column: $table.operacao,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get erro => $composableBuilder(
    column: $table.erro,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get falhouEm => $composableBuilder(
    column: $table.falhouEm,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$FalhasSyncTableAnnotationComposer
    extends Composer<_$BancoLocal, $FalhasSyncTable> {
  $$FalhasSyncTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get tabela =>
      $composableBuilder(column: $table.tabela, builder: (column) => column);

  GeneratedColumn<String> get registroId => $composableBuilder(
    column: $table.registroId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get operacao =>
      $composableBuilder(column: $table.operacao, builder: (column) => column);

  GeneratedColumn<String> get erro =>
      $composableBuilder(column: $table.erro, builder: (column) => column);

  GeneratedColumn<DateTime> get falhouEm =>
      $composableBuilder(column: $table.falhouEm, builder: (column) => column);
}

class $$FalhasSyncTableTableManager
    extends
        RootTableManager<
          _$BancoLocal,
          $FalhasSyncTable,
          FalhaSync,
          $$FalhasSyncTableFilterComposer,
          $$FalhasSyncTableOrderingComposer,
          $$FalhasSyncTableAnnotationComposer,
          $$FalhasSyncTableCreateCompanionBuilder,
          $$FalhasSyncTableUpdateCompanionBuilder,
          (
            FalhaSync,
            BaseReferences<_$BancoLocal, $FalhasSyncTable, FalhaSync>,
          ),
          FalhaSync,
          PrefetchHooks Function()
        > {
  $$FalhasSyncTableTableManager(_$BancoLocal db, $FalhasSyncTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FalhasSyncTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$FalhasSyncTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$FalhasSyncTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> tabela = const Value.absent(),
                Value<String> registroId = const Value.absent(),
                Value<String> operacao = const Value.absent(),
                Value<String> erro = const Value.absent(),
                Value<DateTime> falhouEm = const Value.absent(),
              }) => FalhasSyncCompanion(
                id: id,
                tabela: tabela,
                registroId: registroId,
                operacao: operacao,
                erro: erro,
                falhouEm: falhouEm,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String tabela,
                required String registroId,
                required String operacao,
                required String erro,
                required DateTime falhouEm,
              }) => FalhasSyncCompanion.insert(
                id: id,
                tabela: tabela,
                registroId: registroId,
                operacao: operacao,
                erro: erro,
                falhouEm: falhouEm,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$FalhasSyncTable, FalhaSync>(table),
                  BaseReferences<_$BancoLocal, $FalhasSyncTable, FalhaSync>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$FalhasSyncTableProcessedTableManager =
    ProcessedTableManager<
      _$BancoLocal,
      $FalhasSyncTable,
      FalhaSync,
      $$FalhasSyncTableFilterComposer,
      $$FalhasSyncTableOrderingComposer,
      $$FalhasSyncTableAnnotationComposer,
      $$FalhasSyncTableCreateCompanionBuilder,
      $$FalhasSyncTableUpdateCompanionBuilder,
      (FalhaSync, BaseReferences<_$BancoLocal, $FalhasSyncTable, FalhaSync>),
      FalhaSync,
      PrefetchHooks Function()
    >;
typedef $$CacheTableCreateCompanionBuilder = CacheCompanion Function({
  required String chave,
  required String json,
  required DateTime atualizadoEm,
  Value<int> rowid,
});
typedef $$CacheTableUpdateCompanionBuilder = CacheCompanion Function({
  Value<String> chave,
  Value<String> json,
  Value<DateTime> atualizadoEm,
  Value<int> rowid,
});

class $$CacheTableFilterComposer extends Composer<_$BancoLocal, $CacheTable> {
  $$CacheTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get chave => $composableBuilder(
    column: $table.chave,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get json => $composableBuilder(
    column: $table.json,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get atualizadoEm => $composableBuilder(
    column: $table.atualizadoEm,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CacheTableOrderingComposer extends Composer<_$BancoLocal, $CacheTable> {
  $$CacheTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get chave => $composableBuilder(
    column: $table.chave,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get json => $composableBuilder(
    column: $table.json,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get atualizadoEm => $composableBuilder(
    column: $table.atualizadoEm,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CacheTableAnnotationComposer
    extends Composer<_$BancoLocal, $CacheTable> {
  $$CacheTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get chave =>
      $composableBuilder(column: $table.chave, builder: (column) => column);

  GeneratedColumn<String> get json =>
      $composableBuilder(column: $table.json, builder: (column) => column);

  GeneratedColumn<DateTime> get atualizadoEm => $composableBuilder(
    column: $table.atualizadoEm,
    builder: (column) => column,
  );
}

class $$CacheTableTableManager
    extends
        RootTableManager<
          _$BancoLocal,
          $CacheTable,
          ItemCache,
          $$CacheTableFilterComposer,
          $$CacheTableOrderingComposer,
          $$CacheTableAnnotationComposer,
          $$CacheTableCreateCompanionBuilder,
          $$CacheTableUpdateCompanionBuilder,
          (ItemCache, BaseReferences<_$BancoLocal, $CacheTable, ItemCache>),
          ItemCache,
          PrefetchHooks Function()
        > {
  $$CacheTableTableManager(_$BancoLocal db, $CacheTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CacheTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CacheTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CacheTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> chave = const Value.absent(),
                Value<String> json = const Value.absent(),
                Value<DateTime> atualizadoEm = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CacheCompanion(
                chave: chave,
                json: json,
                atualizadoEm: atualizadoEm,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String chave,
                required String json,
                required DateTime atualizadoEm,
                Value<int> rowid = const Value.absent(),
              }) => CacheCompanion.insert(
                chave: chave,
                json: json,
                atualizadoEm: atualizadoEm,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CacheTable, ItemCache>(table),
                  BaseReferences<_$BancoLocal, $CacheTable, ItemCache>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CacheTableProcessedTableManager =
    ProcessedTableManager<
      _$BancoLocal,
      $CacheTable,
      ItemCache,
      $$CacheTableFilterComposer,
      $$CacheTableOrderingComposer,
      $$CacheTableAnnotationComposer,
      $$CacheTableCreateCompanionBuilder,
      $$CacheTableUpdateCompanionBuilder,
      (ItemCache, BaseReferences<_$BancoLocal, $CacheTable, ItemCache>),
      ItemCache,
      PrefetchHooks Function()
    >;

class $BancoLocalManager {
  final _$BancoLocal _db;
  $BancoLocalManager(this._db);
  $$AplicacoesTableTableManager get aplicacoes =>
      $$AplicacoesTableTableManager(_db, _db.aplicacoes);
  $$SintomasTableTableManager get sintomas =>
      $$SintomasTableTableManager(_db, _db.sintomas);
  $$PesosTableTableManager get pesos =>
      $$PesosTableTableManager(_db, _db.pesos);
  $$AguaTableTableManager get agua => $$AguaTableTableManager(_db, _db.agua);
  $$FilaTableTableManager get fila => $$FilaTableTableManager(_db, _db.fila);
  $$FalhasSyncTableTableManager get falhasSync =>
      $$FalhasSyncTableTableManager(_db, _db.falhasSync);
  $$CacheTableTableManager get cache =>
      $$CacheTableTableManager(_db, _db.cache);
}
