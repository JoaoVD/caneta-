import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../dados/providers.dart';
import '../../dados/repositorios/relatorios_repositorio.dart';
import '../../dominio/datas.dart';
import '../../dominio/formatos.dart';
import '../../dominio/rotina.dart';
import '../../tema/tokens.dart';
import '../comum/cartao.dart';

class RelatoriosTela extends ConsumerStatefulWidget {
  const RelatoriosTela({super.key});

  @override
  ConsumerState<RelatoriosTela> createState() => _RelatoriosTelaState();
}

class _RelatoriosTelaState extends ConsumerState<RelatoriosTela> {
  bool _mensal = true;
  DateTime? _periodo;

  @override
  Widget build(BuildContext context) {
    final hoje = soData(ref.watch(relogioProvider)());
    final dia = _periodo ?? hoje;
    final pedido = (
      mensal: _mensal,
      periodo: chaveDia(_mensal ? DateTime(dia.year, dia.month) : dia),
    );
    final relatorio = ref.watch(relatorioProvider(pedido));

    return Scaffold(
      appBar: AppBar(title: const Text('Relatórios')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(Espacos.s4),
          children: [
            Wrap(
              spacing: Espacos.s2,
              children: [
                ChoiceChip(
                  label: const Text('Diário'),
                  selected: !_mensal,
                  onSelected: (_) => setState(() {
                    _mensal = false;
                    _periodo = hoje;
                  }),
                ),
                ChoiceChip(
                  label: const Text('Mensal'),
                  selected: _mensal,
                  onSelected: (_) => setState(() {
                    _mensal = true;
                    _periodo = hoje;
                  }),
                ),
              ],
            ),
            OutlinedButton.icon(
              onPressed: () async {
                final novaData = await showDatePicker(
                  context: context,
                  initialDate: dia,
                  firstDate: DateTime(1900),
                  lastDate: hoje,
                  helpText: _mensal
                      ? 'Escolha uma data no mês'
                      : 'Escolha o dia',
                );
                if (novaData != null && mounted) {
                  setState(() => _periodo = novaData);
                }
              },
              icon: const Icon(Icons.calendar_today_outlined),
              label: Text(
                _mensal
                    ? '${dia.month.toString().padLeft(2, '0')}/${dia.year}'
                    : formatarDataPorExtenso(dia),
              ),
            ),
            const SizedBox(height: Espacos.s4),
            relatorio.when(
              loading: () => const Center(
                child: CircularProgressIndicator(semanticsLabel: 'Carregando'),
              ),
              error: (_, _) => TextButton(
                onPressed: () => ref.invalidate(relatorioProvider(pedido)),
                child: const Text('Não foi possível carregar. Tentar de novo'),
              ),
              data: (r) => r == null
                  ? const CartaoCaneta(
                      child: Text(
                        'Os relatórios fazem parte do Caneta+ Premium.',
                      ),
                    )
                  : _Relatorio(dados: r, mensal: _mensal),
            ),
          ],
        ),
      ),
    );
  }
}

class _Relatorio extends StatelessWidget {
  const _Relatorio({required this.dados, required this.mensal});
  final JsonRotina dados;
  final bool mensal;

  String _medida(Object? valor, String unidade) =>
      valor == null ? '—' : '${valor.toString().replaceAll('.', ',')} $unidade';

  @override
  Widget build(BuildContext context) {
    final habitos = dados['habitos'] as JsonRotina?;
    final proteina = habitos?['proteina'] as JsonRotina?;
    final treinos = habitos?['treinos'] as JsonRotina?;
    final aplicacoes = dados['aplicacoes'] as JsonRotina?;
    final peso = dados['peso'];
    final resumoPeso = mensal ? peso as JsonRotina? : null;
    final agua = dados['agua'] as JsonRotina?;
    final semanas = linhasRotina(dados['sintomas_por_semana']);
    final dia = dados['sintomas'] as JsonRotina?;
    final observacoes = mensal
        ? (dados['observacoes'] as List? ?? []).cast<String>()
        : [if (dia?['nota'] case final String nota) nota];
    final secoes = <(String, List<String>)>[
      (
        'Aplicações',
        [
          if (mensal) ...[
            '${aplicacoes?['registradas']} de ${aplicacoes?['previstas']} previstas',
            if (aplicacoes?['adesao_pct'] case final num adesao)
              'Adesão: $adesao%',
          ] else if (dados['aplicacao'] == true)
            'Aplicação registrada'
          else
            'Nenhuma aplicação registrada',
        ],
      ),
      (
        'Peso',
        [
          if (mensal) ...[
            'Primeiro registro: ${_medida(resumoPeso?['inicio'], 'kg')}',
            'Último registro: ${_medida(resumoPeso?['fim'], 'kg')}',
          ] else
            _medida(peso, 'kg'),
        ],
      ),
      (
        'Água',
        [
          _medida(mensal ? (agua?['media_ml']) : dados['agua_ml'], 'ml'),
          if (mensal)
            'Dias na meta: ${agua?['dias_na_meta']} de ${agua?['dias_no_mes']}',
        ],
      ),
      (
        'Sintomas',
        [
          for (final s in mensal ? semanas : [?dia])
            [
              if (s['semana_inicio'] case final String inicio)
                formatarDiaMes(DateTime.parse(inicio)),
              for (final e in _sintomas.entries)
                if (s[e.key] case final int n) '${e.value} $n/3',
            ].join(' · '),
        ]..removeWhere((texto) => texto.isEmpty),
      ),
      if (proteina != null)
        (
          'Proteína',
          [
            _medida(proteina['media_g'], 'g'),
            if (mensal)
              'Dias na meta: ${proteina['dias_na_meta']} de ${proteina['dias_com_meta']} com meta informada',
          ],
        ),
      if (treinos != null)
        (
          'Treinos',
          ['Feitos: ${treinos['feitos']} · Parciais: ${treinos['parciais']} · Não feitos: ${treinos['nao_feitos']}'],
        ),
      ('Observações', observacoes),
    ];

    return Column(
      children: [
        for (final (titulo, linhas) in secoes) ...[
          CartaoCaneta(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(titulo, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: Espacos.s1),
                for (final linha
                    in linhas.isEmpty ? ['Sem registros.'] : linhas)
                  Text(linha),
              ],
            ),
          ),
          const SizedBox(height: Espacos.s3),
        ],
      ],
    );
  }
}

const _sintomas = {
  'nausea': 'Náusea',
  'vomito': 'Vômito',
  'intestino_preso': 'Intestino preso',
  'azia': 'Azia',
  'cansaco': 'Cansaço',
  'tontura': 'Tontura',
  'falta_apetite': 'Falta de apetite',
  'diarreia': 'Diarreia',
};
