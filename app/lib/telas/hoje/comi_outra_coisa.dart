import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../tema/tokens.dart';
import '../comum/botoes.dart';

/// Textos do "Comi outra coisa" (em revisão).
abstract final class TextosComiOutra {
  static const comoTitulo = 'Como você quer registrar?';
  static const camera = 'Fotografar o prato';
  static const galeria = 'Escolher foto da galeria';
  static const semFoto = 'Registrar sem foto';
  static const fotoAviso = 'A foto é analisada e não fica guardada.';
  static const fotoIndisponivel =
      'Não foi possível abrir a câmera ou a galeria. Confira as permissões '
      'do Caneta+ nas configurações do aparelho.';
  static const outraTitulo = 'O que você comeu?';
  static const outraTexto =
      'Se souber, informe quanto de proteína tinha. Se não, registre assim mesmo.';
  static const outraCampo = 'Proteína aproximada (g)';
  static const outraInvalida = 'Use um número de 0 a 150.';
  static const registrar = 'Registrar';
  static const semEstimativa = 'Registrar sem estimativa';
}

enum ComoRegistrar { camera, galeria, semFoto }

/// Pergunta como registrar a refeição que não foi a sugerida. Sem a análise
/// de foto disponível, só oferece registrar sem foto.
Future<ComoRegistrar?> escolherComoRegistrar(
  BuildContext context, {
  required bool comFoto,
}) => showModalBottomSheet<ComoRegistrar>(
  context: context,
  showDragHandle: true,
  isScrollControlled: true,
  builder: (context) => SafeArea(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(Espacos.s4, 0, Espacos.s4, Espacos.s4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            TextosComiOutra.comoTitulo,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: Espacos.s3),
          if (comFoto) ...[
            BotaoPrincipal(
              texto: TextosComiOutra.camera,
              onPressed: () => Navigator.of(context).pop(ComoRegistrar.camera),
            ),
            const SizedBox(height: Espacos.s2),
            BotaoSecundario(
              texto: TextosComiOutra.galeria,
              onPressed: () => Navigator.of(context).pop(ComoRegistrar.galeria),
            ),
            const SizedBox(height: Espacos.s2),
            Text(
              TextosComiOutra.fotoAviso,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: Espacos.s2),
          ],
          BotaoSecundario(
            texto: TextosComiOutra.semFoto,
            onPressed: () => Navigator.of(context).pop(ComoRegistrar.semFoto),
          ),
        ],
      ),
    ),
  ),
);

/// Proteína aproximada da refeição: os gramas, 0 sem estimativa ou null.
Future<int?> perguntarProteina(BuildContext context) =>
    showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => const _FolhaProteina(),
    );

void avisarFotoIndisponivel(BuildContext context) => ScaffoldMessenger.of(
  context,
).showSnackBar(const SnackBar(content: Text(TextosComiOutra.fotoIndisponivel)));

/// "Comi outra coisa": proteína aproximada (opcional). Devolve os gramas,
/// 0 sem estimativa, ou null se fechou sem registrar.
class _FolhaProteina extends StatefulWidget {
  const _FolhaProteina();

  @override
  State<_FolhaProteina> createState() => _FolhaProteinaState();
}

class _FolhaProteinaState extends State<_FolhaProteina> {
  final _gramas = TextEditingController();
  String? _erro;

  @override
  void dispose() {
    _gramas.dispose();
    super.dispose();
  }

  void _registrar() {
    final g = int.tryParse(_gramas.text.trim());
    if (g == null || g < 0 || g > 150) {
      setState(() => _erro = TextosComiOutra.outraInvalida);
      return;
    }
    Navigator.of(context).pop(g);
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: EdgeInsets.fromLTRB(
        Espacos.s4,
        0,
        Espacos.s4,
        Espacos.s4 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            TextosComiOutra.outraTitulo,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: Espacos.s2),
          const Text(TextosComiOutra.outraTexto),
          const SizedBox(height: Espacos.s3),
          TextField(
            controller: _gramas,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: InputDecoration(
              labelText: TextosComiOutra.outraCampo,
              errorText: _erro,
            ),
            onSubmitted: (_) => _registrar(),
          ),
          const SizedBox(height: Espacos.s3),
          BotaoPrincipal(
            texto: TextosComiOutra.registrar,
            onPressed: _registrar,
          ),
          const SizedBox(height: Espacos.s2),
          BotaoSecundario(
            texto: TextosComiOutra.semEstimativa,
            onPressed: () => Navigator.of(context).pop(0),
          ),
        ],
      ),
    ),
  );
}
