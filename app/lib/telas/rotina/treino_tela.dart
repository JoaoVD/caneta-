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
import '../comum/botoes.dart';
import '../comum/cartao.dart';
import 'componentes_rotina.dart';

class TreinoTela extends ConsumerWidget {
  const TreinoTela({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hoje = soData(ref.watch(relogioProvider)());
    return Scaffold(
      appBar: AppBar(title: const Text('Treino')),
      bottomNavigationBar: const BarraNavegacao(indiceAtual: 3),
      body: SafeArea(
        child: EstadoRotina(
          semana: chaveDia(inicioSemana(hoje)),
          conteudo: (rotina) => _FichaTreino(rotina: rotina, hoje: hoje),
        ),
      ),
    );
  }
}

class _FichaTreino extends StatelessWidget {
  const _FichaTreino({required this.rotina, required this.hoje});

  final RotinaSemanal rotina;
  final DateTime hoje;

  @override
  Widget build(BuildContext context) {
    final perfil = PreferenciasTreino.fromJson(rotina.preferencias)!;
    final dia = chaveDia(hoje);
    final atual = rotina.treino(dia);
    final treino =
        atual ??
        rotina.treinos
            .where((t) => (t['dia'] as String).compareTo(dia) > 0)
            .firstOrNull ??
        rotina.treinos.firstOrNull;
    final exercicios = linhasRotina(treino?['exercicios']);
    final registro = rotina.registroTreino(dia)?['resultado'];
    final texto = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.all(Espacos.s4),
      children: [
        Text(
          '${perfil.local.rotulo} · ${perfil.nivel.rotulo} · ${perfil.diasPorSemana}x por semana',
        ),
        Text(
          treino?['titulo'] as String? ?? 'Ficha da semana',
          style: texto.headlineSmall,
        ),
        if (atual == null)
          Text(
            treino == null
                ? 'Nenhuma ficha disponível.'
                : 'Treino previsto para ${formatarDataPorExtenso(DateTime.parse(treino['dia'] as String))}',
          ),
        const SizedBox(height: Espacos.s3),
        Wrap(
          spacing: Espacos.s2,
          runSpacing: Espacos.s2,
          children: [
            _Indicador('Duração', '${perfil.duracaoMin} min'),
            _Indicador(
              'Semana',
              '${rotina.treinosFeitos} de ${perfil.diasPorSemana}',
            ),
            _Indicador(
              'Últimos 28 dias',
              rotina.aderencia == null ? '—' : '${rotina.aderencia}%',
            ),
          ],
        ),
        const SizedBox(height: Espacos.s4),
        if (exercicios.isEmpty)
          AtualizarSugestoes(
            semana: chaveDia(inicioSemana(hoje)),
            mensagem: 'Ainda não há exercícios revisados compatíveis com suas preferências.',
          )
        else
          CartaoCaneta(
            child: Column(
              children: [
                for (final (i, exercicio) in exercicios.indexed) ...[
                  if (i > 0) const Divider(),
                  _Exercicio(dados: exercicio),
                ],
              ],
            ),
          ),
        if (rotina.progressao && exercicios.isNotEmpty) ...[
          const SizedBox(height: Espacos.s3),
          const CartaoCaneta(
            cor: Cores.primaryTint,
            child: Text(
              'Você manteve a rotina nas últimas quatro semanas. Converse com seu profissional antes de ajustar o treino.',
            ),
          ),
        ],
        if (atual != null && exercicios.isNotEmpty) ...[
          const SizedBox(height: Espacos.s4),
          if (registro != null)
            Text(switch (registro) {
              'feito' => 'Treino feito',
              'parcial' => 'Treino parcial',
              _ => 'Treino não feito',
            }),
          BotaoAcao(
            texto: registro == null ? 'Começar treino' : 'Editar registro',
            onPressed: () => showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              showDragHandle: true,
              builder: (context) => _Sessao(hoje: hoje, exercicios: exercicios),
            ),
          ),
        ],
      ],
    );
  }
}

class _Indicador extends StatelessWidget {
  const _Indicador(this.rotulo, this.valor);
  final String rotulo;
  final String valor;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(Espacos.s3),
    decoration: BoxDecoration(
      color: Cores.card,
      border: Border.all(color: Cores.border),
      borderRadius: BorderRadius.circular(Raios.md),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(rotulo, style: Theme.of(context).textTheme.bodySmall),
        Text(valor, style: Theme.of(context).textTheme.titleMedium),
      ],
    ),
  );
}

class _Exercicio extends StatelessWidget {
  const _Exercicio({required this.dados});
  final JsonRotina dados;

  @override
  Widget build(BuildContext context) {
    final ilustracao = Uri.tryParse(dados['ilustracao_url'] as String? ?? '');
    final temImagem =
        ilustracao?.scheme == 'https' && ilustracao!.host.isNotEmpty;
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      leading: const Icon(Icons.fitness_center, color: Cores.primary),
      title: Text(dados['nome'] as String),
      subtitle: Text(
        '${dados['series']} × ${dados['repeticoes']} · descanso ${dados['descanso_s']} s',
      ),
      expandedCrossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (temImagem)
          Image.network(
            ilustracao.toString(),
            fit: BoxFit.contain,
            semanticLabel: 'Ilustração de ${dados['nome']}',
            errorBuilder: (_, _, _) => const Text('Ilustração indisponível'),
          ),
        Text(dados['descricao'] as String),
        if (dados['alternativa'] != null)
          Text('Alternativa: ${dados['alternativa']}'),
        const SizedBox(height: Espacos.s3),
      ],
    );
  }
}

class _Sessao extends ConsumerStatefulWidget {
  const _Sessao({required this.hoje, required this.exercicios});
  final DateTime hoje;
  final List<JsonRotina> exercicios;

  @override
  ConsumerState<_Sessao> createState() => _SessaoState();
}

class _SessaoState extends ConsumerState<_Sessao> {
  final _marcados = <String>{};
  bool _salvando = false;

  Future<void> _salvar(String resultado) async {
    setState(() => _salvando = true);
    try {
      await ref.read(registrosRotinaProvider).treino(widget.hoje, resultado);
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (mounted) {
        setState(() => _salvando = false);
        mensagemRegistro(context);
      }
    }
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: FractionallySizedBox(
      heightFactor: 0.82,
      child: ListView(
        padding: const EdgeInsets.all(Espacos.s4),
        children: [
          Text('Seu treino', style: Theme.of(context).textTheme.headlineSmall),
          Text(
            '${_marcados.length} de ${widget.exercicios.length} exercícios marcados',
          ),
          for (final e in widget.exercicios)
            CheckboxListTile(
              title: Text(e['nome'] as String),
              subtitle: Text('${e['series']} × ${e['repeticoes']}'),
              value: _marcados.contains(e['codigo']),
              onChanged: _salvando
                  ? null
                  : (valor) => setState(() {
                      final codigo = e['codigo'] as String;
                      if (valor == true) {
                        _marcados.add(codigo);
                      } else {
                        _marcados.remove(codigo);
                      }
                    }),
            ),
          const Divider(),
          for (final (resultado, rotulo) in const [
            ('feito', 'Marcar como feito'),
            ('parcial', 'Marcar como parcial'),
            ('nao_feito', 'Marcar como não feito'),
          ])
            OutlinedButton(
              onPressed: _salvando ? null : () => _salvar(resultado),
              child: Text(rotulo),
            ),
        ],
      ),
    ),
  );
}
