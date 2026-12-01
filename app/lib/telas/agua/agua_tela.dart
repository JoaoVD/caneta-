import 'package:caneta_plus/dados/repositorios/conta_repositorio.dart';
import 'package:caneta_plus/dados/repositorios/registros_repositorio.dart';
import 'package:caneta_plus/dominio/meta_agua.dart';
import 'package:caneta_plus/telas/agua/adicionar_agua.dart';
import 'package:caneta_plus/telas/agua/meta_agua_dialogo.dart';
import 'package:caneta_plus/telas/agua/textos_agua.dart';
import 'package:caneta_plus/telas/comum/botoes.dart';
import 'package:caneta_plus/telas/comum/cartao.dart';
import 'package:caneta_plus/tema/tokens.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

export 'package:caneta_plus/telas/agua/textos_agua.dart';

const _quantidades = [200, 250, 500];

class AguaTela extends ConsumerStatefulWidget {
  const AguaTela({super.key});

  @override
  ConsumerState<AguaTela> createState() => _AguaTelaState();
}

class _AguaTelaState extends ConsumerState<AguaTela> {
  RegistrosRepositorio get _repo => ref.read(registrosRepositorioProvider);

  Future<void> _adicionar(int ml) => adicionarAgua(context, ref, ml);

  Future<void> _ajustar(int atual) async {
    final paciente = ref.read(pacienteIdAtualProvider);
    final ml = await perguntarMetaAgua(context, atual);
    if (ml == null || paciente == null) return;
    await _repo.ajustarMetaAgua(ml, paciente: paciente);
  }

  Future<void> _usarSugerida() async {
    final paciente = ref.read(pacienteIdAtualProvider);
    if (paciente == null) return;
    await _repo.usarMetaSugerida(paciente: paciente);
  }

  @override
  Widget build(BuildContext context) {
    final resumo = resumoAguaDeHoje(ref);
    return Scaffold(
      appBar: AppBar(title: const Text(TextosAgua.titulo)),
      body: SafeArea(
        child: resumo == null
            ? const Center(
                child: CircularProgressIndicator(semanticsLabel: 'Carregando'),
              )
            : _conteudo(meta: resumo.meta, total: resumo.total),
      ),
    );
  }

  Widget _conteudo({required MetaAgua meta, required int total}) {
    final texto = Theme.of(context).textTheme;
    final mudo = texto.bodySmall?.copyWith(color: Cores.inkMuted);
    return ListView(
      padding: const EdgeInsets.all(Espacos.s4),
      children: [
        CartaoCaneta(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(TextosAgua.hoje, style: texto.titleMedium),
              ),
              const SizedBox(height: Espacos.s1),
              Text(
                TextosAgua.total(total, meta.ml),
                style: texto.headlineSmall,
              ),
              const SizedBox(height: Espacos.s2),
              ClipRRect(
                borderRadius: BorderRadius.circular(Raios.pill),
                child: LinearProgressIndicator(
                  value: (total / meta.ml).clamp(0, 1).toDouble(),
                  minHeight: 10,
                  color: Cores.primary,
                  backgroundColor: Cores.primaryTint,
                  semanticsLabel: TextosAgua.progresso,
                ),
              ),
              if (total >= meta.ml) ...[
                const SizedBox(height: Espacos.s2),
                const Text(TextosAgua.metaAtingida),
              ],
              const SizedBox(height: Espacos.s4),
              Wrap(
                spacing: Espacos.s2,
                runSpacing: Espacos.s2,
                children: [
                  for (final ml in _quantidades)
                    _BotaoAgua(ml: ml, aoTocar: () => _adicionar(ml)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: Espacos.s4),
        CartaoCaneta(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                meta.ajustada
                    ? TextosAgua.ajustadaPorVoce
                    : meta.semPeso
                    ? TextosAgua.sugeridaSemPeso
                    : TextosAgua.sugeridaPeso,
                style: texto.bodyMedium,
              ),
              if (meta.ajustada)
                Text(TextosAgua.sugerida(meta.sugerida), style: mudo),
              const SizedBox(height: Espacos.s1),
              Text(TextosAgua.dica, style: mudo),
              const SizedBox(height: Espacos.s3),
              BotaoSecundario(
                texto: TextosAgua.ajustar,
                onPressed: () => _ajustar(meta.ml),
              ),
              if (meta.ajustada) ...[
                const SizedBox(height: Espacos.s2),
                TextButton(
                  onPressed: _usarSugerida,
                  style: TextButton.styleFrom(
                    minimumSize: const Size(44, 44),
                    foregroundColor: Cores.primaryStrong,
                  ),
                  child: const Text(
                    TextosAgua.usarSugerida,
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// "+250 ml", 52 pt de altura; leitores de tela ouvem "Adicionar 250 ml".
class _BotaoAgua extends StatelessWidget {
  const _BotaoAgua({required this.ml, required this.aoTocar});

  final int ml;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) => Semantics(
    label: TextosAgua.adicionar(ml),
    button: true,
    onTap: aoTocar,
    excludeSemantics: true,
    child: FilledButton(
      onPressed: aoTocar,
      style: FilledButton.styleFrom(
        backgroundColor: Cores.primaryTint,
        foregroundColor: Cores.primaryStrong,
        minimumSize: const Size(96, 52),
        side: const BorderSide(color: Cores.borderStrong),
        shape: const StadiumBorder(),
      ),
      child: Text(
        TextosAgua.botao(ml),
        style: Theme.of(context).textTheme.bodyMedium
            ?.copyWith(color: Cores.primaryStrong),
      ),
    ),
  );
}
