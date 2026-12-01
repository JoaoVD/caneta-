import 'package:caneta_plus/dados/local/banco.dart';
import 'package:caneta_plus/dominio/adesao.dart';
import 'package:caneta_plus/dominio/formatos.dart';
import 'package:caneta_plus/dominio/modelos.dart';
import 'package:caneta_plus/tema/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Rótulo em caixa alta acima do título de um cartão (`overline`).
class Sobretitulo extends StatelessWidget {
  const Sobretitulo(this.texto, {super.key, this.cor = Cores.inkMuted});

  final String texto;
  final Color cor;

  @override
  Widget build(BuildContext context) => Text(
    texto,
    style: Theme.of(context).textTheme.labelSmall?.copyWith(color: cor),
  );
}

/// Ordem da grade do rodízio, como na tela aprovada.
const ordemGradeRodizio = [
  [LocalAplicacao.bracoEsq, LocalAplicacao.abdomeEsq, LocalAplicacao.coxaEsq],
  [LocalAplicacao.bracoDir, LocalAplicacao.abdomeDir, LocalAplicacao.coxaDir],
];

/// Grade 3×2 dos locais. "sugerido" e "última" aparecem como texto (não só
/// cor) e no rótulo para leitor de tela: "Abdome esquerdo, sugerido".
class GradeRodizio extends StatelessWidget {
  const GradeRodizio({
    super.key,
    required this.sugerido,
    required this.ultimo,
    required this.aoEscolher,
  });

  final LocalAplicacao sugerido;
  final LocalAplicacao? ultimo;
  final ValueChanged<LocalAplicacao> aoEscolher;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final (i, linha) in ordemGradeRodizio.indexed) ...[
          if (i > 0) const SizedBox(height: Espacos.s2),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (j, local) in linha.indexed) ...[
                  if (j > 0) const SizedBox(width: Espacos.s2),
                  Expanded(child: _celula(context, local)),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _celula(BuildContext context, LocalAplicacao local) {
    final eSugerido = local == sugerido;
    final eUltimo = local == ultimo && !eSugerido;
    final marca = eSugerido
        ? 'sugerido'
        : eUltimo
        ? 'última'
        : null;
    final cor = eSugerido
        ? Cores.primaryStrong
        : eUltimo
        ? Cores.inkMuted
        : Cores.ink;
    final estilo = Theme.of(context).textTheme.labelSmall
        ?.copyWith(color: cor, letterSpacing: 0);
    return Semantics(
      button: true,
      label: [local.nomeCompleto, ?marca].join(', '),
      excludeSemantics: true,
      child: Material(
        color: eSugerido ? Cores.primaryTint : Cores.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Raios.sm),
          side: BorderSide(color: eSugerido ? Cores.primary : Cores.border),
        ),
        child: InkWell(
          key: ValueKey('local:${local.valorBanco}'),
          borderRadius: BorderRadius.circular(Raios.sm),
          onTap: () => aoEscolher(local),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Padding(
              padding: const EdgeInsets.all(Espacos.s1),
              child: Center(
                child: Text(
                  [local.rotulo, ?marca].join('\n'),
                  textAlign: TextAlign.center,
                  style: estilo,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Selo de pontualidade: sempre com texto; "Atrasada" também muda o fundo.
class SeloPontualidade extends StatelessWidget {
  const SeloPontualidade(this.p, {super.key});

  final Pontualidade p;

  @override
  Widget build(BuildContext context) {
    final atrasada = p == Pontualidade.atrasada;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: Espacos.s2,
        vertical: Espacos.s1,
      ),
      decoration: BoxDecoration(
        color: atrasada ? Cores.surface : Cores.primaryTint,
        border: atrasada ? Border.all(color: Cores.borderStrong) : null,
        borderRadius: BorderRadius.circular(Raios.pill),
      ),
      child: Text(
        p.rotulo,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: atrasada ? Cores.ink : Cores.primaryStrong,
          fontWeight: FontWeight.w700,
          letterSpacing: 0,
        ),
      ),
    );
  }
}

/// Uma linha do histórico: data e hora, local e dose, selo.
class LinhaHistorico extends StatelessWidget {
  const LinhaHistorico({super.key, required this.aplicacao, required this.t});

  final Aplicacao aplicacao;
  final Tratamento t;

  @override
  Widget build(BuildContext context) {
    final texto = Theme.of(context).textTheme;
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: Espacos.s3),
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: Cores.border)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    formatarRegistro(aplicacao.aplicadaEm),
                    style: texto.bodyMedium,
                  ),
                  Text(
                    '${aplicacao.local.nomeCompleto} · ${aplicacao.doseTexto}',
                    style: texto.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(width: Espacos.s2),
            Flexible(
              child: SeloPontualidade(pontualidade(t, aplicacao.aplicadaEm)),
            ),
          ],
        ),
      ),
    );
  }
}
