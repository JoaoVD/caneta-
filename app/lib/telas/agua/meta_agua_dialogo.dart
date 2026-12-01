import 'package:caneta_plus/dominio/formatos.dart';
import 'package:caneta_plus/dominio/meta_agua.dart';
import 'package:caneta_plus/telas/agua/textos_agua.dart';
import 'package:caneta_plus/tema/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Pergunta a nova meta (500–6000 ml, passos de 250), começando em [atual].
/// Devolve null se o paciente cancelar.
Future<int?> perguntarMetaAgua(BuildContext context, int atual) =>
    showDialog<int>(
      context: context,
      builder: (_) => _DialogoMeta(inicial: metaParaAjuste(atual)),
    );

class _DialogoMeta extends StatefulWidget {
  const _DialogoMeta({required this.inicial});

  final int inicial;

  @override
  State<_DialogoMeta> createState() => _DialogoMetaState();
}

class _DialogoMetaState extends State<_DialogoMeta> {
  late int _ml = widget.inicial;

  void _somar(int passo) => setState(() => _ml += passo);

  @override
  Widget build(BuildContext context) {
    final texto = Theme.of(context).textTheme;
    const passo = metaAjustadaPassoMl;
    return AlertDialog(
      title: const Text(TextosAgua.tituloMeta),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: Espacos.s2,
              children: [
                IconButton.outlined(
                  tooltip: TextosAgua.diminuir,
                  onPressed: _ml - passo >= metaAjustadaMinMl
                      ? () => _somar(-passo)
                      : null,
                  icon: const Icon(Icons.remove),
                ),
                Semantics(
                  liveRegion: true,
                  child: Text(formatarMl(_ml), style: texto.headlineSmall),
                ),
                IconButton.outlined(
                  tooltip: TextosAgua.aumentar,
                  onPressed: _ml + passo <= metaAjustadaMaxMl
                      ? () => _somar(passo)
                      : null,
                  icon: const Icon(Icons.add),
                ),
              ],
            ),
            const SizedBox(height: Espacos.s3),
            Text(
              TextosAgua.limites,
              style: texto.bodySmall?.copyWith(color: Cores.inkMuted),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          style: TextButton.styleFrom(minimumSize: const Size(44, 44)),
          child: const Text(TextosAgua.cancelar),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(_ml),
          style: TextButton.styleFrom(minimumSize: const Size(44, 44)),
          child: const Text(TextosAgua.salvarMeta),
        ),
      ],
    );
  }
}
