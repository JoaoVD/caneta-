import 'package:caneta_plus/dominio/onboarding.dart';
import 'package:caneta_plus/telas/onboarding/componentes_onboarding.dart';
import 'package:caneta_plus/telas/onboarding/onboarding_controlador.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Passo 4: preferências de alimentação (guardadas no aparelho; vão ao
/// servidor junto com o treino, no passo 5).
class PassoAlimentacao extends ConsumerStatefulWidget {
  const PassoAlimentacao({super.key, this.inicial});

  final PreferenciasAlimentacao? inicial;

  @override
  ConsumerState<PassoAlimentacao> createState() => _PassoAlimentacaoState();
}

class _PassoAlimentacaoState extends ConsumerState<PassoAlimentacao>
    with EnvioPasso {
  final _form = GlobalKey<FormState>();
  late PadraoAlimentar? _padrao = widget.inicial?.padrao;
  late Orcamento? _orcamento = widget.inicial?.orcamento;
  late int? _refeicoes = widget.inicial?.refeicoesPorDia;
  late Set<String> _restricoes = {
    ...?widget.inicial?.restricoes.where(restricoesFixas.containsKey),
  };
  late final _alergias = TextEditingController(
    text: [
      for (final r in widget.inicial?.restricoes ?? const <String>[])
        if (r.startsWith(prefixoAlergia)) r.substring(prefixoAlergia.length),
    ].join(', '),
  );

  @override
  void dispose() {
    _alergias.dispose();
    super.dispose();
  }

  void _continuar() {
    if (!_form.currentState!.validate()) return;
    final alergias = _alergias.text
        .split(',')
        .map((a) => a.trim())
        .where((a) => a.isNotEmpty)
        .map((a) => '$prefixoAlergia$a');
    final a = PreferenciasAlimentacao(
      padrao: _padrao!,
      restricoes: [..._restricoes, ...alergias],
      orcamento: _orcamento!,
      refeicoesPorDia: _refeicoes!,
    );
    enviar(() => ref.read(onboardingProvider.notifier).salvarAlimentacao(a));
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const CabecalhoPasso(
            titulo: 'Sua alimentação',
            subtitulo: 'Para montar um plano com o que você come no dia a dia.',
          ),
          CampoEscolha<PadraoAlimentar>(
            rotulo: 'Como você come?',
            opcoes: {for (final p in PadraoAlimentar.values) p: p.rotulo},
            initialValue: _padrao,
            aoMudar: (p) => _padrao = p,
          ),
          CampoMultiplo(
            rotulo: 'Restrições (opcional)',
            opcoes: restricoesFixas,
            selecionados: _restricoes,
            aoMudar: (r) => setState(() => _restricoes = r),
          ),
          CampoOnboarding(
            rotulo: 'Alergias (opcional, separe por vírgula)',
            controlador: _alergias,
          ),
          CampoEscolha<Orcamento>(
            rotulo: 'Orçamento',
            opcoes: {for (final o in Orcamento.values) o: o.rotulo},
            initialValue: _orcamento,
            aoMudar: (o) => _orcamento = o,
          ),
          CampoEscolha<int>(
            rotulo: 'Refeições por dia',
            opcoes: const {3: '3', 4: '4', 5: '5', 6: '6'},
            initialValue: _refeicoes,
            aoMudar: (r) => _refeicoes = r,
          ),
          rodape(aoTocar: _continuar),
        ],
      ),
    );
  }
}
