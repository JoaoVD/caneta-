import 'package:material_ui/material_ui.dart';

import '../../tema/tokens.dart';

const double _alturaBotao = 52;

ButtonStyle _estiloBase({
  required Color fundo,
  required Color texto,
  required Color fundoPressionado,
  required Color sobreposicao,
  BorderSide? borda,
}) {
  return ButtonStyle(
    minimumSize: const WidgetStatePropertyAll(Size(64, _alturaBotao)),
    padding: const WidgetStatePropertyAll(
      EdgeInsets.symmetric(horizontal: Espacos.s6, vertical: Espacos.s3),
    ),
    backgroundColor: WidgetStateProperty.resolveWith((estados) {
      if (estados.contains(WidgetState.disabled)) return Cores.border;
      if (estados.contains(WidgetState.pressed)) return fundoPressionado;
      return fundo;
    }),
    foregroundColor: WidgetStateProperty.resolveWith(
      (estados) =>
          estados.contains(WidgetState.disabled) ? Cores.inkMuted : texto,
    ),
    overlayColor: WidgetStateProperty.resolveWith(
      (estados) => estados.contains(WidgetState.pressed) ? sobreposicao : null,
    ),
    side: borda == null ? null : WidgetStatePropertyAll(borda),
    shape: const WidgetStatePropertyAll(StadiumBorder()),
    elevation: const WidgetStatePropertyAll(0),
  );
}

/// Sobreposição ao pressionar: `primary-strong` translúcida, para o texto
/// continuar legível sobre qualquer fundo.
final Color _sobreposicaoPadrao = Cores.primaryStrong.withValues(alpha: 0.16);

class _BotaoBase extends StatelessWidget {
  const _BotaoBase({
    required this.texto,
    required this.onPressed,
    required this.fundo,
    required this.corTexto,
    required this.fundoPressionado,
    this.borda,
    this.rotuloAcessivel,
  });

  final String texto;
  final VoidCallback? onPressed;
  final Color fundo;
  final Color corTexto;
  final Color fundoPressionado;
  final BorderSide? borda;
  final String? rotuloAcessivel;

  @override
  Widget build(BuildContext context) {
    final habilitado = onPressed != null;
    final estiloTexto = Theme.of(context).textTheme.bodyMedium
        ?.copyWith(color: habilitado ? corTexto : Cores.inkMuted);
    return SizedBox(
      width: double.infinity,
      child: FilledButton(
        onPressed: onPressed,
        style: _estiloBase(
          fundo: fundo,
          texto: corTexto,
          fundoPressionado: fundoPressionado,
          sobreposicao: _sobreposicaoPadrao,
          borda: borda,
        ),
        child: Text(
          texto,
          textAlign: TextAlign.center,
          style: estiloTexto,
          semanticsLabel: rotuloAcessivel,
        ),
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
    fundoPressionado: Cores.primaryStrong,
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
    fundoPressionado: Cores.accent,
  );
}

/// Ação secundária: fundo `primary-tint`, borda `border-strong`.
/// [rotuloAcessivel] troca o que o leitor de tela ouve (ex.: "Desvincular
/// Ana Ribeiro" quando há vários botões "Desvincular").
class BotaoSecundario extends StatelessWidget {
  const BotaoSecundario({
    super.key,
    required this.texto,
    required this.onPressed,
    this.rotuloAcessivel,
  });

  final String texto;
  final VoidCallback? onPressed;
  final String? rotuloAcessivel;

  @override
  Widget build(BuildContext context) => _BotaoBase(
    texto: texto,
    onPressed: onPressed,
    fundo: Cores.primaryTint,
    corTexto: Cores.primaryStrong,
    fundoPressionado: Cores.primaryTint,
    borda: const BorderSide(color: Cores.borderStrong),
    rotuloAcessivel: rotuloAcessivel,
  );
}
