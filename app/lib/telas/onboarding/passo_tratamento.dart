import 'package:caneta_plus/dados/providers.dart';
import 'package:caneta_plus/dominio/modelos.dart';
import 'package:caneta_plus/dominio/onboarding.dart';
import 'package:caneta_plus/telas/onboarding/componentes_onboarding.dart';
import 'package:caneta_plus/telas/onboarding/onboarding_controlador.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Textos da tela aprovada "Seu tratamento" (`design/telas/Tratamento.dc.html`).
abstract final class TextosTratamento {
  static const titulo = 'Seu tratamento';
  static const subtitulo =
      'Usamos isso só para lembrar você das aplicações. Nada aqui muda sua '
      'prescrição.';
  static const medicamento = 'Qual medicamento você usa?';
  static const dose = 'Dose atual prescrita';
  static const avisoDose =
      'Copie da sua receita. O app nunca sugere nem altera doses.';
  static const frequencia = 'Frequência';
  static const semanal = 'Semanal';
  static const diaria = 'Diária';
  static const dia = 'Dia da aplicação';
  static const horario = 'Horário';
  static const inicio = 'Quando você começou?';
  static const continuar = 'Continuar';
}

const _outro = 'Outro';

/// Passo 3: tratamento. A dose é texto livre copiado da receita: sem valor
/// inicial, sugestão, lista ou cálculo. Também é o formulário de Perfil ›
/// Seu tratamento, com [aoSalvar] e [textoBotao] próprios.
class PassoTratamento extends ConsumerStatefulWidget {
  const PassoTratamento({
    super.key,
    this.inicial,
    this.aoSalvar,
    this.textoBotao = TextosTratamento.continuar,
  });

  final DadosTratamento? inicial;

  /// Grava o tratamento (padrão: o passo 3 do onboarding).
  final Future<void> Function(DadosTratamento t)? aoSalvar;
  final String textoBotao;

  @override
  ConsumerState<PassoTratamento> createState() => _PassoTratamentoState();
}

class _PassoTratamentoState extends ConsumerState<PassoTratamento>
    with EnvioPasso {
  final _form = GlobalKey<FormState>();
  late final DadosTratamento? _i = widget.inicial;
  late final bool _iniciouComOutro =
      _i != null && !medicamentos.contains(_i.medicamento);
  late String? _medicamento = _i == null
      ? null
      : (_iniciouComOutro ? _outro : _i.medicamento);
  late final _nomeOutro = TextEditingController(
    text: _iniciouComOutro ? _i!.medicamento : '',
  );
  late final _dose = TextEditingController(text: _i?.doseTexto ?? '');
  late Frequencia? _frequencia = _i?.frequencia;
  late int? _dia = _i?.diaSemana;
  late final _horario = TextEditingController(
    text: _i == null ? '' : escreverHorario(_i.horario),
  );
  late final _inicio = TextEditingController(
    text: _i == null ? '' : escreverData(_i.inicio),
  );

  @override
  void dispose() {
    for (final c in [_nomeOutro, _dose, _horario, _inicio]) {
      c.dispose();
    }
    super.dispose();
  }

  void _continuar() {
    if (!_form.currentState!.validate()) return;
    final semanal = _frequencia == Frequencia.semanal;
    final t = DadosTratamento(
      medicamento: _medicamento == _outro
          ? _nomeOutro.text.trim()
          : _medicamento!,
      doseTexto: _dose.text.trim(),
      frequencia: _frequencia!,
      diaSemana: semanal ? _dia : null,
      horario: lerHorario(_horario.text)!,
      inicio: lerData(_inicio.text)!,
    );
    final salvar =
        widget.aoSalvar ??
        ref.read(onboardingProvider.notifier).salvarTratamento;
    enviar(() => salvar(t));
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
            titulo: TextosTratamento.titulo,
            subtitulo: TextosTratamento.subtitulo,
          ),
          CampoEscolha<String>(
            rotulo: TextosTratamento.medicamento,
            opcoes: {for (final m in medicamentos) m: m},
            initialValue: _medicamento,
            aoMudar: (m) => setState(() => _medicamento = m),
          ),
          if (_medicamento == _outro)
            CampoOnboarding(
              rotulo: 'Nome do medicamento',
              controlador: _nomeOutro,
              validador: (v) => (v ?? '').trim().isEmpty
                  ? MsgOnboarding.nomeMedicamento
                  : null,
            ),
          CampoOnboarding(
            rotulo: TextosTratamento.dose,
            controlador: _dose,
            aviso: TextosTratamento.avisoDose,
            validador: (v) =>
                (v ?? '').trim().isEmpty ? MsgOnboarding.dose : null,
          ),
          CampoEscolha<Frequencia>(
            rotulo: TextosTratamento.frequencia,
            opcoes: const {
              Frequencia.semanal: TextosTratamento.semanal,
              Frequencia.diaria: TextosTratamento.diaria,
            },
            initialValue: _frequencia,
            aoMudar: (f) => setState(() => _frequencia = f),
          ),
          if (_frequencia == Frequencia.semanal)
            CampoEscolha<int>(
              rotulo: TextosTratamento.dia,
              opcoes: {
                for (var d = 0; d < diasDaSemana.length; d++)
                  d: diasDaSemana[d],
              },
              initialValue: _dia,
              mensagem: MsgOnboarding.dia,
              aoMudar: (d) => _dia = d,
            ),
          CampoOnboarding(
            rotulo: TextosTratamento.horario,
            controlador: _horario,
            teclado: TextInputType.datetime,
            dica: 'HH:MM',
            validador: (v) =>
                lerHorario(v ?? '') == null ? MsgOnboarding.horario : null,
          ),
          CampoOnboarding(
            rotulo: TextosTratamento.inicio,
            controlador: _inicio,
            teclado: TextInputType.datetime,
            dica: 'DD/MM/AAAA',
            validador: (v) => validarInicio(lerData(v ?? ''), hoje),
          ),
          rodape(texto: widget.textoBotao, aoTocar: _continuar),
        ],
      ),
    );
  }
}
