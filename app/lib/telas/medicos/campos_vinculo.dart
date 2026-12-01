import 'package:caneta_plus/telas/conta/campos_conta.dart';
import 'package:caneta_plus/telas/onboarding/componentes_onboarding.dart';
import 'package:caneta_plus/tema/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Texto do consentimento de compartilhamento com o médico (versão
/// `compartilhar-2026-11-30`), mostrado no momento do vínculo: no passo 6
/// do onboarding e na folha "Vincular médico".
const textoConsentimentoMedico =
    'Ao vincular, este médico poderá ver seus registros de aplicações, '
    'sintomas, peso e água desde o início do tratamento. Você pode '
    'desvincular quando quiser.';

const textoAutorizoCompartilhar =
    'Autorizo o compartilhamento com este médico.';

const msgMarqueAutorizacao = 'Marque a caixa para vincular.';

const rotuloCodigoMedico = 'Código do médico';

const msgInformeCodigo = 'Informe o código do médico.';

/// Campo do código do médico (obrigatório).
class CampoCodigoMedico extends StatelessWidget {
  const CampoCodigoMedico({super.key, required this.controlador});

  final TextEditingController controlador;

  @override
  Widget build(BuildContext context) => CampoOnboarding(
    rotulo: rotuloCodigoMedico,
    controlador: controlador,
    validador: (v) => (v ?? '').trim().isEmpty ? msgInformeCodigo : null,
  );
}

/// Texto do consentimento e a caixa "Autorizo…", que precisa estar marcada
/// para o formulário validar.
class CampoConsentimentoMedico extends StatelessWidget {
  const CampoConsentimentoMedico({super.key});

  @override
  Widget build(BuildContext context) {
    final texto = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(textoConsentimentoMedico, style: texto.bodyLarge),
        const SizedBox(height: Espacos.s2),
        FormField<bool>(
          initialValue: false,
          validator: (v) => v == true ? null : msgMarqueAutorizacao,
          builder: (campo) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              CheckboxListTile(
                value: campo.value ?? false,
                onChanged: (v) => campo.didChange(v ?? false),
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: EdgeInsets.zero,
                title: Text(textoAutorizoCompartilhar, style: texto.bodyLarge),
              ),
              if (campo.errorText != null) MensagemConta(campo.errorText!),
            ],
          ),
        ),
      ],
    );
  }
}
