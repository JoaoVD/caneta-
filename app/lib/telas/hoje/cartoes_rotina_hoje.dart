import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../dados/repositorios/rotina_repositorio.dart';
import '../../dominio/rotina.dart';
import '../../tema/tokens.dart';
import '../comum/cartao.dart';
import '../rotina/componentes_rotina.dart';
import '../rotina/refeicao_acoes.dart';

class ResumoHabitosHoje extends ConsumerWidget {
  const ResumoHabitosHoje({super.key, required this.hoje, required this.agua});

  final DateTime hoje;
  final Widget agua;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dia = chaveDia(hoje);
    final rotina = ref
        .watch(rotinaProvider(chaveDia(inicioSemana(hoje))))
        .value;
    if (rotina == null || !rotina.premium || rotina.preferencias == null) {
      return agua;
    }

    final refeicoes = rotina.refeicoes(dia);
    final pendente = refeicoes
        .where(
          (r) =>
              rotina.receita(dia, r) != null &&
              rotina.registroRefeicao(dia, r['momento'] as String) == null,
        )
        .firstOrNull;
    final receita = pendente == null ? null : rotina.receita(dia, pendente);
    final treino = rotina.treino(dia);
    final exercicios = linhasRotina(treino?['exercicios']);
    final proteina = CartaoCaneta(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ProgressoProteina(total: rotina.proteina(dia), meta: rotina.meta),
          TextButton(
            onPressed: () => context.go('/comer'),
            child: const Text('Registrar'),
          ),
        ],
      ),
    );
    return Column(
      children: [
        LayoutBuilder(
          builder: (context, tamanho) {
            final escala = MediaQuery.textScalerOf(context).scale(14) / 14;
            if (tamanho.maxWidth < 310 || escala > 1.25) {
              return Column(
                children: [
                  agua,
                  const SizedBox(height: Espacos.s3),
                  proteina,
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: agua),
                const SizedBox(width: Espacos.s3),
                Expanded(child: proteina),
              ],
            );
          },
        ),
        if (pendente != null && receita != null) ...[
          const SizedBox(height: Espacos.s3),
          _RefeicaoHoje(
            hoje: hoje,
            rotina: rotina,
            momento: MomentoRefeicao.doCodigo(pendente['momento'] as String),
            receita: receita,
          ),
        ],
        if (treino != null && exercicios.isNotEmpty) ...[
          const SizedBox(height: Espacos.s3),
          CartaoCaneta(
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(treino['titulo'] as String),
              subtitle: Text(
                '${rotina.preferencias!['duracao_treino']} min · ${exercicios.length} exercícios',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.go('/treino'),
            ),
          ),
        ],
      ],
    );
  }
}

class _RefeicaoHoje extends ConsumerStatefulWidget {
  const _RefeicaoHoje({
    required this.hoje,
    required this.rotina,
    required this.momento,
    required this.receita,
  });
  final DateTime hoje;
  final RotinaSemanal rotina;
  final MomentoRefeicao momento;
  final Receita receita;

  @override
  ConsumerState<_RefeicaoHoje> createState() => _RefeicaoHojeState();
}

class _RefeicaoHojeState extends ConsumerState<_RefeicaoHoje> {
  bool _salvando = false;

  Future<void> _comi() async {
    setState(() => _salvando = true);
    try {
      await ref
          .read(registrosRotinaProvider)
          .refeicao(
            widget.hoje,
            widget.momento,
            'sugerida',
            receita: widget.receita,
            meta: widget.rotina.meta,
          );
    } catch (_) {
      if (mounted) mensagemRegistro(context);
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  @override
  Widget build(BuildContext context) => CartaoCaneta(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${widget.momento.rotulo.toUpperCase()} · ${widget.receita.proteina} G DE PROTEÍNA',
        ),
        Text(
          widget.receita.nome,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        Wrap(
          spacing: Espacos.s2,
          children: [
            FilledButton(
              onPressed: _salvando ? null : _comi,
              child: const Text('Comi'),
            ),
            OutlinedButton(
              onPressed: _salvando
                  ? null
                  : () => abrirRefeicao(
                      context,
                      widget.rotina,
                      widget.hoje,
                      widget.momento,
                      widget.receita,
                      true,
                    ),
              child: const Text('Comi outra coisa'),
            ),
          ],
        ),
      ],
    ),
  );
}
