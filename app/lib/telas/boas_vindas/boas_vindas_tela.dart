import 'package:caneta_plus/telas/comum/botoes.dart';
import 'package:caneta_plus/tema/tokens.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Primeira tela do app, como a arte aprovada `BoasVindas`.
class BoasVindasTela extends StatelessWidget {
  const BoasVindasTela({super.key});

  @override
  Widget build(BuildContext context) {
    final texto = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, caixa) => SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              Espacos.s6,
              Espacos.s8,
              Espacos.s6,
              Espacos.s8,
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: caixa.maxHeight - Espacos.s8 * 2,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _Marca(),
                  const SizedBox(height: Espacos.s8),
                  Text(
                    'Sua caneta, acompanhada de perto.',
                    style: texto.displaySmall?.copyWith(
                      fontSize: 34,
                      height: 40 / 34,
                    ),
                  ),
                  const SizedBox(height: Espacos.s3),
                  Text(
                    'O Caneta+ organiza sua rotina entre as consultas para você '
                    'tirar o melhor do tratamento — e chegar no retorno com tudo '
                    'anotado.',
                    style: texto.bodyLarge?.copyWith(color: Cores.inkMuted),
                  ),
                  const SizedBox(height: Espacos.s8),
                  const _Beneficio(
                    icone: Icons.schedule,
                    titulo: 'Lembretes de aplicação',
                    descricao: 'No dia e horário certos, com rodízio do local.',
                  ),
                  const SizedBox(height: Espacos.s4),
                  const _Beneficio(
                    icone: Icons.fitness_center,
                    titulo: 'Proteína, água e treino de força',
                    descricao: 'Para perder gordura e preservar a musculatura.',
                  ),
                  const SizedBox(height: Espacos.s4),
                  const _Beneficio(
                    icone: Icons.show_chart,
                    titulo: 'Relatório para o seu médico',
                    descricao: 'Ele acompanha sua evolução, se você autorizar.',
                  ),
                  const SizedBox(height: Espacos.s8),
                  BotaoPrincipal(
                    texto: 'Começar',
                    onPressed: () => context.push('/criar-conta'),
                  ),
                  const SizedBox(height: Espacos.s3),
                  SizedBox(
                    width: double.infinity,
                    child: TextButton(
                      style: TextButton.styleFrom(
                        minimumSize: const Size(44, 44),
                        foregroundColor: Cores.primary,
                      ),
                      onPressed: () => context.push('/entrar'),
                      child: Text(
                        'Já tenho conta',
                        textAlign: TextAlign.center,
                        style: texto.bodyMedium?.copyWith(color: Cores.primary),
                      ),
                    ),
                  ),
                  const SizedBox(height: Espacos.s3),
                  Text(
                    'O Caneta+ não substitui o acompanhamento médico. '
                    'Para maiores de 18 anos.',
                    textAlign: TextAlign.center,
                    style: texto.bodySmall?.copyWith(
                      fontSize: 12,
                      height: 16 / 12,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Marca extends StatelessWidget {
  const _Marca();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Ícone Caneta+',
      child: ExcludeSemantics(
        child: Container(
          width: 88,
          height: 88,
          decoration: BoxDecoration(
            color: Cores.primary,
            borderRadius: BorderRadius.circular(Raios.lg),
          ),
          child: const Icon(Icons.vaccines, color: Cores.card, size: 48),
        ),
      ),
    );
  }
}

class _Beneficio extends StatelessWidget {
  const _Beneficio({
    required this.icone,
    required this.titulo,
    required this.descricao,
  });

  final IconData icone;
  final String titulo;
  final String descricao;

  @override
  Widget build(BuildContext context) {
    final texto = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: const BoxDecoration(
            color: Cores.primaryTint,
            shape: BoxShape.circle,
          ),
          child: Icon(icone, size: 18, color: Cores.primary),
        ),
        const SizedBox(width: Espacos.s3),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(titulo, style: texto.bodyMedium),
              Text(descricao, style: texto.bodySmall),
            ],
          ),
        ),
      ],
    );
  }
}
