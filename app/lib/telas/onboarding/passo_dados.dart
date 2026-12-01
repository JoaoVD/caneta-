import 'package:caneta_plus/dados/providers.dart';
import 'package:caneta_plus/dominio/onboarding.dart';
import 'package:caneta_plus/dominio/peso.dart';
import 'package:caneta_plus/telas/onboarding/componentes_onboarding.dart';
import 'package:caneta_plus/telas/onboarding/onboarding_controlador.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

String _numero(double? v) => v == null
    ? ''
    : v.toString().replaceAll(RegExp(r'\.0$'), '').replaceAll('.', ',');

/// Campo opcional: vazio passa; preenchido precisa ser válido.
String? _opcional(String? v, String? Function(String) validar) =>
    (v ?? '').trim().isEmpty ? null : validar(v!);

/// Passo 2: dados básicos (`pacientes` + primeiro peso).
class PassoDados extends ConsumerStatefulWidget {
  const PassoDados({super.key, this.inicial});

  final DadosBasicos? inicial;

  @override
  ConsumerState<PassoDados> createState() => _PassoDadosState();
}

class _PassoDadosState extends ConsumerState<PassoDados> with EnvioPasso {
  final _form = GlobalKey<FormState>();
  late final _nascimento = TextEditingController(
    text: widget.inicial == null
        ? ''
        : escreverData(widget.inicial!.nascimento),
  );
  late final _altura = TextEditingController(
    text: _numero(widget.inicial?.alturaCm),
  );
  late final _peso = TextEditingController(
    text: _numero(widget.inicial?.pesoAtualKg),
  );
  late final _partida = TextEditingController(
    text: _numero(widget.inicial?.pesoPartidaKg),
  );
  late final _cintura = TextEditingController(
    text: _numero(widget.inicial?.cinturaCm),
  );
  late Sexo? _sexo = widget.inicial?.sexo;

  @override
  void dispose() {
    for (final c in [_nascimento, _altura, _peso, _partida, _cintura]) {
      c.dispose();
    }
    super.dispose();
  }

  void _continuar() {
    if (!_form.currentState!.validate()) return;
    final dados = DadosBasicos(
      sexo: _sexo!,
      nascimento: lerData(_nascimento.text)!,
      alturaCm: lerNumero(_altura.text)!,
      pesoAtualKg: lerPeso(_peso.text)!,
      pesoPartidaKg: lerPeso(_partida.text),
      cinturaCm: lerCintura(_cintura.text),
    );
    enviar(() => ref.read(onboardingProvider.notifier).salvarDados(dados));
  }

  @override
  Widget build(BuildContext context) {
    final hoje = ref.watch(relogioProvider)();
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const CabecalhoPasso(
            titulo: 'Sobre você',
            subtitulo:
                'Com isso o app ajusta metas de água e acompanha sua '
                'evolução.',
          ),
          CampoEscolha<Sexo>(
            rotulo: 'Sexo',
            opcoes: {for (final s in Sexo.values) s: s.rotulo},
            initialValue: _sexo,
            aoMudar: (s) => _sexo = s,
          ),
          CampoOnboarding(
            rotulo: 'Data de nascimento',
            controlador: _nascimento,
            teclado: TextInputType.datetime,
            dica: 'DD/MM/AAAA',
            validador: (v) => validarNascimento(lerData(v ?? ''), hoje),
          ),
          CampoOnboarding(
            rotulo: 'Altura (cm)',
            controlador: _altura,
            teclado: const TextInputType.numberWithOptions(decimal: true),
            validador: (v) => validarAltura(lerNumero(v ?? '')),
          ),
          CampoOnboarding(
            rotulo: 'Peso atual (kg)',
            controlador: _peso,
            teclado: const TextInputType.numberWithOptions(decimal: true),
            validador: (v) => validarPeso(v ?? ''),
          ),
          CampoOnboarding(
            rotulo: 'Peso quando começou o tratamento (kg, opcional)',
            controlador: _partida,
            teclado: const TextInputType.numberWithOptions(decimal: true),
            validador: (v) => _opcional(v, validarPeso),
          ),
          CampoOnboarding(
            rotulo: 'Cintura (cm, opcional)',
            controlador: _cintura,
            teclado: const TextInputType.numberWithOptions(decimal: true),
            validador: (v) => _opcional(v, validarCintura),
          ),
          rodape(aoTocar: _continuar),
        ],
      ),
    );
  }
}
