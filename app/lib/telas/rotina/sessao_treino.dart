import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../dados/repositorios/rotina_repositorio.dart';
import '../../dominio/rotina.dart';
import '../../dominio/series_treino.dart';
import '../../tema/tokens.dart';
import '../comum/cartao.dart';
import 'componentes_rotina.dart';

class SessaoTreino extends ConsumerStatefulWidget {
  const SessaoTreino({
    super.key,
    required this.dia,
    required this.sugestoes,
    required this.realizadas,
  });

  final DateTime dia;
  final List<JsonRotina> sugestoes;
  final List<SerieRealizada> realizadas;

  @override
  ConsumerState<SessaoTreino> createState() => _SessaoTreinoState();
}

class _SessaoTreinoState extends ConsumerState<SessaoTreino> {
  final _formulario = GlobalKey<FormState>();
  late final List<_ExercicioSessao> _exercicios;
  bool _salvando = false;

  @override
  void initState() {
    super.initState();
    final exercicios = <String, _ExercicioSessao>{
      for (final e in widget.sugestoes)
        e['codigo'] as String: _ExercicioSessao(
          e['codigo'] as String,
          e['nome'] as String,
          e['series'] as int,
          e['repeticoes'] as String,
        ),
    };
    for (final serie in widget.realizadas) {
      exercicios
          .putIfAbsent(
            serie.exercicio,
            () => _ExercicioSessao(serie.exercicio, serie.nome, 0, null),
          )
          .preencher(serie);
    }
    _exercicios = exercicios.values.toList();
  }

  Future<void> _salvar(String resultado) async {
    if (_salvando || !_formulario.currentState!.validate()) return;
    final series = _exercicios.expand((e) => e.realizadas).toList();
    if (series.isNotEmpty && resultado == 'nao_feito') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Você registrou séries. Salve como feito ou parcial, ou remova as séries registradas.',
          ),
        ),
      );
      return;
    }
    setState(() => _salvando = true);
    try {
      await ref
          .read(registrosRotinaProvider)
          .treino(widget.dia, resultado, series: series);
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
    child: Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: FractionallySizedBox(
        heightFactor: 0.9,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(Espacos.s4),
          child: Form(
            key: _formulario,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Registrar treino',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: Espacos.s2),
                const Text(
                  'Anote o que você fez em cada série. Se treinou sem carga, deixe o peso em branco.',
                ),
                for (final exercicio in _exercicios) ...[
                  const SizedBox(height: Espacos.s3),
                  _cartaoExercicio(exercicio),
                ],
                const SizedBox(height: Espacos.s4),
                FilledButton(
                  onPressed: _salvando ? null : () => _salvar('feito'),
                  child: Text(_salvando ? 'Salvando…' : 'Salvar como feito'),
                ),
                OutlinedButton(
                  onPressed: _salvando ? null : () => _salvar('parcial'),
                  child: const Text('Salvar como parcial'),
                ),
                TextButton(
                  onPressed: _salvando ? null : () => _salvar('nao_feito'),
                  child: const Text('Marcar como não feito'),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Widget _cartaoExercicio(_ExercicioSessao exercicio) => CartaoCaneta(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(exercicio.nome, style: Theme.of(context).textTheme.titleMedium),
        if (exercicio.repeticoes case final sugestao?)
          Text('Sugestão · ${exercicio.quantidade} × $sugestao'),
        for (final (indice, serie) in exercicio.series.indexed) ...[
          const Divider(),
          _CamposSerie(
            key: ObjectKey(serie),
            numero: indice + 1,
            serie: serie,
            salvando: _salvando,
            remover: () => setState(() => exercicio.series.removeAt(indice)),
          ),
        ],
        TextButton.icon(
          onPressed:
              _salvando || exercicio.series.length >= maxSeriesPorExercicio
              ? null
              : () => setState(() => exercicio.series.add(_SerieEditavel())),
          icon: const Icon(Icons.add),
          label: const Text('Adicionar série'),
        ),
      ],
    ),
  );
}

class _CamposSerie extends StatelessWidget {
  const _CamposSerie({
    super.key,
    required this.numero,
    required this.serie,
    required this.salvando,
    required this.remover,
  });

  final int numero;
  final _SerieEditavel serie;
  final bool salvando;
  final VoidCallback remover;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Row(
        children: [
          Expanded(child: Text('Série $numero')),
          IconButton(
            tooltip: 'Remover série $numero',
            onPressed: salvando ? null : remover,
            icon: const Icon(Icons.remove_circle_outline),
          ),
        ],
      ),
      LayoutBuilder(
        builder: (context, limites) {
          final empilhar =
              limites.maxWidth < 260 ||
              MediaQuery.textScalerOf(context).scale(16) > 24;
          final campos = [
            TextFormField(
              initialValue: serie.carga,
              enabled: !salvando,
              decoration: const InputDecoration(labelText: 'Carga (kg)'),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              onChanged: (valor) => serie.carga = valor,
              validator: (valor) {
                final carga = valor?.trim() ?? '';
                return carga.isEmpty || lerCargaTreino(carga) != null
                    ? null
                    : 'Informe uma carga válida.';
              },
            ),
            TextFormField(
              initialValue: serie.repeticoes,
              enabled: !salvando,
              decoration: const InputDecoration(labelText: 'Repetições'),
              keyboardType: TextInputType.number,
              onChanged: (valor) => serie.repeticoes = valor,
              validator: (valor) {
                final repeticoes = valor?.trim() ?? '';
                if (repeticoes.isEmpty && serie.carga.trim().isEmpty) {
                  return null;
                }
                return lerRepeticoesTreino(repeticoes) == null
                    ? 'Informe de 1 a 999.'
                    : null;
              },
            ),
          ];
          if (empilhar) {
            return Column(
              children: [
                campos[0],
                const SizedBox(height: Espacos.s2),
                campos[1],
              ],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: campos[0]),
              const SizedBox(width: Espacos.s2),
              Expanded(child: campos[1]),
            ],
          );
        },
      ),
    ],
  );
}

class _ExercicioSessao {
  _ExercicioSessao(this.codigo, this.nome, this.quantidade, this.repeticoes)
    : series = List.generate(
        quantidade.clamp(0, maxSeriesPorExercicio),
        (_) => _SerieEditavel(),
      );

  final String codigo;
  final String nome;
  final int quantidade;
  final String? repeticoes;
  final List<_SerieEditavel> series;

  void preencher(SerieRealizada serie) {
    while (series.length < serie.numero) {
      series.add(_SerieEditavel());
    }
    series[serie.numero - 1] = _SerieEditavel(
      carga:
          serie.cargaKg
              ?.toString()
              .replaceFirst(RegExp(r'\.0$'), '')
              .replaceFirst('.', ',') ??
          '',
      repeticoes: serie.repeticoes.toString(),
    );
  }

  Iterable<SerieRealizada> get realizadas sync* {
    for (final (indice, serie) in series.indexed) {
      final repeticoes = lerRepeticoesTreino(serie.repeticoes);
      if (repeticoes != null) {
        yield SerieRealizada(
          exercicio: codigo,
          nome: nome,
          numero: indice + 1,
          repeticoes: repeticoes,
          cargaKg: lerCargaTreino(serie.carga),
        );
      }
    }
  }
}

class _SerieEditavel {
  _SerieEditavel({this.carga = '', this.repeticoes = ''});

  String carga;
  String repeticoes;
}
