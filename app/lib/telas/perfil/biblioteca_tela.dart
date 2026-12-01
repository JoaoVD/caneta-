import 'package:caneta_plus/dados/repositorios/biblioteca_repositorio.dart';
import 'package:caneta_plus/tema/tokens.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class BibliotecaTela extends ConsumerWidget {
  const BibliotecaTela({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final artigos = ref.watch(artigosProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Biblioteca')),
      body: SafeArea(
        child: artigos.when(
          data: (itens) => ListView(
            padding: const EdgeInsets.all(Espacos.s4),
            children: [
              if (itens.isEmpty)
                const Text('Nenhum artigo disponível por enquanto.'),
              for (final artigo in itens)
                ExpansionTile(
                  title: Text(artigo.titulo),
                  childrenPadding: const EdgeInsets.all(Espacos.s4),
                  children: [Text(artigo.corpo)],
                ),
            ],
          ),
          loading: () => const Center(
            child: CircularProgressIndicator(
              semanticsLabel: 'Carregando artigos',
            ),
          ),
          error: (_, _) => Center(
            child: TextButton(
              onPressed: () => ref.invalidate(artigosProvider),
              child: const Text('Tentar de novo'),
            ),
          ),
        ),
      ),
    );
  }
}
