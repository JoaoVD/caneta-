import 'package:caneta_plus/dados/local/banco.dart';

/// Próxima consulta guardada no aparelho (`Cache`, chave
/// `proximo_retorno:<pacienteId>`, texto "AAAA-MM-DD"), informada pela própria
/// pessoa como lembrete pessoal. Todo reagendamento dos lembretes lê daqui,
/// para os lembretes de consulta nunca se perderem.
class RetornoLocal {
  RetornoLocal(this._banco);

  final BancoLocal _banco;

  static String chave(String pacienteId) => 'proximo_retorno:$pacienteId';

  static String paraTexto(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  /// "AAAA-MM-DD" (ou o início de um timestamp) para a data local; null se
  /// não for uma data.
  static DateTime? deTexto(String? texto) {
    if (texto == null || texto.length < 10) return null;
    final d = DateTime.tryParse(texto.substring(0, 10));
    return d == null ? null : DateTime(d.year, d.month, d.day);
  }

  Future<DateTime?> ler(String pacienteId) async =>
      deTexto(await _banco.lerCache(chave(pacienteId)));

  /// Guarda [data] (só o dia); null apaga.
  Future<void> gravar(String pacienteId, DateTime? data) => data == null
      ? _banco.apagarCache(chave(pacienteId))
      : _banco.gravarCache(chave(pacienteId), paraTexto(data));
}
