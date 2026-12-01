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
class EditarTratamentoTela extends ConsumerWidget {
  const EditarTratamentoTela({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final editavel = ref.watch(tratamentoEditavelProvider);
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
            AsyncData(value: final e?) => PassoTratamento(
              inicial: e.dados,
              textoBotao: TextosEditarTratamento.salvar,
              aoSalvar: (t) async {
                await ref.read(salvarTratamentoEditadoProvider)(e.id, t);
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text(TextosEditarTratamento.salvo)),
                );
                context.pop();
              },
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
