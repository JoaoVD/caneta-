import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../dados/repositorios/rotina_repositorio.dart';
import '../../dominio/rotina.dart';
import '../../tema/tokens.dart';
import 'componentes_rotina.dart';

const _outrasRefeicoes = [('Registrar sem estimativa', 0)];

Future<void> abrirRefeicao(
  BuildContext context,
  RotinaSemanal rotina,
  DateTime dia,
  MomentoRefeicao momento,
  Receita? receita,
  bool podeRegistrar,
) => showModalBottomSheet(
  context: context,
  showDragHandle: true,
  isScrollControlled: true,
  builder: (context) => _RefeicaoFolha(
    rotina: rotina,
    dia: dia,
    momento: momento,
    receita: receita,
    podeRegistrar: podeRegistrar,
  ),
);

class _RefeicaoFolha extends ConsumerStatefulWidget {
  const _RefeicaoFolha({
    required this.rotina,
    required this.dia,
    required this.momento,
    required this.receita,
    required this.podeRegistrar,
  });

  final RotinaSemanal rotina;
  final DateTime dia;
  final MomentoRefeicao momento;
  final Receita? receita;
  final bool podeRegistrar;

  @override
  ConsumerState<_RefeicaoFolha> createState() => _RefeicaoFolhaState();
}

class _RefeicaoFolhaState extends ConsumerState<_RefeicaoFolha> {
  bool _salvando = false;
  final _gramas = TextEditingController();
  bool _outra = false;
  String? _erro;

  @override
  void dispose() {
    _gramas.dispose();
    super.dispose();
  }

  Future<void> _executar(Future<void> Function(RegistrosRotina) acao) async {
    setState(() => _salvando = true);
    try {
      await acao(ref.read(registrosRotinaProvider));
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (mounted) {
        setState(() => _salvando = false);
        mensagemRegistro(context);
      }
    }
  }

  Future<void> _registrar(String resultado, {int proteina = 0}) => _executar(
    (repo) => repo.refeicao(
      widget.dia,
      widget.momento,
      resultado,
      receita: resultado == 'sugerida' ? widget.receita : null,
      proteina: proteina,
      meta: widget.rotina.meta,
    ),
  );

  Future<void> _trocar() async {
    final leve = widget.rotina.modoNausea(chaveDia(widget.dia));
    final atual = widget.receita;
    final opcoes =
        widget.rotina.receitas
            .where(
              (r) =>
                  r.servePara(widget.momento) &&
                  (!leve || r.leve) &&
                  r.codigo != atual?.codigo,
            )
            .toList()
          ..sort(
            (a, b) => ((a.proteina - (atual?.proteina ?? 0)).abs()).compareTo(
              (b.proteina - (atual?.proteina ?? 0)).abs(),
            ),
          );
    final nova = await showDialog<Receita>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Trocar refeição'),
        children: [
          if (opcoes.isEmpty)
            const Padding(
              padding: EdgeInsets.all(Espacos.s4),
              child: Text('Nenhuma alternativa compatível disponível.'),
            ),
          for (final opcao in opcoes)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, opcao),
              child: Text('${opcao.nome} · ${opcao.proteina} g'),
            ),
        ],
      ),
    );
    if (nova != null && mounted) {
      await _executar(
        (repo) => repo.trocar(widget.dia, widget.momento, nova, leve),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final receita = widget.receita;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: FractionallySizedBox(
          heightFactor: 0.85,
          child: ListView(
            padding: const EdgeInsets.all(Espacos.s4),
            children: [
              Text(
                widget.momento.rotulo,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              if (receita != null) ...[
                Text(
                  receita.nome,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                Text(
                  '${receita.porcao} · ${receita.proteina} g de proteína · ${receita.minutos} min',
                ),
                const SizedBox(height: Espacos.s3),
                Text(receita.ingredientes.join(', ')),
                const SizedBox(height: Espacos.s2),
                Text(receita.preparo),
              ] else
                const Text('Sem sugestão compatível para esta refeição.'),
              const SizedBox(height: Espacos.s4),
              if (widget.podeRegistrar) ...[
                if (receita != null)
                  FilledButton(
                    onPressed: _salvando ? null : () => _registrar('sugerida'),
                    child: const Text('Comi o sugerido'),
                  ),
                OutlinedButton(
                  onPressed: _salvando
                      ? null
                      : () => setState(() => _outra = !_outra),
                  child: const Text('Comi outra coisa'),
                ),
                if (_outra) ...[
                  TextField(
                    controller: _gramas,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Proteína estimada (g)',
                      errorText: _erro,
                    ),
                  ),
                  FilledButton(
                    onPressed: _salvando
                        ? null
                        : () {
                            final g = int.tryParse(_gramas.text.trim());
                            if (g == null || g < 0 || g > 150) {
                              setState(
                                () => _erro = 'Informe um valor entre 0 e 150.',
                              );
                              return;
                            }
                            _registrar('outra', proteina: g);
                          },
                    child: const Text('Registrar estimativa'),
                  ),
                  for (final (rotulo, g) in _outrasRefeicoes)
                    TextButton(
                      onPressed: _salvando
                          ? null
                          : () => _registrar('outra', proteina: g),
                      child: Text(rotulo),
                    ),
                ],
                TextButton(
                  onPressed: _salvando ? null : () => _registrar('pulada'),
                  child: const Text('Pulei a refeição'),
                ),
              ],
              OutlinedButton(
                onPressed: _salvando ? null : _trocar,
                child: const Text('Trocar refeição'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
