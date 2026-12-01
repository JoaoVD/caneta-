import 'package:caneta_plus/dados/providers.dart';
import 'package:caneta_plus/dominio/onboarding.dart';
import 'package:caneta_plus/telas/onboarding/componentes_onboarding.dart';
import 'package:caneta_plus/telas/onboarding/onboarding_controlador.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Passo 5: preferências de treino; envia `preferencias` completas.
/// A faixa 60+ vem da idade e é confirmada pelo paciente.
class PassoTreino extends ConsumerStatefulWidget {
  const PassoTreino({super.key, this.inicial, this.nascimento});

  final PreferenciasTreino? inicial;
  final DateTime? nascimento;

  @override
  ConsumerState<PassoTreino> createState() => _PassoTreinoState();
}

class _PassoTreinoState extends ConsumerState<PassoTreino> with EnvioPasso {
  final _form = GlobalKey<FormState>();
  late LocalTreino? _local = widget.inicial?.local;
  late NivelTreino? _nivel = widget.inicial?.nivel == NivelTreino.sessentaMais
      ? null
      : widget.inicial?.nivel;
  late bool _sessentaMais =
      widget.inicial == null ||
      widget.inicial!.nivel == NivelTreino.sessentaMais;
  late int? _dias = widget.inicial?.diasPorSemana;
  late int? _duracao = widget.inicial?.duracaoMin;
  late Set<String> _limitacoes = {...?widget.inicial?.limitacoes};

  bool get _temSessentaMais {
    final n = widget.nascimento;
    return n != null && idade(n, ref.read(relogioProvider)()) >= 60;
  }

  void _continuar() {
    if (!_form.currentState!.validate()) return;
    final usar60 = _temSessentaMais && _sessentaMais;
    final t = PreferenciasTreino(
      local: _local!,
      nivel: usar60 ? NivelTreino.sessentaMais : _nivel!,
      diasPorSemana: _dias!,
      duracaoMin: _duracao!,
      limitacoes: [..._limitacoes],
    );
    enviar(() => ref.read(onboardingProvider.notifier).salvarTreino(t));
  }

  @override
  Widget build(BuildContext context) {
    final mostrar60 = _temSessentaMais;
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const CabecalhoPasso(
            titulo: 'Seu treino',
            subtitulo:
                'Treinar preserva sua força durante o tratamento. '
                'Escolha o que cabe na sua rotina.',
          ),
          CampoEscolha<LocalTreino>(
            rotulo: 'Onde você vai treinar?',
            opcoes: {for (final l in LocalTreino.values) l: l.rotulo},
            initialValue: _local,
            aoMudar: (l) => _local = l,
          ),
          if (mostrar60)
            CheckboxListTile(
              value: _sessentaMais,
              onChanged: (v) => setState(() => _sessentaMais = v ?? false),
              controlAffinity: ListTileControlAffinity.leading,
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Quero treinos pensados para quem tem 60 anos ou mais',
              ),
            ),
          if (!(mostrar60 && _sessentaMais))
            CampoEscolha<NivelTreino>(
              rotulo: 'Seu nível',
              opcoes: const {
                NivelTreino.iniciante: 'Iniciante',
                NivelTreino.intermediario: 'Intermediário',
              },
              initialValue: _nivel,
              aoMudar: (n) => _nivel = n,
            ),
          CampoEscolha<int>(
            rotulo: 'Dias por semana',
            opcoes: const {2: '2', 3: '3', 4: '4'},
            initialValue: _dias,
            aoMudar: (d) => _dias = d,
          ),
          CampoEscolha<int>(
            rotulo: 'Duração',
            opcoes: const {20: '20 min', 30: '30 min', 45: '45 min'},
            initialValue: _duracao,
            aoMudar: (d) => _duracao = d,
          ),
          CampoMultiplo(
            rotulo: 'Alguma limitação? (opcional)',
            opcoes: limitacoesTreino,
            selecionados: _limitacoes,
            aoMudar: (l) => setState(() => _limitacoes = l),
          ),
          rodape(aoTocar: _continuar),
        ],
      ),
    );
  }
}
