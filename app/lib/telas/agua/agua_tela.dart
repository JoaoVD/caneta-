import 'dart:developer' as dev;

import 'package:caneta_plus/dados/providers.dart';
import 'package:caneta_plus/dados/repositorios/conta_repositorio.dart';
import 'package:caneta_plus/dados/repositorios/conteudo_repositorio.dart';
import 'package:caneta_plus/dados/repositorios/registros_repositorio.dart';
import 'package:caneta_plus/dominio/formatos.dart';
import 'package:caneta_plus/dominio/meta_agua.dart';
import 'package:caneta_plus/telas/agua/meta_agua_dialogo.dart';
import 'package:caneta_plus/telas/comum/botoes.dart';
import 'package:caneta_plus/telas/comum/cartao.dart';
import 'package:caneta_plus/tema/tokens.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Textos da tela Água (sem tela aprovada; em revisão).
abstract final class TextosAgua {
  static const titulo = 'Água';
  static const hoje = 'Hoje';
  static const progresso = 'Água de hoje';
  static const sugeridaPeso = 'Sugerida pelo seu peso mais recente.';
  static const sugeridaSemPeso = 'Sugerida até você registrar seu peso.';
  static const ajustadaPorVoce = 'Meta ajustada por você.';
  static const dica =
      'Se o seu médico orientou outra quantidade de líquidos por dia, '
      'ajuste a meta.';
  static const ajustar = 'Ajustar meta';
  static const usarSugerida = 'Usar meta sugerida';
  static const desfazer = 'Desfazer';
  static const desfeito = 'Registro desfeito.';
  static const erroRegistrar = 'Não foi possível registrar. Tente de novo.';
  static const tituloMeta = 'Meta de água';
  static const diminuir = 'Diminuir 250 ml';
  static const aumentar = 'Aumentar 250 ml';
  static const limites = 'Entre 500 e 6.000 ml.';
  static const cancelar = 'Cancelar';
  static const salvarMeta = 'Salvar';

  /// "950 de 2.500 ml".
  static String total(int ml, int meta) =>
      '${formatarMilhar(ml)} de ${formatarMl(meta)}';
  static String sugerida(int ml) => 'Sugerida: ${formatarMl(ml)}';
  static String registrado(int ml) => '${formatarMl(ml)} registrados.';
  static String adicionar(int ml) => 'Adicionar ${formatarMl(ml)}';
  static String botao(int ml) => '+${formatarMl(ml)}';
}

const _quantidades = [200, 250, 500];

/// Por quanto tempo o último toque pode ser desfeito (sem leitor de tela).
const _prazoDesfazer = Duration(seconds: 5);

class AguaTela extends ConsumerStatefulWidget {
  const AguaTela({super.key});

  @override
  ConsumerState<AguaTela> createState() => _AguaTelaState();
}

class _AguaTelaState extends ConsumerState<AguaTela> {
  /// Último toque, o único que pode ser desfeito.
  _Desfazer? _ultimo;

  RegistrosRepositorio get _repo => ref.read(registrosRepositorioProvider);

  Future<void> _adicionar(int ml) async {
    // Tudo o que o desfazer usa é capturado antes da espera: ele continua
    // funcionando depois de voltar da tela (a barra fica no app).
    final repo = _repo;
    final mensageiro = ScaffoldMessenger.of(context);
    final leitorDeTela = MediaQuery.accessibleNavigationOf(context);
    final String id;
    try {
      id = await repo.registrarAgua(em: ref.read(relogioProvider)(), ml: ml);
    } catch (e) {
      dev.log('Água não registrada: ${e.runtimeType}', name: 'caneta');
      mensageiro
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text(TextosAgua.erroRegistrar)));
      return;
    }
    _ultimo?.valido = false;
    final desfazer = _Desfazer(id, repo, mensageiro);
    _ultimo = desfazer;
    mensageiro.hideCurrentSnackBar();
    mensageiro
        .showSnackBar(
          SnackBar(
            content: Text(TextosAgua.registrado(ml)),
            duration: _prazoDesfazer,
            // Com leitor de tela a barra não some por tempo: só com o
            // próximo toque, ao ser dispensada ou com o desfazer.
            persist: leitorDeTela,
            action: SnackBarAction(
              label: TextosAgua.desfazer,
              onPressed: desfazer.executar,
            ),
          ),
        )
        .closed
        .then((motivo) {
          // A ação também fecha a barra; ela já foi tratada em executar.
          if (motivo != SnackBarClosedReason.action) desfazer.valido = false;
        });
  }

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
    final pesos = ref.watch(pesosProvider);
    final agua = ref.watch(aguaProvider);
    final ajustada = ref.watch(metaAguaAjustadaProvider);
    final parametros =
        ref.watch(parametrosProvider).value ?? parametrosEmbutidos;
    final carregou = pesos.hasValue && agua.hasValue && ajustada.hasValue;
    return Scaffold(
      appBar: AppBar(title: const Text(TextosAgua.titulo)),
      body: SafeArea(
        child: !carregou
            ? const Center(
                child: CircularProgressIndicator(semanticsLabel: 'Carregando'),
              )
            : _conteudo(
                meta: calcularMetaAgua(
                  pesoKg: pesos.value!.firstOrNull?.pesoKg,
                  parametros: parametros,
                  ajustadaMl: ajustada.value,
                ),
                total: totalAguaDoDia([
                  for (final a in agua.value!) (em: a.registradoEm, ml: a.ml),
                ], ref.watch(relogioProvider)()),
              ),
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

/// Desfazer de um toque: vale enquanto a barra dele estiver na tela e ele
/// for o último. Não depende da tela (que pode já ter sido fechada).
class _Desfazer {
  _Desfazer(this.id, this._repo, this._mensageiro);

  final String id;
  final RegistrosRepositorio _repo;
  final ScaffoldMessengerState _mensageiro;
  var valido = true;

  Future<void> executar() async {
    if (!valido) return;
    valido = false;
    var texto = TextosAgua.desfeito;
    try {
      await _repo.desfazerAgua(id);
    } catch (e) {
      dev.log('Água não desfeita: ${e.runtimeType}', name: 'caneta');
      texto = TextosAgua.erroRegistrar;
    }
    if (!_mensageiro.mounted) return;
    _mensageiro
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(texto)));
  }
}
