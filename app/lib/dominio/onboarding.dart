import 'package:caneta_plus/dominio/datas.dart';
import 'package:caneta_plus/dominio/modelos.dart';

/// Respostas do onboarding, validadas aqui (Dart puro). Os valores dos enums
/// são os do banco (`valorBanco`).

enum Sexo {
  feminino('feminino', 'Feminino'),
  masculino('masculino', 'Masculino'),
  outro('outro', 'Outro');

  const Sexo(this.valorBanco, this.rotulo);
  final String valorBanco;
  final String rotulo;
}

enum PadraoAlimentar {
  onivoro('onivoro', 'Onívoro'),
  vegetariano('vegetariano', 'Vegetariano'),
  vegano('vegano', 'Vegano'),
  pescetariano('pescetariano', 'Pescetariano');

  const PadraoAlimentar(this.valorBanco, this.rotulo);
  final String valorBanco;
  final String rotulo;
}

enum Orcamento {
  economico('economico', 'Econômico'),
  livre('livre', 'Livre');

  const Orcamento(this.valorBanco, this.rotulo);
  final String valorBanco;
  final String rotulo;
}

enum LocalTreino {
  casaSemEquipamento('casa_sem_equipamento', 'Casa, sem equipamento'),
  casaComEquipamento('casa_com_equipamento', 'Casa, com elástico ou halteres'),
  academia('academia', 'Academia');

  const LocalTreino(this.valorBanco, this.rotulo);
  final String valorBanco;
  final String rotulo;
}

enum NivelTreino {
  iniciante('iniciante', 'Iniciante'),
  intermediario('intermediario', 'Intermediário'),
  sessentaMais('60_mais', '60+');

  const NivelTreino(this.valorBanco, this.rotulo);
  final String valorBanco;
  final String rotulo;
}

/// Restrições fixas; alergias entram como `alergia:<texto>`.
const restricoesFixas = {
  'sem_lactose': 'Sem lactose',
  'sem_gluten': 'Sem glúten',
};
const prefixoAlergia = 'alergia:';

const limitacoesTreino = {
  'joelho': 'Joelho',
  'lombar': 'Lombar',
  'ombro': 'Ombro',
};

const medicamentos = ['Semaglutida', 'Tirzepatida', 'Liraglutida', 'Outro'];

/// Nomes dos dias, 0 = domingo … 6 = sábado (como no banco).
const diasDaSemana = [
  'Domingo',
  'Segunda-feira',
  'Terça-feira',
  'Quarta-feira',
  'Quinta-feira',
  'Sexta-feira',
  'Sábado',
];

T? _enumPorValor<T extends Enum>(
  List<T> valores,
  Object? v,
  String Function(T) f,
) {
  for (final e in valores) {
    if (f(e) == v) return e;
  }
  return null;
}

// ---- Conversões de texto digitado ----

/// "72,5" ou "72.5" → 72.5; vazio ou inválido → null.
double? lerNumero(String texto) {
  final t = texto.trim().replaceAll(',', '.');
  if (t.isEmpty) return null;
  return double.tryParse(t);
}

/// "DD/MM/AAAA" → data; inválida → null.
DateTime? lerData(String texto) {
  final m = RegExp(r'^(\d{1,2})/(\d{1,2})/(\d{4})$').firstMatch(texto.trim());
  if (m == null) return null;
  final d = int.parse(m[1]!), mes = int.parse(m[2]!), a = int.parse(m[3]!);
  final data = DateTime(a, mes, d);
  if (data.year != a || data.month != mes || data.day != d) return null;
  return data;
}

