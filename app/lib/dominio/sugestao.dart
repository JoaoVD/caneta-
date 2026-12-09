import 'rotina.dart';

/// Como a pessoa está agora, para escolher a sugestão de refeição.
/// Os porquês são conforto e hábito, nunca conduta clínica (texto em
/// revisão por nutricionista).
enum EstadoAgora {
  bem('bem', 'Bem', 'Boa fonte de proteína para este momento.'),
  enjoo(
    'enjoo',
    'Com enjoo',
    'Leve e em porção pequena. Coma devagar e beba água aos poucos.',
  ),
  semFome(
    'sem_fome',
    'Sem fome',
    'Pouco volume e bastante proteína. Pode comer aos poucos.',
  ),
  comFome(
    'com_fome',
    'Com fome',
    'Comece pela proteína do prato e pare quando sentir saciedade.',
  );

  const EstadoAgora(this.codigo, this.rotulo, this.porque);

  final String codigo;
  final String rotulo;
  final String porque;

  static EstadoAgora doCodigo(String codigo) =>
      values.firstWhere((e) => e.codigo == codigo);
}

/// Resposta de `sugestao_do_momento`: as ideias de refeição para agora e o
/// que já foi comido hoje.
class SugestaoDoMomento {
  SugestaoDoMomento(this.dados);

  final JsonRotina dados;

  EstadoAgora get estado => EstadoAgora.doCodigo(dados['estado'] as String);
  String get dia => dados['dia'] as String;
  MomentoRefeicao get momento =>
      MomentoRefeicao.doCodigo(dados['momento'] as String);
  bool get premium => dados['premium'] == true;
  bool get temPreferencias => dados['preferencias'] == true;
  bool get restricaoDesconhecida => dados['restricao_desconhecida'] == true;
  int? get meta => dados['meta_proteina'] as int?;
  List<Receita> get sugestoes =>
      linhasRotina(dados['sugestoes']).map(Receita.new).toList();

  /// A [vez]-ésima ideia ("Outra ideia" soma 1), voltando ao começo.
  Receita? ideia(int vez) {
    final lista = sugestoes;
    return lista.isEmpty ? null : lista[vez % lista.length];
  }

  /// Registros de hoje por momento: os do servidor, com os do aparelho
  /// ([locais], cache `rotina:<paciente>:<semana>:local`) por cima quando
  /// mais novos.
  Map<String, JsonRotina> _registros(JsonRotina locais) {
    final porMomento = <String, JsonRotina>{
      for (final r in linhasRotina(dados['registros_hoje']))
        r['momento'] as String: r,
    };
    final prefixo = 'refeicao:$dia:';
    for (final MapEntry(:key, :value) in locais.entries) {
      if (!key.startsWith(prefixo) || value is! Map) continue;
      final local = Map<String, dynamic>.from(value);
      final momento = key.substring(prefixo.length);
      final remoto = porMomento[momento];
      if (remoto == null || _maisNovo(local, remoto)) {
        porMomento[momento] = local;
      }
    }
    return porMomento;
  }

  static bool _maisNovo(JsonRotina a, JsonRotina b) {
    final da = DateTime.tryParse('${a['atualizado_em']}');
    final db = DateTime.tryParse('${b['atualizado_em']}');
    if (da == null || db == null) return da != null;
    return da.isAfter(db);
  }

  int proteinaHoje(JsonRotina locais) =>
      _registros(locais).values
          .fold(0, (soma, r) => soma + (r['proteina_g'] as int? ?? 0));

  /// Registro da refeição deste momento, se já houver.
  JsonRotina? registroDoMomento(JsonRotina locais) =>
      _registros(locais)[momento.codigo];
}
