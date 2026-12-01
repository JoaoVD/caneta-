import 'package:caneta_plus/dados/repositorios/onboarding_remoto.dart';
import 'package:caneta_plus/telas/comum/botoes.dart';
import 'package:caneta_plus/telas/conta/campos_conta.dart';
import 'package:caneta_plus/tema/tokens.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Título e texto de apoio de um passo.
class CabecalhoPasso extends StatelessWidget {
  const CabecalhoPasso({super.key, required this.titulo, this.subtitulo});

  final String titulo;
  final String? subtitulo;

  @override
  Widget build(BuildContext context) {
    final texto = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(titulo, style: texto.headlineSmall),
        ),
        if (subtitulo != null) ...[
          const SizedBox(height: Espacos.s2),
          Text(
            subtitulo!,
            style: texto.bodyLarge?.copyWith(color: Cores.inkMuted),
          ),
        ],
        const SizedBox(height: Espacos.s6),
      ],
    );
  }
}

/// Rótulo acima de um campo (13 px, peso 600).
class RotuloCampo extends StatelessWidget {
  const RotuloCampo(this.texto, {super.key});

  final String texto;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: Espacos.s2),
    child: Text(
      texto,
      style: Theme.of(context).textTheme.bodySmall
          ?.copyWith(color: Cores.ink, fontWeight: FontWeight.w600),
    ),
  );
}

/// Campo de texto com rótulo acima, aviso opcional abaixo e erro com ícone.
class CampoOnboarding extends StatelessWidget {
  const CampoOnboarding({
    super.key,
    required this.rotulo,
    required this.controlador,
    this.validador,
    this.teclado,
    this.dica,
    this.aviso,
  });

  final String rotulo;
  final TextEditingController controlador;
  final String? Function(String?)? validador;
  final TextInputType? teclado;
  final String? dica;
  final String? aviso;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: Espacos.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(child: RotuloCampo(rotulo)),
          Semantics(
            label: rotulo,
            child: TextFormField(
              key: ValueKey('campo:$rotulo'),
              controller: controlador,
              validator: validador,
              keyboardType: teclado,
              errorBuilder: (context, erro) => MensagemConta(erro),
              decoration: InputDecoration(hintText: dica),
            ),
          ),
          if (aviso != null) ...[
            const SizedBox(height: Espacos.s1),
            Text(aviso!, style: Theme.of(context).textTheme.bodySmall),
          ],
        ],
      ),
    );
  }
}

Widget _chip({
  required String texto,
  required bool selecionado,
  required ValueChanged<bool> aoTocar,
}) => ChoiceChip(
  label: Text(texto),
  selected: selecionado,
  onSelected: aoTocar,
  showCheckmark: false,
  materialTapTargetSize: MaterialTapTargetSize.padded,
  shape: const StadiumBorder(side: BorderSide(color: Cores.borderStrong)),
  backgroundColor: Cores.card,
  selectedColor: Cores.primary,
  labelStyle: TextStyle(
    color: selecionado ? Cores.card : Cores.ink,
    fontWeight: FontWeight.w600,
  ),
);

/// Escolha única em chips, validada com o formulário.
class CampoEscolha<T> extends FormField<T> {
  CampoEscolha({
    super.key,
    required String rotulo,
    required Map<T, String> opcoes,
    super.initialValue,
    ValueChanged<T>? aoMudar,
    bool obrigatorio = true,
    String mensagem = 'Escolha uma opção.',
  }) : super(
         validator: (v) => obrigatorio && v == null ? mensagem : null,
         builder: (campo) => Padding(
           padding: const EdgeInsets.only(bottom: Espacos.s4),
           child: Column(
             crossAxisAlignment: CrossAxisAlignment.start,
             children: [
               RotuloCampo(rotulo),
               Wrap(
                 spacing: Espacos.s2,
                 runSpacing: Espacos.s2,
                 children: [
                   for (final MapEntry(key: valor, value: texto)
                       in opcoes.entries)
                     _chip(
                       texto: texto,
                       selecionado: campo.value == valor,
                       aoTocar: (_) {
                         campo.didChange(valor);
                         aoMudar?.call(valor);
                       },
                     ),
                 ],
               ),
               if (campo.errorText != null) ...[
                 const SizedBox(height: Espacos.s1),
                 MensagemConta(campo.errorText!),
               ],
             ],
           ),
         ),
       );
}

/// Escolha múltipla em chips (opcional).
class CampoMultiplo extends StatelessWidget {
  const CampoMultiplo({
    super.key,
    required this.rotulo,
    required this.opcoes,
    required this.selecionados,
    required this.aoMudar,
  });

  final String rotulo;
  final Map<String, String> opcoes;
  final Set<String> selecionados;
  final ValueChanged<Set<String>> aoMudar;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: Espacos.s4),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RotuloCampo(rotulo),
        Wrap(
          spacing: Espacos.s2,
          runSpacing: Espacos.s2,
          children: [
            for (final MapEntry(key: valor, value: texto) in opcoes.entries)
              _chip(
                texto: texto,
                selecionado: selecionados.contains(valor),
                aoTocar: (marcado) => aoMudar(
                  marcado
                      ? {...selecionados, valor}
                      : ({...selecionados}..remove(valor)),
                ),
              ),
          ],
        ),
      ],
    ),
  );
}

/// Envio de um passo: guarda o "enviando" e a mensagem de erro, e monta o
/// rodapé (erro com ícone + botão).
mixin EnvioPasso<T extends ConsumerStatefulWidget> on ConsumerState<T> {
  bool enviando = false;
  String? erroEnvio;

  Future<void> enviar(Future<void> Function() acao) async {
    if (enviando) return;
    setState(() {
      enviando = true;
      erroEnvio = null;
    });
    try {
      await acao();
    } catch (e) {
      if (mounted) setState(() => erroEnvio = mensagemErroOnboarding(e));
    } finally {
      if (mounted) setState(() => enviando = false);
    }
  }

  Widget rodape({String texto = 'Continuar', required VoidCallback aoTocar}) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (erroEnvio != null) ...[
            MensagemConta(erroEnvio!),
            const SizedBox(height: Espacos.s4),
          ],
          const SizedBox(height: Espacos.s2),
          BotaoPrincipal(texto: texto, onPressed: enviando ? null : aoTocar),
        ],
      );
}
