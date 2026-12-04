import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../dados/repositorios/rotina_repositorio.dart';
import '../../dominio/rotina.dart';
import '../../tema/tokens.dart';
import '../comum/cartao.dart';

class EstadoRotina extends ConsumerWidget {
  const EstadoRotina({super.key, required this.semana, required this.conteudo});

  final String semana;
  final Widget Function(RotinaSemanal) conteudo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref
        .watch(rotinaProvider(semana))
        .when(
          loading: () => const Center(
            child: CircularProgressIndicator(semanticsLabel: 'Carregando'),
          ),
          error: (_, _) => Center(
            child: TextButton(
              onPressed: () => ref.invalidate(rotinaServidorProvider(semana)),
              child: const Text('Não foi possível carregar. Tentar de novo'),
            ),
          ),
          data: (rotina) {
            if (!rotina.premium) {
              return _Aviso(
                'Este recurso faz parte do Caneta+ Premium.',
                acao: TextButton(
                  onPressed: () => context.push('/assinatura'),
                  child: const Text('Ver Premium'),
                ),
              );
            }
            if (rotina.preferencias == null) {
              return const _Aviso(
                'As suas preferências ainda não foram cadastradas.',
              );
            }
            return conteudo(rotina);
          },
        );
  }
}

class _Aviso extends StatelessWidget {
  const _Aviso(this.texto, {this.acao});
  final String texto;
  final Widget? acao;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(Espacos.s4),
    children: [
      CartaoCaneta(child: Column(children: [Text(texto), ?acao])),
    ],
  );
}

class AtualizarSugestoes extends ConsumerWidget {
  const AtualizarSugestoes({
    super.key,
    required this.semana,
    required this.mensagem,
  });

  final String semana;
  final String mensagem;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Padding(
    padding: const EdgeInsets.only(top: Espacos.s3),
    child: CartaoCaneta(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(mensagem),
          TextButton.icon(
            onPressed: () => ref.invalidate(rotinaServidorProvider(semana)),
            icon: const Icon(Icons.refresh),
            label: const Text('Atualizar sugestões'),
          ),
        ],
      ),
    ),
  );
}

class ProgressoProteina extends StatelessWidget {
  const ProgressoProteina({super.key, required this.total, required this.meta});
  final int total;
  final int? meta;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text('PROTEÍNA'),
      Text(
        meta == null ? '$total g registrados' : '$total de $meta g',
        style: Theme.of(context).textTheme.titleLarge,
      ),
      if (meta != null) ...[
        const SizedBox(height: Espacos.s2),
        LinearProgressIndicator(
          value: (total / meta!).clamp(0, 1).toDouble(),
          color: Cores.accent,
          backgroundColor: Cores.border,
          borderRadius: BorderRadius.circular(Raios.pill),
          minHeight: Espacos.s2,
          semanticsLabel: 'Progresso da meta de proteína',
        ),
      ],
    ],
  );
}

void mensagemRegistro(BuildContext context) => ScaffoldMessenger.of(context)
    .showSnackBar(
      const SnackBar(content: Text('Não foi possível salvar. Tente de novo.')),
    );
