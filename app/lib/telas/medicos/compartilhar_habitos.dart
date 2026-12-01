import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../dados/repositorios/relatorios_repositorio.dart';
import '../../dados/repositorios/vinculos_repositorio.dart';
import '../../tema/tokens.dart';

class CompartilharHabitos extends ConsumerStatefulWidget {
  const CompartilharHabitos({super.key, required this.medico});
  final MedicoVinculado medico;

  @override
  ConsumerState<CompartilharHabitos> createState() =>
      _CompartilharHabitosState();
}

class _CompartilharHabitosState extends ConsumerState<CompartilharHabitos> {
  bool _ocupado = false;

  Future<void> _alterar(RelatoriosRepositorio repo, bool autorizar) async {
    setState(() => _ocupado = true);
    try {
      final confirmou = await showDialog<bool>(
        context: context,
        builder: (contexto) => AlertDialog(
          title: Text(
            autorizar
                ? 'Compartilhar alimentação e treino?'
                : 'Revogar acesso aos hábitos?',
          ),
          content: Text(
            autorizar
                ? '${widget.medico.nome} poderá consultar seus registros de proteína e treino no painel e nos relatórios Premium enquanto o vínculo estiver ativo. Você pode revogar essa autorização quando quiser.'
                : '${widget.medico.nome} deixará de ver proteína e treino no painel e em novos relatórios. Arquivos já baixados continuam fora do app.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(contexto, false),
              child: const Text('Cancelar'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(contexto, true),
              child: Text(autorizar ? 'Autorizar' : 'Revogar'),
            ),
          ],
        ),
      );
      if (confirmou != true || !mounted) return;
      await repo.autorizar(widget.medico.medicoId, autorizar);
      if (mounted) ref.invalidate(habitosAutorizadosProvider);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Não foi possível atualizar a autorização.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final repo = ref.watch(relatoriosRepositorioProvider);
    if (repo == null) return const SizedBox.shrink();
    final consulta = ref.watch(habitosAutorizadosProvider);
    final lista = consulta.value;
    if (lista == null) {
      if (consulta.hasError) {
        return TextButton(
          onPressed: () => ref.invalidate(habitosAutorizadosProvider),
          child: const Text('Atualizar autorizações'),
        );
      }
      return const SizedBox.shrink();
    }
    final autorizado = lista.contains(widget.medico.medicoId);
    if (!autorizado && !widget.medico.verificado) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(top: Espacos.s2),
      child: TextButton(
        onPressed: _ocupado ? null : () => _alterar(repo, !autorizado),
        child: Text(
          autorizado
              ? 'Revogar acesso aos hábitos'
              : 'Compartilhar alimentação e treino',
        ),
      ),
    );
  }
}
