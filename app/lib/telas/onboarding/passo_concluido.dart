import 'package:caneta_plus/telas/onboarding/componentes_onboarding.dart';
import 'package:caneta_plus/telas/onboarding/onboarding_controlador.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Passo 7: fim. Apaga o rascunho local e leva ao "Hoje" (o roteador muda
/// de tela quando a conta fica `pronto`).
class PassoConcluido extends ConsumerStatefulWidget {
  const PassoConcluido({super.key});

  @override
  ConsumerState<PassoConcluido> createState() => _PassoConcluidoState();
}

class _PassoConcluidoState extends ConsumerState<PassoConcluido>
    with EnvioPasso {
  @override
  Widget build(BuildContext context) {
    final concluido = ref.watch(onboardingProvider).value?.concluido ?? false;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const CabecalhoPasso(
          titulo: 'Tudo pronto',
          subtitulo:
              'Seu tratamento está anotado. A partir de agora, o '
              'Caneta+ lembra você das aplicações e acompanha seu dia a dia. '
              'Você pode mudar essas respostas quando quiser, em Perfil.',
        ),
        if (concluido)
          const Center(
            child: CircularProgressIndicator(semanticsLabel: 'Carregando'),
          )
        else
          rodape(
            texto: 'Ir para o início',
            aoTocar: () =>
                enviar(ref.read(onboardingProvider.notifier).concluir),
          ),
      ],
    );
  }
}
