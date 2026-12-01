import 'dart:developer' as dev;

import 'package:caneta_plus/dados/providers.dart';
import 'package:caneta_plus/dados/repositorios/registros_repositorio.dart';
import 'package:caneta_plus/dominio/datas.dart';
import 'package:caneta_plus/dominio/formatos.dart';
import 'package:caneta_plus/dominio/peso.dart';
import 'package:caneta_plus/telas/comum/botoes.dart';
import 'package:caneta_plus/telas/comum/cartao.dart';
import 'package:caneta_plus/telas/conta/campos_conta.dart';
import 'package:caneta_plus/telas/peso/grafico_peso.dart';
import 'package:caneta_plus/tema/tokens.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Textos da tela Peso (sem tela aprovada; em revisão). Tom neutro: sem
/// comemorar nem comentar a balança.
abstract final class TextosPeso {
  static const titulo = 'Peso';
  static const campoPeso = 'Peso (kg)';
  static const campoCintura = 'Cintura (cm, opcional)';
  static const alterarData = 'Alterar data';
  static const salvar = 'Salvar peso';
  static const erroPeso = 'Informe um peso entre 30 e 400 kg.';
  static const erroCintura = 'Informe uma cintura entre 40 e 250 cm.';
  static const salvo = 'Peso salvo.';
  static const erroSalvar = 'Não foi possível salvar. Tente de novo.';
  static const grafico = 'Últimas 12 semanas';
  static const semPesos = 'Nenhum peso registrado ainda.';
  static const umPorDia = 'Um registro por dia: salvar de novo substitui.';

  /// "Data: hoje" ou "Data: segunda, 30 de novembro".
  static String data(DateTime dia, DateTime hoje) =>
      'Data: ${mesmoDia(dia, hoje) ? 'hoje' : formatarDataPorExtenso(dia)}';
}

class PesoTela extends ConsumerStatefulWidget {
  const PesoTela({super.key});

  @override
  ConsumerState<PesoTela> createState() => _PesoTelaState();
}

class _PesoTelaState extends ConsumerState<PesoTela> {
  final _form = GlobalKey<FormState>();
  final _peso = TextEditingController();
  final _cintura = TextEditingController();
  late DateTime _dia = soData(ref.read(relogioProvider)());
  var _salvando = false;

  @override
  void dispose() {
    _peso.dispose();
    _cintura.dispose();
    super.dispose();
  }

  void _aviso(String texto) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(texto)));

  Future<void> _escolherData() async {
    final hoje = soData(ref.read(relogioProvider)());
    final escolhida = await showDatePicker(
      context: context,
      initialDate: _dia,
      firstDate: DateTime(hoje.year - 1, hoje.month, hoje.day),
      lastDate: hoje,
    );
    if (escolhida != null && mounted) setState(() => _dia = escolhida);
  }

  Future<void> _salvar() async {
    if (!_form.currentState!.validate()) return;
    final cintura = _cintura.text.trim();
    setState(() => _salvando = true);
    try {
      await ref
          .read(registrosRepositorioProvider)
          .registrarPeso(
            em: _dia,
            pesoKg: lerPeso(_peso.text)!,
            cinturaCm: cintura.isEmpty ? null : lerCintura(cintura),
          );
      if (!mounted) return;
      _peso.clear();
      _cintura.clear();
      FocusScope.of(context).unfocus();
      _aviso(TextosPeso.salvo);
    } catch (e) {
      dev.log('Peso não salvo: ${e.runtimeType}', name: 'caneta');
      if (mounted) _aviso(TextosPeso.erroSalvar);
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final texto = Theme.of(context).textTheme;
    final hoje = ref.watch(relogioProvider)();
    final pesos = ref.watch(pesosProvider).value ?? const [];
    final pontos = pesosDasUltimas12Semanas([
      for (final p in pesos) (dia: p.medidoEm, kg: p.pesoKg),
    ], hoje);
    return Scaffold(
      appBar: AppBar(title: const Text(TextosPeso.titulo)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(Espacos.s4),
          children: [
            CartaoCaneta(
              child: Form(
                key: _form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _Campo(
                      chave: 'peso',
                      controlador: _peso,
                      rotulo: TextosPeso.campoPeso,
                      validador: (v) =>
                          lerPeso(v ?? '') == null ? TextosPeso.erroPeso : null,
                    ),
                    const SizedBox(height: Espacos.s3),
                    _Campo(
                      chave: 'cintura',
                      controlador: _cintura,
                      rotulo: TextosPeso.campoCintura,
                      validador: (v) {
                        final t = (v ?? '').trim();
                        return t.isNotEmpty && lerCintura(t) == null
                            ? TextosPeso.erroCintura
                            : null;
                      },
                    ),
                    const SizedBox(height: Espacos.s3),
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: Espacos.s2,
                      children: [
                        Text(
                          TextosPeso.data(_dia, hoje),
                          style: texto.bodyMedium,
                        ),
                        TextButton(
                          onPressed: _escolherData,
                          style: TextButton.styleFrom(
                            minimumSize: const Size(44, 44),
                            foregroundColor: Cores.primaryStrong,
                          ),
                          child: const Text(TextosPeso.alterarData),
                        ),
                      ],
                    ),
                    Text(
                      TextosPeso.umPorDia,
                      style: texto.bodySmall?.copyWith(color: Cores.inkMuted),
                    ),
                    const SizedBox(height: Espacos.s4),
                    BotaoPrincipal(
                      texto: TextosPeso.salvar,
                      onPressed: _salvando ? null : _salvar,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: Espacos.s4),
            Semantics(
              header: true,
              child: Text(TextosPeso.grafico, style: texto.titleMedium),
            ),
            const SizedBox(height: Espacos.s2),
            CartaoCaneta(
              child: pontos.isEmpty
                  ? Text(TextosPeso.semPesos, style: texto.bodyMedium)
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        GraficoPeso(pontos: pontos),
                        const SizedBox(height: Espacos.s3),
                        const Divider(height: 1, color: Cores.border),
                        for (final p in pontos.reversed)
                          _LinhaPeso(
                            dia: p.dia,
                            kg: p.kg,
                            cinturaCm: pesos
                                .firstWhere((x) => x.medidoEm == p.dia)
                                .cinturaCm,
                          ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Campo extends StatelessWidget {
  const _Campo({
    required this.chave,
    required this.controlador,
    required this.rotulo,
    required this.validador,
  });

  final String chave;
  final TextEditingController controlador;
  final String rotulo;
  final FormFieldValidator<String> validador;

  @override
  Widget build(BuildContext context) => TextFormField(
    key: ValueKey(chave),
    controller: controlador,
    validator: validador,
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    errorBuilder: (context, erro) => MensagemConta(erro),
    decoration: InputDecoration(labelText: rotulo),
  );
}

/// "01/12 · 84,6 kg · cintura 92 cm".
class _LinhaPeso extends StatelessWidget {
  const _LinhaPeso({required this.dia, required this.kg, this.cinturaCm});

  final DateTime dia;
  final double kg;
  final double? cinturaCm;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: Espacos.s2),
    child: Text(
      [
        formatarDiaMes(dia),
        formatarKg(kg),
        if (cinturaCm != null) 'cintura ${formatarCm(cinturaCm!)}',
      ].join(' · '),
      style: Theme.of(context).textTheme.bodyMedium,
    ),
  );
}
