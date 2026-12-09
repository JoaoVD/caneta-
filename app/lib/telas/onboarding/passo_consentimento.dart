import 'package:caneta_plus/telas/comum/cartao.dart';
import 'package:caneta_plus/telas/conta/campos_conta.dart';
import 'package:caneta_plus/telas/onboarding/componentes_onboarding.dart';
import 'package:caneta_plus/telas/onboarding/onboarding_controlador.dart';
import 'package:caneta_plus/tema/tokens.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Texto do consentimento de uso (versão `termos-2026-11-30`), separado dos
/// termos de uso.
const textosConsentimento = [
  (
    'Para que usamos',
    'Para lembrar você das aplicações e organizar seus registros de peso, '
        'sintomas, água e alimentação.',
  ),
  (
    'O que guardamos',
    'Seus dados de cadastro, do tratamento e os registros que você fizer.',
  ),
  (
    'Com quem compartilhamos',
    'Com ninguém. Se quiser mostrar seus registros a alguém, você mesmo '
        'exporta o resumo em PDF.',
  ),
  (
    'Seus direitos',
    'Você pode exportar ou excluir seus dados quando quiser, em Perfil.',
  ),
  ('Onde ficam', 'Em servidores no Brasil, em São Paulo.'),
];

const textoAceite =
    'Concordo com o uso dos meus dados de saúde no Caneta+ para essas '
    'finalidades.';

class PassoConsentimento extends ConsumerStatefulWidget {
  const PassoConsentimento({super.key});

  @override
  ConsumerState<PassoConsentimento> createState() => _PassoConsentimentoState();
}

class _PassoConsentimentoState extends ConsumerState<PassoConsentimento>
    with EnvioPasso {
  final _form = GlobalKey<FormState>();

  void _continuar() {
    if (!_form.currentState!.validate()) return;
    enviar(() => ref.read(onboardingProvider.notifier).aceitarConsentimento());
  }

  @override
  Widget build(BuildContext context) {
    final texto = Theme.of(context).textTheme;
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const CabecalhoPasso(
            titulo: 'Seus dados, com cuidado',
            subtitulo:
                'Antes de começar, veja como o Caneta+ usa o que você '
                'registra. Este consentimento é separado dos termos de uso.',
          ),
          CartaoCaneta(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final (titulo, corpo) in textosConsentimento) ...[
                  Text(titulo, style: texto.bodyMedium),
                  const SizedBox(height: Espacos.s1),
                  Text(corpo, style: texto.bodyLarge),
                  const SizedBox(height: Espacos.s3),
                ],
              ],
            ),
          ),
          const SizedBox(height: Espacos.s4),
          FormField<bool>(
            initialValue: false,
            validator: (v) =>
                v == true ? null : 'Marque a caixa para continuar.',
            builder: (campo) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                CheckboxListTile(
                  value: campo.value ?? false,
                  onChanged: (v) => campo.didChange(v ?? false),
                  controlAffinity: ListTileControlAffinity.leading,
                  contentPadding: EdgeInsets.zero,
                  title: Text(textoAceite, style: texto.bodyLarge),
                ),
                if (campo.errorText != null) MensagemConta(campo.errorText!),
              ],
            ),
          ),
          const SizedBox(height: Espacos.s4),
          rodape(aoTocar: _continuar),
        ],
      ),
    );
  }
}
