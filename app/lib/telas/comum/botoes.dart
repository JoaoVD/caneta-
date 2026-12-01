import 'package:material_ui/material_ui.dart';

import '../../tema/tokens.dart';

const double _alturaBotao = 52;

ButtonStyle _estiloBase({
  required Color fundo,
  required Color texto,
  BorderSide? borda,
}) {
  return ButtonStyle(
    minimumSize: const WidgetStatePropertyAll(Size(64, _alturaBotao)),
    padding: const WidgetStatePropertyAll(
      EdgeInsets.symmetric(horizontal: Espacos.s6, vertical: Espacos.s3),
    ),
    backgroundColor: WidgetStatePropertyAll(fundo),
    foregroundColor: WidgetStatePropertyAll(texto),
    side: borda == null ? null : WidgetStatePropertyAll(borda),
    shape: const WidgetStatePropertyAll(StadiumBorder()),
    elevation: const WidgetStatePropertyAll(0),
  );
}

class _BotaoBase extends StatelessWidget {
  const _BotaoBase({
    required this.texto,
    required this.onPressed,
    required this.fundo,
    required this.corTexto,
    this.borda,
  });

  final String texto;
  final VoidCallback? onPressed;
  final Color fundo;
  final Color corTexto;
  final BorderSide? borda;

  @override
  Widget build(BuildContext context) {
    final estiloTexto = Theme.of(context).textTheme.bodyMedium
        ?.copyWith(color: corTexto);
    return SizedBox(
      width: double.infinity,
      child: FilledButton(
        onPressed: onPressed,
        style: _estiloBase(fundo: fundo, texto: corTexto, borda: borda),
        child: Text(texto, textAlign: TextAlign.center, style: estiloTexto),
      ),
    );
  }
}

/// Ação principal: fundo `primary`, texto branco, pílula de 52 pt.
class BotaoPrincipal extends StatelessWidget {
  const BotaoPrincipal({
    super.key,
    required this.texto,
    required this.onPressed,
  });

  final String texto;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => _BotaoBase(
    texto: texto,
    onPressed: onPressed,
    fundo: Cores.primary,
    corTexto: Cores.card,
  );
}

/// Chamada para agir ("Começar", "Registrar"): fundo `accent`, texto `ink`.
/// Uma por tela.
class BotaoAcao extends StatelessWidget {
  const BotaoAcao({super.key, required this.texto, required this.onPressed});

  final String texto;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => _BotaoBase(
    texto: texto,
    onPressed: onPressed,
    fundo: Cores.accent,
    corTexto: Cores.ink,
  );
}

/// Ação secundária: fundo `primary-tint`, borda `border-strong`.
class BotaoSecundario extends StatelessWidget {
  const BotaoSecundario({
    super.key,
    required this.texto,
    required this.onPressed,
  });

  final String texto;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => _BotaoBase(
    texto: texto,
    onPressed: onPressed,
    fundo: Cores.primaryTint,
    corTexto: Cores.primaryStrong,
    borda: const BorderSide(color: Cores.borderStrong),
  );
}
