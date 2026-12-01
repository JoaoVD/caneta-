class SinalAlarme {
  const SinalAlarme({
    required this.codigo,
    required this.texto,
    required this.ordem,
  });

  final String codigo;
  final String texto;
  final int ordem;
}

const textoAlarme =
    'Procure atendimento médico agora. Seu médico vinculado também será avisado.';

bool exigeAtendimento(List<String> alarmesMarcados) =>
    alarmesMarcados.isNotEmpty;

bool sugerirModoNausea(int? intensidadeNausea) => (intensidadeNausea ?? 0) >= 2;
