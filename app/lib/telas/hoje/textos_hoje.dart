import 'package:caneta_plus/dominio/formatos.dart';
import 'package:caneta_plus/dominio/modelos.dart';

/// Textos da tela aprovada "Main" (`design/telas/Main.dc.html`) e os novos
/// (em revisão, ver notas de textos).
abstract final class TextosHoje {
  static const proxima = 'PRÓXIMA APLICAÇÃO';
  static const agua = 'ÁGUA';
  static const maisAgua = '+ 250 ml';
  static const comoEsta = 'Como você está hoje?';
  static const registreSintomas = 'Registre sintomas em 10 segundos';
  static const registrarSintomas = 'Registrar sintomas';

  // Fora da tela aprovada.
  static const semNome = 'Oi!';
  static const atrasada = 'Aplicação atrasada';
  static const registrarAgora = 'Registrar agora';
  static const pesoTitulo = 'Peso da semana';
  static const pesoTexto = 'Registre seu peso. Uma vez por semana basta.';
  static const semConexao =
      'Sem conexão — seus registros serão enviados depois';

  static String ola(String? nome) => nome == null ? semNome : 'Oi, $nome';

  /// "terça, 1 de dezembro · semana 6" (sem semana antes do início).
  static String data(DateTime hoje, int? semana) => [
    formatarDataPorExtenso(hoje),
    if (semana != null) 'semana $semana',
  ].join(' · ');

  static String sugestao(LocalAplicacao l) =>
      'Sugestão de local: ${l.nomeCompleto.toLowerCase()}';

  /// "Prevista para quinta, 20h".
  static String prevista(DateTime d) {
    final dia = formatarDiaHora(d);
    return 'Prevista para ${dia[0].toLowerCase()}${dia.substring(1)}';
  }

  /// Rótulo do cartão de água para leitor de tela, em ml exatos:
  /// "Água: 2.550 de 2.600 ml".
  static String rotuloAgua(int total, int meta) =>
      'Água: ${formatarMilhar(total)} de ${formatarMl(meta)}';
}
