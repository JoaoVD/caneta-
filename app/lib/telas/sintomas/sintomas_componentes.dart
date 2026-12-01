import 'package:caneta_plus/dominio/alarmes.dart';
import 'package:caneta_plus/tema/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Linha de um sintoma com os botões 0–3. Com fonte grande ou tela estreita,
/// o nome fica acima dos botões.
class EscalaSintoma extends StatelessWidget {
  const EscalaSintoma({
    super.key,
    required this.codigo,
    required this.nome,
    required this.valor,
    required this.aoEscolher,
  });

  /// Prefixo das chaves dos botões (`nausea:2`).
  final String codigo;
  final String nome;
  final int? valor;
  final ValueChanged<int> aoEscolher;

  @override
  Widget build(BuildContext context) {
    final rotulo = Text(nome, style: Theme.of(context).textTheme.bodyMedium);
    final botoes = Wrap(
      spacing: Espacos.s1,
      runSpacing: Espacos.s1,
      children: [
        for (var n = 0; n <= 3; n++)
          _BotaoIntensidade(
            key: ValueKey('$codigo:$n'),
            rotuloAcessivel: '$nome: $n de 3',
            numero: n,
            escolhido: valor == n,
            aoTocar: () => aoEscolher(n),
          ),
      ],
    );
    return LayoutBuilder(
      builder: (context, limites) {
        final larguraNome = MediaQuery.textScalerOf(context).scale(120);
        final empilhar = limites.maxWidth < larguraNome + 4 * 44 + 3 * 4;
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: Espacos.s2),
          child: empilhar
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    rotulo,
                    const SizedBox(height: Espacos.s1),
                    botoes,
                  ],
                )
              : Row(
                  children: [
                    Expanded(child: rotulo),
                    const SizedBox(width: Espacos.s2),
                    botoes,
                  ],
                ),
        );
      },
    );
  }
}

/// Botão de 44 pt. Escolhido: fundo `primary` e borda grossa (não só cor).
class _BotaoIntensidade extends StatelessWidget {
  const _BotaoIntensidade({
    super.key,
    required this.rotuloAcessivel,
    required this.numero,
    required this.escolhido,
    required this.aoTocar,
  });

  final String rotuloAcessivel;
  final int numero;
  final bool escolhido;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) {
    final forma = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(Raios.sm),
      side: escolhido
          ? const BorderSide(color: Cores.primaryStrong, width: 3)
          : const BorderSide(color: Cores.borderStrong),
    );
    return Semantics(
      label: rotuloAcessivel,
      button: true,
      selected: escolhido,
      onTap: aoTocar,
      excludeSemantics: true,
      child: Material(
        color: escolhido ? Cores.primary : Cores.card,
        shape: forma,
        child: InkWell(
          customBorder: forma,
          onTap: aoTocar,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: Padding(
                padding: const EdgeInsets.all(Espacos.s1),
                child: Text(
                  '$numero',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: escolhido ? Cores.card : Cores.ink,
                    fontWeight: FontWeight.w700,
                    decoration: escolhido ? TextDecoration.underline : null,
                    decorationColor: Cores.card,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Bloco "Sinais de alarme" (`danger-tint`). Com algum marcado, mostra na
/// hora o aviso com [textoAlarme] e o botão "Ligar 192".
class BlocoAlarmes extends StatelessWidget {
  const BlocoAlarmes({
    super.key,
    required this.sinais,
    required this.marcados,
    required this.aoMarcar,
    required this.aoLigar,
  });

  static const titulo = 'Sinais de alarme';
  static const dica =
      'Marcou algum? Procure atendimento médico agora. Seu médico vinculado '
      'também será avisado.';
  static const ligar = 'Ligar 192';

  final List<SinalAlarme> sinais;
  final Set<String> marcados;
  final void Function(String codigo, bool marcado) aoMarcar;
  final VoidCallback aoLigar;

  @override
  Widget build(BuildContext context) {
    final texto = Theme.of(context).textTheme;
    // Material (não DecoratedBox): o toque dos itens aparece sobre o fundo.
    return Material(
      color: Cores.dangerTint,
      borderRadius: BorderRadius.circular(Raios.md),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Espacos.s4,
          vertical: Espacos.s3,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              child: Row(
                children: [
                  const Icon(
                    Icons.warning_amber_rounded,
                    color: Cores.danger,
                    size: 18,
                  ),
                  const SizedBox(width: Espacos.s2),
                  Expanded(
                    child: Text(
                      titulo,
                      style: texto.bodyMedium?.copyWith(color: Cores.danger),
                    ),
                  ),
                ],
              ),
            ),
            for (final s in sinais)
              CheckboxListTile(
                value: marcados.contains(s.codigo),
                onChanged: (v) => aoMarcar(s.codigo, v ?? false),
                title: Text(s.texto, style: texto.bodyLarge),
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: EdgeInsets.zero,
                activeColor: Cores.danger,
                checkColor: Cores.card,
                side: const BorderSide(color: Cores.danger, width: 2),
              ),
            if (exigeAtendimento(marcados.toList()))
              _Aviso(aoLigar: aoLigar)
            else
              Text(
                dica,
                style: texto.labelSmall?.copyWith(
                  color: Cores.inkMuted,
                  letterSpacing: 0,
                  fontWeight: FontWeight.w400,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Aviso extends StatelessWidget {
  const _Aviso({required this.aoLigar});

  final VoidCallback aoLigar;

  @override
  Widget build(BuildContext context) {
    final texto = Theme.of(context).textTheme;
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(top: Espacos.s2),
        padding: const EdgeInsets.all(Espacos.s3),
        decoration: BoxDecoration(
          color: Cores.card,
          border: Border.all(color: Cores.danger, width: 2),
          borderRadius: BorderRadius.circular(Raios.sm),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.warning_amber_rounded, color: Cores.danger),
                const SizedBox(width: Espacos.s2),
                Expanded(
                  child: Text(
                    textoAlarme,
                    style: texto.bodyMedium?.copyWith(color: Cores.danger),
                  ),
                ),
              ],
            ),
            const SizedBox(height: Espacos.s3),
            FilledButton.icon(
              onPressed: aoLigar,
              icon: const Icon(Icons.phone),
              label: Text(
                BlocoAlarmes.ligar,
                textAlign: TextAlign.center,
                style: texto.bodyMedium?.copyWith(color: Cores.card),
              ),
              style: FilledButton.styleFrom(
                backgroundColor: Cores.danger,
                foregroundColor: Cores.card,
                minimumSize: const Size(44, 52),
                shape: const StadiumBorder(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
