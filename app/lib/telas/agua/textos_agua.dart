import 'package:caneta_plus/dominio/formatos.dart';

/// Textos da tela Água (sem tela aprovada; em revisão).
abstract final class TextosAgua {
  static const titulo = 'Água';
  static const hoje = 'Hoje';
  static const metaAtingida = 'Meta atingida';
  static const progresso = 'Água de hoje';
  static const sugeridaPeso = 'Sugerida pelo seu peso mais recente.';
  static const sugeridaSemPeso = 'Sugerida até você registrar seu peso.';
  static const ajustadaPorVoce = 'Meta ajustada por você.';
  static const dica =
      'Se o seu médico orientou outra quantidade de líquidos por dia, '
      'ajuste a meta.';
  static const ajustar = 'Ajustar meta';
  static const usarSugerida = 'Usar meta sugerida';
  static const desfazer = 'Desfazer';
  static const desfeito = 'Registro desfeito.';
  static const erroRegistrar = 'Não foi possível registrar. Tente de novo.';
  static const tituloMeta = 'Meta de água';
  static const diminuir = 'Diminuir 250 ml';
  static const aumentar = 'Aumentar 250 ml';
  static const limites = 'Entre 500 e 6.000 ml.';
  static const cancelar = 'Cancelar';
  static const salvarMeta = 'Salvar';

  /// "950 de 2.500 ml".
  static String total(int ml, int meta) =>
      '${formatarMilhar(ml)} de ${formatarMl(meta)}';
  static String sugerida(int ml) => 'Sugerida: ${formatarMl(ml)}';
  static String registrado(int ml) => '${formatarMl(ml)} registrados.';
  static String adicionar(int ml) => 'Adicionar ${formatarMl(ml)}';
  static String botao(int ml) => '+${formatarMl(ml)}';
}
