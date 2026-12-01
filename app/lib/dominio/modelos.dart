enum Frequencia { semanal, diaria }

enum LocalAplicacao {
  abdomeEsq('abdome_esq', 'Abdome esq.', 'Abdome esquerdo'),
  abdomeDir('abdome_dir', 'Abdome dir.', 'Abdome direito'),
  coxaEsq('coxa_esq', 'Coxa esq.', 'Coxa esquerda'),
  coxaDir('coxa_dir', 'Coxa dir.', 'Coxa direita'),
  bracoEsq('braco_esq', 'Braço esq.', 'Braço esquerdo'),
  bracoDir('braco_dir', 'Braço dir.', 'Braço direito');

  const LocalAplicacao(this.valorBanco, this.rotulo, this.nomeCompleto);

  final String valorBanco;

  /// Rótulo curto (grade do rodízio).
  final String rotulo;

  /// Nome por extenso (histórico, leitor de tela).
  final String nomeCompleto;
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
