import 'package:caneta_plus/dominio/formatos.dart';
import 'package:caneta_plus/telas/agua/adicionar_agua.dart';
import 'package:caneta_plus/telas/agua/textos_agua.dart';
import 'package:caneta_plus/telas/caneta/caneta_componentes.dart';
import 'package:caneta_plus/telas/hoje/textos_hoje.dart';
import 'package:caneta_plus/tema/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Água de hoje ("1,2 de 2,6 L"), com "+ 250 ml". O resto do cartão abre a
/// tela Água.
class CartaoAgua extends StatelessWidget {
  const CartaoAgua({
    super.key,
    required this.resumo,
    required this.aoAdicionar,
    required this.aoAbrir,
  });

  final ResumoAgua resumo;
  final VoidCallback aoAdicionar;
  final VoidCallback aoAbrir;

  @override
  Widget build(BuildContext context) {
    final texto = Theme.of(context).textTheme;
    final (:total, :meta) = resumo;
    return Container(
      decoration: BoxDecoration(
        color: Cores.card,
        border: Border.all(color: Cores.border),
        borderRadius: BorderRadius.circular(Raios.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            button: true,
            label: [
              TextosHoje.rotuloAgua(total, meta.ml),
              if (total >= meta.ml) TextosAgua.metaAtingida,
            ].join('. '),
            onTap: aoAbrir,
            excludeSemantics: true,
            child: Material(
              type: MaterialType.transparency,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(Raios.md),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: aoAbrir,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    Espacos.s4,
                    Espacos.s4,
                    Espacos.s4,
                    Espacos.s2,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Sobretitulo(TextosHoje.agua),
                      const SizedBox(height: Espacos.s1),
                      Text.rich(
                        TextSpan(
                          text: formatarLitros(total),
                          style: texto.titleMedium,
                          children: [
                            TextSpan(
                              text: ' de ${formatarLitrosMeta(meta.ml)} L',
                              style: texto.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      if (total >= meta.ml) ...[
                        const SizedBox(height: Espacos.s1),
                        Text(TextosAgua.metaAtingida, style: texto.bodySmall),
                      ],
                      const SizedBox(height: Espacos.s2),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(Raios.pill),
                        child: LinearProgressIndicator(
                          value: (total / meta.ml).clamp(0, 1).toDouble(),
                          minHeight: Espacos.s2,
                          color: Cores.primary,
                          backgroundColor: Cores.border,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              Espacos.s4,
              Espacos.s2,
              Espacos.s4,
              Espacos.s4,
            ),
            child: Semantics(
              label: TextosAgua.adicionar(250),
              button: true,
              onTap: aoAdicionar,
              excludeSemantics: true,
              child: FilledButton(
                onPressed: aoAdicionar,
                style: FilledButton.styleFrom(
                  backgroundColor: Cores.primaryTint,
                  foregroundColor: Cores.primaryStrong,
                  minimumSize: const Size.fromHeight(44),
                  shape: const StadiumBorder(),
                ),
                child: Text(
                  TextosHoje.maisAgua,
                  textAlign: TextAlign.center,
                  style: texto.bodyMedium?.copyWith(color: Cores.primaryStrong),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
