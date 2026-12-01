import 'package:caneta_plus/dados/repositorios/conta_repositorio.dart';
import 'package:caneta_plus/dados/repositorios/editar_tratamento.dart';
import 'package:caneta_plus/telas/caneta/caneta_tela.dart';
import 'package:caneta_plus/telas/onboarding/passo_tratamento.dart';
import 'package:caneta_plus/tema/tokens.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

abstract final class TextosEditarTratamento {
  static const salvar = 'Salvar';
  static const salvo = 'Tratamento atualizado.';
}

/// Perfil › Seu tratamento: o mesmo formulário do passo 3, preenchido com o
/// tratamento guardado. Salvar atualiza o mesmo tratamento no servidor (por
/// isso precisa de conexão) e refaz os lembretes.
class EditarTratamentoTela extends ConsumerStatefulWidget {
  const EditarTratamentoTela({super.key});

  @override
  ConsumerState<EditarTratamentoTela> createState() =>
      _EditarTratamentoTelaState();
}

class _EditarTratamentoTelaState extends ConsumerState<EditarTratamentoTela> {
  bool _encerrando = false;

  Future<void> _encerrar(
    Future<void> Function(String) registrar,
    String id,
  ) async {
    if (_encerrando) return;
    setState(() => _encerrando = true);
    try {
      final confirmou = await showDialog<bool>(
        context: context,
        builder: (contexto) => AlertDialog(
          title: const Text('Registrar fim do tratamento?'),
          content: const Text(
            'Se você já encerrou o tratamento, pode registrar aqui. '
            'Os lembretes de aplicação param e seus registros continuam disponíveis.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(contexto),
              child: const Text('Voltar'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(contexto, true),
              child: const Text('Registrar encerramento'),
            ),
          ],
        ),
      );
      if (confirmou != true || !mounted) return;
      await registrar(id);
      if (!mounted) return;
      ref.invalidate(tratamentoEditavelProvider);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Fim do tratamento registrado.')),
      );
      context.pop();
    } catch (erro) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(traduzirErroConta(erro))));
      }
    } finally {
      if (mounted) setState(() => _encerrando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final editavel = ref.watch(tratamentoEditavelProvider);
    final encerrar = ref.watch(encerrarTratamentoRemotoProvider);
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            Espacos.s4 + 4,
            Espacos.s2,
            Espacos.s4 + 4,
            Espacos.s6 + 4,
          ),
          child: switch (editavel) {
            AsyncData(value: final e?) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AbsorbPointer(
                  absorbing: _encerrando,
                  child: PassoTratamento(
                    inicial: e.dados,
                    textoBotao: TextosEditarTratamento.salvar,
                    aoSalvar: (t) async {
                      await ref.read(salvarTratamentoEditadoProvider)(e.id, t);
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(TextosEditarTratamento.salvo),
                        ),
                      );
                      context.pop();
                    },
                  ),
                ),
                if (encerrar != null)
                  TextButton(
                    onPressed: _encerrando
                        ? null
                        : () => _encerrar(encerrar, e.id),
                    child: const Text('Registrar fim do tratamento'),
                  ),
              ],
            ),
            AsyncLoading() => const Center(
              child: CircularProgressIndicator(semanticsLabel: 'Carregando'),
            ),
            _ => Text(
              TextosCaneta.semTratamento,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          },
        ),
      ),
    );
  }
}
