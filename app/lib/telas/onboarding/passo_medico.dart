import 'package:caneta_plus/telas/comum/botoes.dart';
import 'package:caneta_plus/telas/medicos/campos_vinculo.dart';
import 'package:caneta_plus/telas/conta/campos_conta.dart';
import 'package:caneta_plus/telas/onboarding/componentes_onboarding.dart';
import 'package:caneta_plus/telas/onboarding/onboarding_controlador.dart';
import 'package:caneta_plus/tema/tokens.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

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
                'isso depois, em Meus médicos, no Perfil.',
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
            CampoCodigoMedico(controlador: _codigo),
            const CampoConsentimentoMedico(),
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
