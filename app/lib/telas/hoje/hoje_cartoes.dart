import 'package:caneta_plus/dominio/formatos.dart';
import 'package:caneta_plus/dominio/modelos.dart';
import 'package:caneta_plus/telas/caneta/caneta_componentes.dart';
import 'package:caneta_plus/telas/comum/botoes.dart';
import 'package:caneta_plus/telas/hoje/textos_hoje.dart';
import 'package:caneta_plus/tema/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Cartão branco inteiro tocável, com borda e raio da marca.
class CartaoTocavel extends StatelessWidget {
  const CartaoTocavel({super.key, required this.aoTocar, required this.child});

  final VoidCallback aoTocar;
  final Widget child;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(
      button: true,
      child: Material(
        color: Cores.card,
        shape: RoundedRectangleBorder(
          side: const BorderSide(color: Cores.border),
          borderRadius: BorderRadius.circular(Raios.md),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: aoTocar,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Padding(
              padding: const EdgeInsets.all(Espacos.s4),
              child: child,
            ),
          ),
        ),
      ),
    ),
  );
}

/// Cartão verde da próxima aplicação. Atrasada: "Aplicação atrasada", a data
/// prevista e "Registrar agora".
class CartaoProximaAplicacao extends StatelessWidget {
  const CartaoProximaAplicacao({
    super.key,
    required this.prevista,
    required this.atrasada,
    required this.sugerido,
    required this.aoRegistrar,
  });

  final DateTime prevista;
  final bool atrasada;
  final LocalAplicacao sugerido;
  final VoidCallback aoRegistrar;

  @override
  Widget build(BuildContext context) {
    final texto = Theme.of(context).textTheme;
    final apoio = texto.bodySmall?.copyWith(color: Cores.primaryTint);
    return Container(
      padding: const EdgeInsets.all(Espacos.s4),
      decoration: BoxDecoration(
        color: Cores.primary,
        borderRadius: BorderRadius.circular(Raios.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: MergeSemantics(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Sobretitulo(
                        TextosHoje.proxima,
                        cor: Cores.primaryTint,
                      ),
                      const SizedBox(height: Espacos.s1),
                      Text(
                        atrasada
                            ? TextosHoje.atrasada
                            : formatarDiaHora(prevista),
                        style: texto.titleMedium?.copyWith(color: Cores.card),
                      ),
                      if (atrasada)
                        Text(TextosHoje.prevista(prevista), style: apoio),
                      Text(TextosHoje.sugestao(sugerido), style: apoio),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: Espacos.s2),
              const ExcludeSemantics(
                child: CircleAvatar(
                  radius: 22,
                  backgroundColor: Cores.primaryStrong,
                  child: Icon(Icons.vaccines_outlined, color: Cores.card),
                ),
              ),
            ],
          ),
          if (atrasada) ...[
            const SizedBox(height: Espacos.s4),
            BotaoAcao(texto: TextosHoje.registrarAgora, onPressed: aoRegistrar),
          ],
        ],
      ),
    );
  }
}

/// "Como você está hoje?": o cartão inteiro abre Sintomas.
class CartaoSintomas extends StatelessWidget {
  const CartaoSintomas({super.key, required this.aoTocar});

  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) {
    final texto = Theme.of(context).textTheme;
    return CartaoTocavel(
      aoTocar: aoTocar,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(TextosHoje.comoEsta, style: texto.bodyMedium),
                Text(TextosHoje.registreSintomas, style: texto.bodySmall),
              ],
            ),
          ),
          const SizedBox(width: Espacos.s2),
          Semantics(
            label: TextosHoje.registrarSintomas,
            child: Container(
              width: 44,
              height: 44,
              decoration: const ShapeDecoration(
                color: Cores.card,
                shape: CircleBorder(
                  side: BorderSide(color: Cores.borderStrong),
                ),
              ),
              child: const Icon(Icons.add, color: Cores.primary),
            ),
          ),
        ],
      ),
    );
  }
}

/// Lembrete semanal de peso: o cartão inteiro abre Peso.
class CartaoLembretePeso extends StatelessWidget {
  const CartaoLembretePeso({super.key, required this.aoTocar});

  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) {
    final texto = Theme.of(context).textTheme;
    return CartaoTocavel(
      aoTocar: aoTocar,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(TextosHoje.pesoTitulo, style: texto.bodyMedium),
                Text(TextosHoje.pesoTexto, style: texto.bodySmall),
              ],
            ),
          ),
          const SizedBox(width: Espacos.s2),
          const ExcludeSemantics(
            child: Icon(Icons.chevron_right, color: Cores.inkMuted),
          ),
        ],
      ),
    );
  }
}

/// Aviso discreto (ícone e texto, sem cor de alerta) de que há registros
/// esperando conexão.
class AvisoSemConexao extends StatelessWidget {
  const AvisoSemConexao({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Container(
      padding: const EdgeInsets.symmetric(
        horizontal: Espacos.s3,
        vertical: Espacos.s2,
      ),
      decoration: BoxDecoration(
        color: Cores.card,
        border: Border.all(color: Cores.border),
        borderRadius: BorderRadius.circular(Raios.sm),
      ),
      child: Row(
        children: [
          const ExcludeSemantics(
            child: Icon(Icons.cloud_off_outlined, color: Cores.inkMuted),
          ),
          const SizedBox(width: Espacos.s2),
          Expanded(
            child: Text(
              TextosHoje.semConexao,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ],
      ),
    ),
  );
}
