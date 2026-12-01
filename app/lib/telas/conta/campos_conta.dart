import 'package:caneta_plus/tema/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Validações dos formulários de conta (devolvem a mensagem ou null).
String? validarNome(String? v) =>
    (v ?? '').trim().isEmpty ? 'Informe seu nome.' : null;

String? validarEmail(String? v) {
  final email = (v ?? '').trim();
  final ok = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email);
  return ok ? null : 'Informe um e-mail válido.';
}

String? validarSenhaNova(String? v) =>
    (v ?? '').length < 8 ? 'Use pelo menos 8 caracteres.' : null;

String? validarSenhaInformada(String? v) =>
    (v ?? '').isEmpty ? 'Informe sua senha.' : null;

/// Campo de texto dos formulários de conta.
class CampoConta extends StatelessWidget {
  const CampoConta({
    super.key,
    required this.rotulo,
    required this.controlador,
    required this.validador,
    this.teclado,
    this.dicasAutopreenchimento,
    this.senha = false,
    this.acao = TextInputAction.next,
    this.aoEnviar,
  });

  final String rotulo;
  final TextEditingController controlador;
  final String? Function(String?) validador;
  final TextInputType? teclado;
  final Iterable<String>? dicasAutopreenchimento;
  final bool senha;
  final TextInputAction acao;
  final VoidCallback? aoEnviar;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controlador,
      validator: validador,
      keyboardType: teclado,
      obscureText: senha,
      autocorrect: !senha,
      enableSuggestions: !senha,
      autofillHints: dicasAutopreenchimento,
      textInputAction: acao,
      onFieldSubmitted: aoEnviar == null ? null : (_) => aoEnviar!(),
      errorBuilder: (context, erro) => MensagemConta(erro),
      decoration: InputDecoration(labelText: rotulo),
    );
  }
}

/// Mensagem do formulário, anunciada por leitores de tela. Erro (`danger`)
/// sempre vem com ícone e texto.
class MensagemConta extends StatelessWidget {
  const MensagemConta(this.texto, {super.key, this.erro = true});

  final String texto;
  final bool erro;

  @override
  Widget build(BuildContext context) {
    final estilo = Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: erro ? Cores.danger : Cores.primaryStrong);
    return Semantics(
      liveRegion: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (erro) ...[
            const ExcludeSemantics(
              child: Icon(Icons.error_outline, size: 16, color: Cores.danger),
            ),
            const SizedBox(width: Espacos.s1),
          ],
          Expanded(child: Text(texto, style: estilo)),
        ],
      ),
    );
  }
}
