import '../../dados/repositorios/prato_repositorio.dart';

/// Textos da tela "Seu prato" (canvas "Caneta+ — Tela central"; em revisão).
abstract final class TextosPrato {
  static const titulo = 'Seu prato';
  static const analisando = 'Analisando o seu prato…';
  static const proteinaRotulo = 'PROTEÍNA NESTE PRATO';
  static const dica = 'Estimativa pela foto. Ajuste os gramas se precisar.';
  static const estimativa = 'estimativa';
  static const registrar = 'Registrar refeição';
  static const semComida =
      'Não encontramos comida nesta foto. Tente de novo com o prato inteiro '
      'aparecendo.';
  static const limite =
      'Você já usou as fotos grátis desta semana. No Premium, dá para usar '
      'a foto em todas as refeições.';
  static const limiteDiario =
      'Você chegou ao limite de fotos de hoje. Amanhã libera de novo; até lá, '
      'registre sem foto.';
  static const verPremium = 'Ver Premium';
  static const erroModelo = 'Não foi possível analisar a foto agora.';
  static const semConexao = 'Sem conexão. Tente de novo quando estiver online.';
  static const fotoRuim = 'Não conseguimos ler esta foto. Tente outra.';
  static const cadastro = 'Conclua seu cadastro para analisar fotos.';
  static const semLogin = 'Entre na sua conta de novo para analisar fotos.';
  static const consentimentoTitulo = 'Antes da primeira foto';
  static const consentimentoTexto =
      'Para estimar a proteína, a foto do seu prato é enviada ao serviço de '
      'inteligência artificial do Google Cloud, em São Paulo. O Caneta+ não '
      'guarda a foto e o Google não a usa para treinar a IA. Você pode '
      'registrar refeições sem foto e retirar este aceite em Privacidade '
      'quando quiser.';
  static const consentimentoAceitar = 'Concordo e analisar';
  static const tentar = 'Tentar de novo';
  static const voltar = 'Voltar';
  static const carboidrato = 'Carboidrato';
  static const gordura = 'Gordura';
  static const energia = 'Energia';

  static String total(double g) => 'Uns ${g.round()} g';
  static String gramas(num g) => '${decimal(g)} g';
  static String mais(String nome) => 'Mais 10 g de $nome';
  static String menos(String nome) => 'Menos 10 g de $nome';
  static String restantes(int n) => switch (n) {
    0 => 'Esta foi a última foto grátis da semana.',
    1 => 'Resta 1 foto grátis nesta semana.',
    _ => 'Restam $n fotos grátis nesta semana.',
  };
  static String decimal(num v) => v == v.roundToDouble()
      ? '${v.round()}'
      : v.toStringAsFixed(1).replaceAll('.', ',');

  static String erro(MotivoErroPrato m) => switch (m) {
    MotivoErroPrato.limite => limite,
    MotivoErroPrato.limiteDiario => limiteDiario,
    MotivoErroPrato.conexao => semConexao,
    MotivoErroPrato.foto => fotoRuim,
    MotivoErroPrato.cadastro => cadastro,
    MotivoErroPrato.consentimento => consentimentoTexto,
    MotivoErroPrato.semLogin => semLogin,
    MotivoErroPrato.modelo => erroModelo,
  };
}
