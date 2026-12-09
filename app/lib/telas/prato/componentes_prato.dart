import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../dados/repositorios/prato_repositorio.dart';
import '../../dominio/prato.dart';
import '../../tema/tokens.dart';
import '../comum/botoes.dart';
import '../comum/cartao.dart';
import 'textos_prato.dart';

/// Item do prato com os gramas ajustáveis de 10 em 10.
class LinhaItemPrato extends StatelessWidget {
  const LinhaItemPrato({
    super.key,
    required this.item,
    required this.aoMenos,
    required this.aoMais,
  });

  final ItemPrato item;
  final VoidCallback aoMenos;
  final VoidCallback aoMais;

  @override
  Widget build(BuildContext context) {
    final texto = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Espacos.s1),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        alignment: WrapAlignment.spaceBetween,
        spacing: Espacos.s2,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(item.nome, style: texto.titleSmall),
              Text(
                TextosPrato.gramas(item.proteina),
                style: texto.bodySmall?.copyWith(color: Cores.primaryStrong),
              ),
              if (!item.daTaco)
                Text(TextosPrato.estimativa, style: texto.bodySmall),
            ],
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: TextosPrato.menos(item.nome),
                onPressed: item.gramas == 0 ? null : aoMenos,
                icon: const Icon(Icons.remove),
              ),
              Text(TextosPrato.gramas(item.gramas)),
              IconButton(
                tooltip: TextosPrato.mais(item.nome),
                onPressed: aoMais,
                icon: const Icon(Icons.add),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class AnalisandoPrato extends StatelessWidget {
  const AnalisandoPrato({super.key});

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.all(Espacos.s6),
    child: Column(
      children: [
        CircularProgressIndicator(semanticsLabel: TextosPrato.analisando),
        SizedBox(height: Espacos.s3),
        Text(TextosPrato.analisando),
      ],
    ),
  );
}

class ProblemaPrato extends StatelessWidget {
  const ProblemaPrato({
    super.key,
    this.motivo,
    this.aoTentar,
    this.semComida = false,
  });

  final MotivoErroPrato? motivo;
  final VoidCallback? aoTentar;
  final bool semComida;

  @override
  Widget build(BuildContext context) {
    final podeTentar =
        motivo == MotivoErroPrato.modelo || motivo == MotivoErroPrato.conexao;
    return CartaoCaneta(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            semComida ? TextosPrato.semComida : TextosPrato.erro(motivo!),
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          const SizedBox(height: Espacos.s3),
          if (motivo == MotivoErroPrato.limite) ...[
            BotaoPrincipal(
              texto: TextosPrato.verPremium,
              onPressed: () => context.push('/assinatura'),
            ),
            const SizedBox(height: Espacos.s2),
          ],
          if (podeTentar) ...[
            BotaoPrincipal(texto: TextosPrato.tentar, onPressed: aoTentar),
            const SizedBox(height: Espacos.s2),
          ],
          BotaoSecundario(
            texto: TextosPrato.voltar,
            onPressed: () => context.pop(),
          ),
        ],
      ),
    );
  }
}

/// Pedido de consentimento para enviar a foto, antes da primeira análise.
class ConsentimentoFoto extends StatelessWidget {
  const ConsentimentoFoto({
    super.key,
    required this.aoAceitar,
    required this.enviando,
  });

  final VoidCallback aoAceitar;
  final bool enviando;

  @override
  Widget build(BuildContext context) => CartaoCaneta(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          TextosPrato.consentimentoTitulo,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: Espacos.s2),
        const Text(TextosPrato.consentimentoTexto),
        const SizedBox(height: Espacos.s3),
        BotaoPrincipal(
          texto: TextosPrato.consentimentoAceitar,
          onPressed: enviando ? null : aoAceitar,
        ),
        const SizedBox(height: Espacos.s2),
        BotaoSecundario(
          texto: TextosPrato.voltar,
          onPressed: () => context.pop(),
        ),
      ],
    ),
  );
}
