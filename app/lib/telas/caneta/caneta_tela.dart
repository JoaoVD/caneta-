import 'package:caneta_plus/dados/local/banco.dart';
import 'package:caneta_plus/dados/providers.dart';
import 'package:caneta_plus/dados/repositorios/registros_repositorio.dart';
import 'package:caneta_plus/dados/repositorios/tratamento_repositorio.dart';
import 'package:caneta_plus/dominio/adesao.dart';
import 'package:caneta_plus/dominio/formatos.dart';
import 'package:caneta_plus/dominio/modelos.dart';
import 'package:caneta_plus/dominio/proxima_aplicacao.dart';
import 'package:caneta_plus/dominio/rodizio.dart';
import 'package:caneta_plus/telas/caneta/caneta_componentes.dart';
import 'package:caneta_plus/telas/caneta/registrar_aplicacao_folha.dart';
import 'package:caneta_plus/telas/comum/botoes.dart';
import 'package:caneta_plus/telas/comum/cartao.dart';
import 'package:caneta_plus/tema/tokens.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Textos da tela aprovada "Caneta" (`design/telas/Caneta.dc.html`).
abstract final class TextosCaneta {
  static const titulo = 'Minha caneta';
  static const hoje = 'Hoje';
  static const proxima = 'PRÓXIMA APLICAÇÃO';
  static const adesao = 'ADESÃO';
  static const registrar = 'Registrar aplicação';
  static const rodizio = 'RODÍZIO DO LOCAL';
  static const toque = 'toque para escolher';
  static const alternar = 'Alternar o local ajuda a evitar irritação na pele.';
  static const historico = 'HISTÓRICO';
  static const mudouDose =
      'Mudou a dose? Atualize em Perfil › Tratamento conforme a nova receita.';

  // Fora da tela aprovada (estados sem dado).
  static const semHistorico = 'Nenhuma aplicação registrada ainda.';
  static const semTratamento =
      'Seu tratamento ainda não foi carregado neste aparelho. Conecte-se à '
      'internet e abra o app de novo.';
}

class CanetaTela extends ConsumerWidget {
  const CanetaTela({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tratamento = ref.watch(tratamentoAtivoProvider);
    final aplicacoes = ref.watch(aplicacoesProvider);
    final Widget corpo;
    if (!tratamento.hasValue || !aplicacoes.hasValue) {
      corpo = const Center(
        child: CircularProgressIndicator(semanticsLabel: 'Carregando'),
      );
    } else if (tratamento.value == null) {
      corpo = Padding(
        padding: const EdgeInsets.all(Espacos.s4),
        child: Text(
          TextosCaneta.semTratamento,
          style: Theme.of(context).textTheme.bodyLarge,
        ),
      );
    } else {
      corpo = _Conteudo(
        t: tratamento.value!,
        aplicacoes: aplicacoes.value!,
        agora: ref.watch(relogioProvider)(),
      );
    }
    return Scaffold(body: SafeArea(child: corpo));
  }
}

class _Conteudo extends StatelessWidget {
  const _Conteudo({
    required this.t,
    required this.aplicacoes,
    required this.agora,
  });

  final Tratamento t;

  /// Mais recente primeiro.
  final List<Aplicacao> aplicacoes;
  final DateTime agora;

  @override
  Widget build(BuildContext context) {
    final texto = Theme.of(context).textTheme;
    final ultima = aplicacoes.firstOrNull;
    final sugerido = proximoLocal([for (final a in aplicacoes) a.local]);
    void registrar([LocalAplicacao? local]) => abrirRegistroAplicacao(
      context,
      tratamento: t,
      sugerido: sugerido,
      local: local,
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        Espacos.s4,
        Espacos.s6,
        Espacos.s4,
        Espacos.s6,
      ),
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${t.medicamento} · ${t.doseTexto} · '
                    '${rotuloFrequencia(t.frequencia)}',
                    style: texto.bodySmall,
                  ),
                  Semantics(
                    header: true,
                    child: Text(
                      TextosCaneta.titulo,
                      style: texto.headlineSmall,
                    ),
                  ),
                ],
              ),
            ),
            TextButton(
              onPressed: () => context.go('/hoje'),
              style: TextButton.styleFrom(
                minimumSize: const Size(44, 44),
                foregroundColor: Cores.primary,
                textStyle: texto.bodyMedium,
              ),
              child: const Text(TextosCaneta.hoje),
            ),
          ],
        ),
        const SizedBox(height: Espacos.s3),
        _CartaoProxima(
          proxima: proximaAplicacao(
            t,
            agora: agora,
            ultimaAplicacao: ultima?.aplicadaEm,
          ),
          adesao: calcularAdesao(t, [
            for (final a in aplicacoes) a.aplicadaEm,
          ], agora: agora),
          aoRegistrar: registrar,
        ),
        const SizedBox(height: Espacos.s3),
        CartaoCaneta(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.end,
                spacing: Espacos.s2,
                children: [
                  const Sobretitulo(TextosCaneta.rodizio),
                  Text(TextosCaneta.toque, style: texto.bodySmall),
                ],
              ),
              const SizedBox(height: Espacos.s3),
              GradeRodizio(
                sugerido: sugerido,
                ultimo: ultima?.local,
                aoEscolher: registrar,
              ),
              const SizedBox(height: Espacos.s3),
              Text(TextosCaneta.alternar, style: texto.bodySmall),
            ],
          ),
        ),
        const SizedBox(height: Espacos.s3),
        CartaoCaneta(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Padding(
                padding: EdgeInsets.only(bottom: Espacos.s2),
                child: Sobretitulo(TextosCaneta.historico),
              ),
              if (aplicacoes.isEmpty)
                Text(TextosCaneta.semHistorico, style: texto.bodySmall),
              for (final a in aplicacoes) LinhaHistorico(aplicacao: a, t: t),
            ],
          ),
        ),
        const SizedBox(height: Espacos.s3),
        Text(TextosCaneta.mudouDose, style: texto.bodySmall),
      ],
    );
  }
}

class _CartaoProxima extends StatelessWidget {
  const _CartaoProxima({
    required this.proxima,
    required this.adesao,
    required this.aoRegistrar,
  });

  final DateTime proxima;
  final Adesao adesao;
  final VoidCallback aoRegistrar;

  @override
  Widget build(BuildContext context) {
    final valor = Theme.of(context).textTheme.titleMedium
        ?.copyWith(color: Cores.card);
    Widget bloco(String rotulo, String texto, CrossAxisAlignment a) =>
        MergeSemantics(
          child: Column(
            crossAxisAlignment: a,
            children: [
              Sobretitulo(rotulo, cor: Cores.primaryTint),
              const SizedBox(height: Espacos.s1),
              Text(texto, style: valor),
            ],
          ),
        );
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: bloco(
                  TextosCaneta.proxima,
                  formatarDiaHora(proxima),
                  CrossAxisAlignment.start,
                ),
              ),
              const SizedBox(width: Espacos.s2),
              bloco(TextosCaneta.adesao, adesao.texto, CrossAxisAlignment.end),
            ],
          ),
          const SizedBox(height: Espacos.s4),
          BotaoAcao(texto: TextosCaneta.registrar, onPressed: aoRegistrar),
        ],
      ),
    );
  }
}
