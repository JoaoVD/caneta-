enum TipoLembreteHabito { agua, refeicoes }

const maxHorariosPorHabito = 6;

class HorariosLembrete {
  factory HorariosLembrete({
    required bool ativo,
    required Iterable<int> minutos,
  }) {
    final validos = minutos.where((m) => m >= 0 && m < 24 * 60).toSet().toList()
      ..sort();
    final horarios = List<int>.unmodifiable(validos.take(maxHorariosPorHabito));
    return HorariosLembrete._(ativo && horarios.isNotEmpty, horarios);
  }

  const HorariosLembrete._(this.ativo, this.minutos);

  factory HorariosLembrete.deJson(Object? json, HorariosLembrete padrao) {
    if (json is! Map || json['minutos'] is! List) return padrao;
    return HorariosLembrete(
      ativo: json['ativo'] == true,
      minutos: (json['minutos'] as List).whereType<int>(),
    );
  }

  final bool ativo;

  /// Minutos desde a meia-noite no fuso local, em ordem e sem duplicatas.
  final List<int> minutos;

  HorariosLembrete com({bool? ativo, Iterable<int>? minutos}) =>
      HorariosLembrete(
        ativo: ativo ?? this.ativo,
        minutos: minutos ?? this.minutos,
      );

  Map<String, Object> paraJson() => {'ativo': ativo, 'minutos': minutos};
}

class PreferenciasLembretesHabitos {
  const PreferenciasLembretesHabitos({
    this.agua = aguaPadrao,
    this.refeicoes = refeicoesPadrao,
  });

  factory PreferenciasLembretesHabitos.deJson(Object? json) {
    if (json is! Map) return const PreferenciasLembretesHabitos();
    return PreferenciasLembretesHabitos(
      agua: HorariosLembrete.deJson(json['agua'], aguaPadrao),
      refeicoes: HorariosLembrete.deJson(json['refeicoes'], refeicoesPadrao),
    );
  }

  static const aguaPadrao = HorariosLembrete._(false, [540, 720, 900, 1080]);
  static const refeicoesPadrao = HorariosLembrete._(false, [450, 720, 1140]);

  final HorariosLembrete agua;
  final HorariosLembrete refeicoes;

  PreferenciasLembretesHabitos alterar(
    TipoLembreteHabito tipo,
    HorariosLembrete horarios,
  ) => switch (tipo) {
    TipoLembreteHabito.agua => PreferenciasLembretesHabitos(
      agua: horarios,
      refeicoes: refeicoes,
    ),
    TipoLembreteHabito.refeicoes => PreferenciasLembretesHabitos(
      agua: agua,
      refeicoes: horarios,
    ),
  };

  Map<String, Object> paraJson() => {
    'agua': agua.paraJson(),
    'refeicoes': refeicoes.paraJson(),
  };
}
