import 'package:caneta_plus/dados/local/banco.dart';
import 'package:caneta_plus/dominio/modelos.dart';
import 'package:drift/drift.dart';

/// Data local como o servidor guarda (`AAAA-MM-DD`).
String dataServidor(DateTime d) => _data(d);

/// Instante como o servidor guarda (UTC ISO-8601).
String instanteServidor(DateTime d) => _instante(d);

String _data(DateTime d) {
  final l = d.toLocal();
  return '${l.year.toString().padLeft(4, '0')}-'
      '${l.month.toString().padLeft(2, '0')}-'
      '${l.day.toString().padLeft(2, '0')}';
}

String _instante(DateTime d) => d.toUtc().toIso8601String();

/// Linha local -> JSON do servidor: snake_case, enum do banco, datas
/// `YYYY-MM-DD`, instantes UTC ISO-8601 e `paciente_id` com o dono guardado
/// na própria linha.
Map<String, dynamic> paraJson(Object linha) {
  switch (linha) {
    case Map<String, dynamic> registroRotina:
      return registroRotina;
    case Aplicacao a:
      return {
        'id': a.id,
        'paciente_id': BancoLocal.donoDe(linha),
        'aplicada_em': _instante(a.aplicadaEm),
        'dose_texto': a.doseTexto,
        'local': a.local.valorBanco,
      };
    case Sintoma s:
      return {
        'id': s.id,
        'paciente_id': BancoLocal.donoDe(linha),
        'dia': _data(s.dia),
        'nausea': s.nausea,
        'vomito': s.vomito,
        'intestino_preso': s.intestinoPreso,
        'azia': s.azia,
        'cansaco': s.cansaco,
        'tontura': s.tontura,
        'falta_apetite': s.faltaApetite,
        'diarreia': s.diarreia,
        'alarmes': s.alarmes,
        'nota': s.nota,
      };
    case Peso p:
      return {
        'id': p.id,
        'paciente_id': BancoLocal.donoDe(linha),
        'medido_em': _data(p.medidoEm),
        'peso_kg': p.pesoKg,
        'cintura_cm': p.cinturaCm,
      };
    case RegistroAgua g:
      return {
        'id': g.id,
        'paciente_id': BancoLocal.donoDe(linha),
        'registrado_em': _instante(g.registradoEm),
        'ml': g.ml,
      };
  }
  throw ArgumentError('Linha desconhecida: ${linha.runtimeType}');
}

/// Sintomas e pesos são um por paciente e dia no servidor (o mais novo
/// vale); os demais, pelo id.
String onConflictDe(String tabela) => switch (tabela) {
  NomeTabela.sintomas => 'paciente_id,dia',
  NomeTabela.pesos => 'paciente_id,medido_em',
  NomeTabela.refeicoes => 'paciente_id,dia,momento',
  NomeTabela.treinos => 'paciente_id,dia',
  _ => 'id',
};

// ---- Servidor -> linha local (histórico baixado) ----

/// "AAAA-MM-DD" do servidor para a meia-noite local.
DateTime _dataLocal(Object? v) {
  final d = DateTime.parse('$v'.substring(0, 10));
  return DateTime(d.year, d.month, d.day);
}

DateTime _instanteUtc(Object? v) => DateTime.parse('$v').toUtc();

double _real(Object? v) => v is num ? v.toDouble() : double.parse('$v');

double? _realOuNulo(Object? v) => v == null ? null : _real(v);

int? _inteiroOuNulo(Object? v) => v == null ? null : (v as num).toInt();

AplicacoesCompanion aplicacaoDoServidor(
  Map<String, dynamic> j,
  String paciente,
) => AplicacoesCompanion.insert(
  id: j['id'] as String,
  pacienteId: paciente,
  aplicadaEm: _instanteUtc(j['aplicada_em']),
  doseTexto: j['dose_texto'] as String,
  local: LocalAplicacao.values.firstWhere((l) => l.valorBanco == j['local']),
);

PesosCompanion pesoDoServidor(Map<String, dynamic> j, String paciente) =>
    PesosCompanion.insert(
      id: j['id'] as String,
      pacienteId: paciente,
      medidoEm: _dataLocal(j['medido_em']),
      pesoKg: _real(j['peso_kg']),
      cinturaCm: Value(_realOuNulo(j['cintura_cm'])),
    );

AguaCompanion aguaDoServidor(Map<String, dynamic> j, String paciente) =>
    AguaCompanion.insert(
      id: j['id'] as String,
      pacienteId: paciente,
      registradoEm: _instanteUtc(j['registrado_em']),
      ml: (j['ml'] as num).toInt(),
    );

SintomasCompanion sintomaDoServidor(Map<String, dynamic> j, String paciente) =>
    SintomasCompanion.insert(
      id: j['id'] as String,
      pacienteId: paciente,
      dia: _dataLocal(j['dia']),
      nausea: Value(_inteiroOuNulo(j['nausea'])),
      vomito: Value(_inteiroOuNulo(j['vomito'])),
      intestinoPreso: Value(_inteiroOuNulo(j['intestino_preso'])),
      azia: Value(_inteiroOuNulo(j['azia'])),
      cansaco: Value(_inteiroOuNulo(j['cansaco'])),
      tontura: Value(_inteiroOuNulo(j['tontura'])),
      faltaApetite: Value(_inteiroOuNulo(j['falta_apetite'])),
      diarreia: Value(_inteiroOuNulo(j['diarreia'])),
      alarmes: Value([for (final a in (j['alarmes'] as List?) ?? []) '$a']),
      nota: Value(j['nota'] as String?),
    );
