import 'package:caneta_plus/dominio/formatos.dart';

/// Textos da tela Meus médicos (sem tela aprovada; ver a nota de textos
/// para revisar).
abstract final class TextosMedicos {
  static const titulo = 'Meus médicos';
  static const vazio = 'Nenhum médico vinculado ainda.';
  static const vazioApoio =
      'Se o seu médico usa o Caneta+, peça o código dele e vincule aqui. '
      'Ele passa a acompanhar seus registros entre as consultas.';
  static const adicionar = 'Adicionar médico';
  static const semRetorno = 'Nenhum retorno marcado';
  static const pendente = 'Aguardando verificação';
  static const recusado = 'CRM não verificado';
  static String retorno(DateTime d) =>
      'Próximo retorno: ${formatarDataPorExtenso(d)}';
  static const desvincular = 'Desvincular';
  static String desvincularRotulo(String nome) => 'Desvincular $nome';
  static String confirmarTitulo(String nome) => 'Desvincular $nome?';
  static const confirmarCorpo =
      'A partir de agora, este médico deixa de ver seus registros. Para '
      'vincular de novo, você vai precisar do código dele.';
  static const cancelar = 'Cancelar';
  static const desvinculado = 'Vínculo desfeito.';
  static const vinculado = 'Médico vinculado.';
  static const listaSalva =
      'Não foi possível atualizar. Esta é a última lista salva.';
  static const carregando = 'Carregando';

  // Folha "Vincular médico".
  static const folhaTitulo = 'Vincular médico';
  static const vincular = 'Vincular';
  static const fechar = 'Fechar';
}
