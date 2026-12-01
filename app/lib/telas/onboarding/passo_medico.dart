import 'package:caneta_plus/telas/comum/botoes.dart';
import 'package:caneta_plus/telas/conta/campos_conta.dart';
import 'package:caneta_plus/telas/onboarding/componentes_onboarding.dart';
import 'package:caneta_plus/telas/onboarding/onboarding_controlador.dart';
import 'package:caneta_plus/tema/tokens.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Texto do consentimento de compartilhamento (versão
/// `compartilhar-medico-2026-11-30`), dado no momento do vínculo.
const textoCompartilhamento =
    'Ao vincular, o médico deste código passa a ver seus registros no '
    'Caneta+, desde o início do tratamento no app. Ele só lê, não altera '
    'nada. Você pode desfazer o vínculo quando quiser.';

const textoAutorizo = 'Autorizo o compartilhamento com este médico.';

/// Passo 6: médico (opcional). "Pular" ou informar o código.
class PassoMedico extends ConsumerStatefulWidget {
  const PassoMedico({super.key});

  @override
  ConsumerState<PassoMedico> createState() => _PassoMedicoState();
}

class _PassoMedicoState extends ConsumerState<PassoMedico> with EnvioPasso {
  final _form = GlobalKey<FormState>();
  final _codigo = TextEditingController();
  bool _comCodigo = false;

  @override
  void dispose() {
    _codigo.dispose();
    super.dispose();
  }

  void _vincular() {
    if (!_form.currentState!.validate()) return;
    enviar(
      () => ref.read(onboardingProvider.notifier).vincularMedico(_codigo.text),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controlador = ref.read(onboardingProvider.notifier);
    final texto = Theme.of(context).textTheme;
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const CabecalhoPasso(
            titulo: 'Seu médico',
            subtitulo:
                'Se o seu médico usa o Caneta+, ele pode acompanhar '
                'seus registros entre as consultas. Você também pode fazer '
                'isso depois, em Médicos.',
          ),
          if (!_comCodigo) ...[
            BotaoPrincipal(
              texto: 'Tenho um código',
              onPressed: () => setState(() => _comCodigo = true),
            ),
            const SizedBox(height: Espacos.s3),
            BotaoSecundario(
              texto: 'Pular',
              onPressed: enviando
                  ? null
                  : () => enviar(controlador.pularMedico),
            ),
          ] else ...[
            CampoOnboarding(
              rotulo: 'Código do médico',
              controlador: _codigo,
              validador: (v) => (v ?? '').trim().isEmpty
                  ? 'Informe o código do médico.'
                  : null,
            ),
            Text(textoCompartilhamento, style: texto.bodyLarge),
            const SizedBox(height: Espacos.s2),
            FormField<bool>(
              initialValue: false,
              validator: (v) =>
                  v == true ? null : 'Marque a caixa para vincular.',
              builder: (campo) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  CheckboxListTile(
                    value: campo.value ?? false,
                    onChanged: (v) => campo.didChange(v ?? false),
                    controlAffinity: ListTileControlAffinity.leading,
                    contentPadding: EdgeInsets.zero,
                    title: Text(textoAutorizo, style: texto.bodyLarge),
                  ),
                  if (campo.errorText != null) MensagemConta(campo.errorText!),
                ],
              ),
            ),
            const SizedBox(height: Espacos.s2),
            rodape(texto: 'Vincular', aoTocar: _vincular),
            const SizedBox(height: Espacos.s3),
            BotaoSecundario(
              texto: 'Pular',
              onPressed: enviando
                  ? null
                  : () => enviar(controlador.pularMedico),
            ),
          ],
          if (!_comCodigo && erroEnvio != null) ...[
            const SizedBox(height: Espacos.s4),
            MensagemConta(erroEnvio!),
          ],
        ],
      ),
    );
  }
}
