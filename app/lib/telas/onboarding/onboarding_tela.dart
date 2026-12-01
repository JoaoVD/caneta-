import 'package:caneta_plus/telas/onboarding/onboarding_controlador.dart';
import 'package:caneta_plus/telas/onboarding/passo_alimentacao.dart';
import 'package:caneta_plus/telas/onboarding/passo_concluido.dart';
import 'package:caneta_plus/telas/onboarding/passo_consentimento.dart';
import 'package:caneta_plus/telas/onboarding/passo_dados.dart';
import 'package:caneta_plus/telas/onboarding/passo_medico.dart';
import 'package:caneta_plus/telas/onboarding/passo_tratamento.dart';
import 'package:caneta_plus/telas/onboarding/passo_treino.dart';
import 'package:caneta_plus/tema/tokens.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Barra "Passo N de 7" com o progresso, como na tela aprovada.
class BarraPassos extends StatelessWidget {
  const BarraPassos({super.key, required this.passo, this.aoVoltar});

  final int passo;
  final VoidCallback? aoVoltar;

  @override
  Widget build(BuildContext context) {
    final rotulo = 'Passo $passo de $totalPassosOnboarding';
    return Row(
      children: [
        if (aoVoltar != null) ...[
          Semantics(
            button: true,
            label: 'Voltar',
            child: Material(
              color: Cores.card,
              shape: const CircleBorder(side: BorderSide(color: Cores.border)),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: aoVoltar,
                child: const SizedBox(
                  width: 44,
                  height: 44,
                  child: Icon(Icons.chevron_left, color: Cores.ink),
                ),
              ),
            ),
          ),
          const SizedBox(width: Espacos.s3),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                rotulo,
                style: Theme.of(context).textTheme.labelSmall
                    ?.copyWith(color: Cores.inkMuted, letterSpacing: 0),
              ),
              const SizedBox(height: Espacos.s1 + 2),
              ExcludeSemantics(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(Raios.pill),
                  child: LinearProgressIndicator(
                    value: passo / totalPassosOnboarding,
                    minHeight: 6,
                    color: Cores.primary,
                    backgroundColor: Cores.border,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Os 7 passos. O passo mostrado é sempre o salvo no controlador (a rota
/// `/onboarding/:passo` só serve de destino para o roteador).
class OnboardingTela extends ConsumerWidget {
  const OnboardingTela({super.key});

  Widget _conteudo(EstadoOnboarding e) => switch (e.passo) {
    1 => const PassoConsentimento(),
    2 => PassoDados(inicial: e.dados),
    3 => PassoTratamento(inicial: e.tratamento),
    4 => PassoAlimentacao(inicial: e.alimentacao),
    5 => PassoTreino(inicial: e.treino, nascimento: e.dados?.nascimento),
    6 => const PassoMedico(),
    _ => const PassoConcluido(),
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final estado = ref.watch(onboardingProvider).value;
    if (estado == null) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(semanticsLabel: 'Carregando'),
        ),
      );
    }
    final podeVoltar = estado.passo > 2 && estado.passo < totalPassosOnboarding;
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            Espacos.s4 + 4,
            Espacos.s6,
            Espacos.s4 + 4,
            Espacos.s6 + 4,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              BarraPassos(
                passo: estado.passo,
                aoVoltar: podeVoltar
                    ? () => ref.read(onboardingProvider.notifier).voltar()
                    : null,
              ),
              const SizedBox(height: Espacos.s6),
              KeyedSubtree(
                key: ValueKey('passo-${estado.passo}'),
                child: _conteudo(estado),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
