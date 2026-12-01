enum Frequencia { semanal, diaria }

enum LocalAplicacao {
  abdomeEsq('abdome_esq', 'Abdome esq.'),
  abdomeDir('abdome_dir', 'Abdome dir.'),
  coxaEsq('coxa_esq', 'Coxa esq.'),
  coxaDir('coxa_dir', 'Coxa dir.'),
  bracoEsq('braco_esq', 'Braço esq.'),
  bracoDir('braco_dir', 'Braço dir.');

  const LocalAplicacao(this.valorBanco, this.rotulo);

  final String valorBanco;
  final String rotulo;
}

class TimeOfDayLocal {
  const TimeOfDayLocal(this.hora, this.minuto);

  final int hora;
  final int minuto;

  @override
  bool operator ==(Object other) =>
      other is TimeOfDayLocal && other.hora == hora && other.minuto == minuto;

  @override
  int get hashCode => Object.hash(hora, minuto);
}

class Tratamento {
  const Tratamento({
    required this.medicamento,
    required this.doseTexto,
    required this.frequencia,
    this.diaSemana,
    required this.horario,
    required this.inicio,
  });

  final String medicamento;

  /// Texto copiado da receita; o app nunca calcula dose.
  final String doseTexto;
  final Frequencia frequencia;

  /// 0 = domingo … 6 = sábado, como no banco. Obrigatório se semanal.
  final int? diaSemana;
  final TimeOfDayLocal horario;
  final DateTime inicio;
}
