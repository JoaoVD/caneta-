import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../dados/providers.dart';
import '../../dados/repositorios/rotina_repositorio.dart';
import '../../dominio/datas.dart';
import '../../dominio/formatos.dart';
import '../../dominio/onboarding.dart';
import '../../dominio/rotina.dart';
import '../../tema/tokens.dart';
import '../comum/barra_navegacao.dart';
import '../comum/cartao.dart';
import 'componentes_rotina.dart';
import 'refeicao_acoes.dart';

class AlimentacaoTela extends ConsumerStatefulWidget {
  const AlimentacaoTela({super.key, this.sugerirNausea = false});
  final bool sugerirNausea;

  @override
  ConsumerState<AlimentacaoTela> createState() => _AlimentacaoTelaState();
}

class _AlimentacaoTelaState extends ConsumerState<AlimentacaoTela> {
  DateTime? _dia;
  bool _salvando = false;

  Future<void> _modoNausea(DateTime dia, bool ativar) async {
    setState(() => _salvando = true);
    try {
      await ref.read(registrosRotinaProvider).modoNausea(dia, ativar);
    } catch (_) {
      if (mounted) mensagemRegistro(context);
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hoje = soData(ref.watch(relogioProvider)());
    final inicio = inicioSemana(hoje);
    final chaveSemana = chaveDia(inicio);
    final dia = _dia != null && inicioSemana(_dia!) == inicio ? _dia! : hoje;
    final codigoDia = chaveDia(dia);
    final hojeSelecionado = mesmoDia(hoje, dia);

    return Scaffold(
      appBar: AppBar(title: const Text('Alimentação')),
      bottomNavigationBar: const BarraNavegacao(indiceAtual: 2),
      body: SafeArea(
        child: EstadoRotina(
          semana: chaveSemana,
          conteudo: (rotina) {
            final prefs = PreferenciasAlimentacao.fromJson(
              rotina.preferencias,
            )!;
            final modoNausea = rotina.modoNausea(codigoDia);
            final refeicoes = rotina.refeicoes(codigoDia);
            final dias = List.generate(
              7,
              (i) => DateTime(inicio.year, inicio.month, inicio.day + i),
            );
            return ListView(
              padding: const EdgeInsets.fromLTRB(
                Espacos.s4,
                0,
                Espacos.s4,
                Espacos.s4,
              ),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Plano da semana · ${prefs.padrao.rotulo.toLowerCase()} · ${prefs.orcamento.rotulo.toLowerCase()}',
                      ),
                    ),
                    IconButton(
                      tooltip: 'Lista de compras',
                      onPressed: () => _abrirCompras(rotina),
                      icon: const Icon(Icons.shopping_cart_outlined),
                    ),
                  ],
                ),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Wrap(
                    spacing: Espacos.s1,
                    children: [
                      for (final d in dias)
                        ChoiceChip(
                          label: Text(
                            '${const ['seg', 'ter', 'qua', 'qui', 'sex', 'sáb', 'dom'][d.weekday - 1]} ${d.day}',
                          ),
                          selected: mesmoDia(d, dia),
                          onSelected: (_) => setState(() => _dia = d),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: Espacos.s3),
                CartaoCaneta(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ProgressoProteina(
                        total: rotina.proteina(codigoDia),
                        meta: rotina.meta,
                      ),
                      if (hojeSelecionado) ...[
                        const SizedBox(height: Espacos.s2),
                        if (widget.sugerirNausea && !modoNausea)
                          const Text('Quer ver as opções leves para hoje?'),
                        OutlinedButton(
                          onPressed: _salvando
                              ? null
                              : () => _modoNausea(dia, !modoNausea),
                          child: Text(
                            modoNausea ? 'Voltar ao cardápio' : 'Modo náusea',
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (rotina.restricaoDesconhecida ||
                    refeicoes.every(
                      (r) => rotina.receita(codigoDia, r) == null,
                    ))
                  AtualizarSugestoes(
                    semana: chaveSemana,
                    mensagem: rotina.restricaoDesconhecida
                        ? 'Uma das suas restrições ainda não está coberta no catálogo.'
                        : 'Ainda não há receitas revisadas compatíveis para este dia. Você pode registrar suas próprias refeições.',
                  ),
                for (final refeicao in refeicoes) ...[
                  const SizedBox(height: Espacos.s3),
                  CartaoRefeicao(
                    rotina: rotina,
                    dia: dia,
                    refeicao: refeicao,
                    podeRegistrar: !dia.isAfter(hoje),
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }

  Future<void> _abrirCompras(RotinaSemanal rotina) => showModalBottomSheet(
    context: context,
    showDragHandle: true,
    builder: (context) {
      final itens = rotina.listaDeCompras;
      return SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(Espacos.s4),
          children: [
            Text(
              'Lista de compras',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            if (itens.isEmpty)
              const Text('Ainda não há ingredientes para esta semana.'),
            for (final item in itens) ListTile(title: Text(item)),
          ],
        ),
      );
    },
  );
}

class CartaoRefeicao extends StatelessWidget {
  const CartaoRefeicao({
    super.key,
    required this.rotina,
    required this.dia,
    required this.refeicao,
    required this.podeRegistrar,
  });

  final RotinaSemanal rotina;
  final DateTime dia;
  final JsonRotina refeicao;
  final bool podeRegistrar;

  @override
  Widget build(BuildContext context) {
    final momento = MomentoRefeicao.doCodigo(refeicao['momento'] as String);
    final codigoDia = chaveDia(dia);
    final receita = rotina.receita(codigoDia, refeicao);
    final registro = rotina.registroRefeicao(codigoDia, momento.codigo);
    return CartaoCaneta(
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Icon(
          registro == null ? Icons.radio_button_unchecked : Icons.check_circle,
          color: Cores.primary,
        ),
        title: Text(momento.rotulo),
        subtitle: Text(
          [
            if (registro != null)
              switch (registro['resultado']) {
                'outra' => 'Outra refeição registrada',
                'pulada' => 'Refeição pulada',
                _ =>
                  rotina.receitas
                          .where((r) => r.codigo == registro['receita_codigo'])
                          .firstOrNull
                          ?.nome ??
                      'Refeição registrada',
              }
            else
              receita?.nome ?? 'Sem sugestão compatível',
            if (podeRegistrar) formatarDiaMes(dia),
          ].join(' · '),
        ),
        trailing: registro != null
            ? Text('${registro['proteina_g']} g')
            : receita == null
            ? null
            : Text('${receita.proteina} g'),
        onTap: () => abrirRefeicao(
          context,
          rotina,
          dia,
          momento,
          receita,
          podeRegistrar,
        ),
      ),
    );
  }
}