String escreverData(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

/// "HH:MM" → horário; inválido → null.
TimeOfDayLocal? lerHorario(String texto) {
  final m = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch(texto.trim());
  if (m == null) return null;
  final h = int.parse(m[1]!), min = int.parse(m[2]!);
  if (h > 23 || min > 59) return null;
  return TimeOfDayLocal(h, min);
}

String escreverHorario(TimeOfDayLocal h) =>
    '${h.hora.toString().padLeft(2, '0')}:${h.minuto.toString().padLeft(2, '0')}';

String _dataIso(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

DateTime? _dataDeIso(Object? v) => v is String ? DateTime.tryParse(v) : null;

// ---- Mensagens ----

abstract final class MsgOnboarding {
  static const escolha = 'Escolha uma opção.';
  static const data = 'Informe a data no formato DD/MM/AAAA.';
  static const menorDeIdade = 'O Caneta+ é para maiores de 18 anos.';
  static const altura = 'Informe a altura em cm, entre 100 e 250.';
  static const peso = 'Informe o peso em kg, entre 30 e 400.';
  static const cintura = 'Informe a cintura em cm, entre 40 e 250.';
  static const nomeMedicamento = 'Informe o nome do medicamento.';
  static const dose = 'Copie a dose da sua receita.';
  static const dia = 'Escolha o dia da aplicação.';
  static const horario = 'Informe o horário no formato HH:MM.';
  static const dataFutura = 'A data não pode ser no futuro.';
}

String? validarAltura(double? v) =>
    v == null || v < 100 || v > 250 ? MsgOnboarding.altura : null;

String? validarPeso(double? v) =>
    v == null || v < 30 || v > 400 ? MsgOnboarding.peso : null;

String? validarCintura(double? v) =>
    v == null || v < 40 || v > 250 ? MsgOnboarding.cintura : null;

/// Data de nascimento: formato, não futura e 18+ (mesma regra do banco).
String? validarNascimento(DateTime? d, DateTime hoje) {
  if (d == null) return MsgOnboarding.data;
  if (d.isAfter(soData(hoje))) return MsgOnboarding.dataFutura;
  return eMaiorDeIdade(d, hoje) ? null : MsgOnboarding.menorDeIdade;
}

String? validarInicio(DateTime? d, DateTime hoje) {
  if (d == null) return MsgOnboarding.data;
  return d.isAfter(soData(hoje)) ? MsgOnboarding.dataFutura : null;
}

/// Idade completa em anos em [hoje].
int idade(DateTime nascimento, DateTime hoje) {
  var anos = hoje.year - nascimento.year;
  if (hoje.month < nascimento.month ||
      (hoje.month == nascimento.month && hoje.day < nascimento.day)) {
    anos--;
  }
  return anos;
}

// ---- Respostas por passo ----

class DadosBasicos {
  const DadosBasicos({
    required this.sexo,
    required this.nascimento,
    required this.alturaCm,
    required this.pesoAtualKg,
    this.pesoPartidaKg,
    this.cinturaCm,
  });

  final Sexo sexo;
  final DateTime nascimento;
  final double alturaCm;
  final double pesoAtualKg;
  final double? pesoPartidaKg;
  final double? cinturaCm;

  Map<String, Object?> toJson() => {
    'sexo': sexo.valorBanco,
    'nascimento': _dataIso(nascimento),
    'altura_cm': alturaCm,
    'peso_atual_kg': pesoAtualKg,
    'peso_partida_kg': pesoPartidaKg,
    'cintura_cm': cinturaCm,
  };

  static DadosBasicos? fromJson(Object? j) {
    if (j is! Map) return null;
    final sexo = _enumPorValor(Sexo.values, j['sexo'], (e) => e.valorBanco);
    final nasc = _dataDeIso(j['nascimento']);
    final altura = (j['altura_cm'] as num?)?.toDouble();
    final peso = (j['peso_atual_kg'] as num?)?.toDouble();
    if (sexo == null || nasc == null || altura == null || peso == null) {
      return null;
    }
    return DadosBasicos(
      sexo: sexo,
      nascimento: nasc,
      alturaCm: altura,
      pesoAtualKg: peso,
      pesoPartidaKg: (j['peso_partida_kg'] as num?)?.toDouble(),
      cinturaCm: (j['cintura_cm'] as num?)?.toDouble(),
    );
  }

  /// Linha de `pacientes`.
  Map<String, Object?> linhaPaciente(String pacienteId) => {
    'id': pacienteId,
    'data_nascimento': _dataIso(nascimento),
    'sexo': sexo.valorBanco,
    'altura_cm': alturaCm,
    'peso_inicial_kg': pesoPartidaKg,
    'cintura_cm': cinturaCm,
  };
}

class DadosTratamento {
  const DadosTratamento({
    required this.medicamento,
    required this.doseTexto,
    required this.frequencia,
    this.diaSemana,
    required this.horario,
    required this.inicio,
  });

  /// Nome escolhido nos chips ou digitado em "Outro".
  final String medicamento;

  /// Texto copiado da receita, como digitado (sem conversão nem cálculo).
  final String doseTexto;
  final Frequencia frequencia;
  final int? diaSemana;
  final TimeOfDayLocal horario;
  final DateTime inicio;

  Map<String, Object?> toJson() => {
    'medicamento': medicamento,
    'dose_texto': doseTexto,
    'frequencia': frequencia.name,
    'dia_semana': diaSemana,
    'horario': escreverHorario(horario),
    'inicio': _dataIso(inicio),
  };

  static DadosTratamento? fromJson(Object? j) {
    if (j is! Map) return null;
    final freq = _enumPorValor(
      Frequencia.values,
      j['frequencia'],
      (e) => e.name,
    );
    final horario = lerHorario('${j['horario']}');
    final inicio = _dataDeIso(j['inicio']);
    final med = j['medicamento'], dose = j['dose_texto'];
    if (freq == null || horario == null || inicio == null) return null;
    if (med is! String || dose is! String) return null;
    return DadosTratamento(
      medicamento: med,
      doseTexto: dose,
      frequencia: freq,
      diaSemana: j['dia_semana'] as int?,
      horario: horario,
      inicio: inicio,
    );
  }

  /// Linha de `tratamentos` (ativo = sem `encerrado_em`).
  Map<String, Object?> linhaTratamento(String id, String pacienteId) => {
    'id': id,
    'paciente_id': pacienteId,
    'medicamento': medicamento,
    'dose_texto': doseTexto,
    'frequencia': frequencia.name,
    'dia_semana': frequencia == Frequencia.semanal ? diaSemana : null,
    'horario': '${escreverHorario(horario)}:00',
    'inicio': _dataIso(inicio),
    'encerrado_em': null,
  };
}

class PreferenciasAlimentacao {
  const PreferenciasAlimentacao({
    required this.padrao,
    required this.restricoes,
    required this.orcamento,
    required this.refeicoesPorDia,
  });

  final PadraoAlimentar padrao;
  final List<String> restricoes;
  final Orcamento orcamento;
  final int refeicoesPorDia;

  Map<String, Object?> toJson() => {
    'padrao_alimentar': padrao.valorBanco,
    'restricoes': restricoes,
    'orcamento': orcamento.valorBanco,
    'refeicoes_por_dia': refeicoesPorDia,
  };

  static PreferenciasAlimentacao? fromJson(Object? j) {
    if (j is! Map) return null;
    final p = _enumPorValor(
      PadraoAlimentar.values,
      j['padrao_alimentar'],
      (e) => e.valorBanco,
    );
    final o = _enumPorValor(
      Orcamento.values,
      j['orcamento'],
      (e) => e.valorBanco,
    );
    final r = j['refeicoes_por_dia'];
    if (p == null || o == null || r is! int) return null;
    return PreferenciasAlimentacao(
      padrao: p,
      restricoes: [...(j['restricoes'] as List? ?? const []).cast<String>()],
      orcamento: o,
      refeicoesPorDia: r,
    );
  }
}

class PreferenciasTreino {
  const PreferenciasTreino({
    required this.local,
    required this.nivel,
    required this.diasPorSemana,
    required this.duracaoMin,
    required this.limitacoes,
  });

  final LocalTreino local;
  final NivelTreino nivel;
  final int diasPorSemana;
  final int duracaoMin;
  final List<String> limitacoes;

  Map<String, Object?> toJson() => {
    'local_treino': local.valorBanco,
    'nivel_treino': nivel.valorBanco,
    'dias_treino': diasPorSemana,
    'duracao_treino': duracaoMin,
    'limitacoes': limitacoes,
  };

  static PreferenciasTreino? fromJson(Object? j) {
    if (j is! Map) return null;
    final l = _enumPorValor(
      LocalTreino.values,
      j['local_treino'],
      (e) => e.valorBanco,
    );
    final n = _enumPorValor(
      NivelTreino.values,
      j['nivel_treino'],
      (e) => e.valorBanco,
    );
    final d = j['dias_treino'], m = j['duracao_treino'];
    if (l == null || n == null || d is! int || m is! int) return null;
    return PreferenciasTreino(
      local: l,
      nivel: n,
      diasPorSemana: d,
      duracaoMin: m,
      limitacoes: [...(j['limitacoes'] as List? ?? const []).cast<String>()],
    );
  }
}

/// Linha de `preferencias` (alimentação + treino; todas as colunas são
/// obrigatórias, por isso só vai ao servidor no passo do treino).
Map<String, Object?> linhaPreferencias(
  String pacienteId,
  PreferenciasAlimentacao a,
  PreferenciasTreino t,
) => {'paciente_id': pacienteId, ...a.toJson(), ...t.toJson()};
