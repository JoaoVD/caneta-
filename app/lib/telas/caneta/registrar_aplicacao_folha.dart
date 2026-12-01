import 'package:caneta_plus/dados/providers.dart';
import 'package:caneta_plus/dados/repositorios/registros_repositorio.dart';
import 'package:caneta_plus/dominio/formatos.dart';
import 'package:caneta_plus/dominio/modelos.dart';
import 'package:caneta_plus/dominio/onboarding.dart' show MsgOnboarding;
import 'package:caneta_plus/telas/comum/botoes.dart';
import 'package:caneta_plus/telas/conta/campos_conta.dart';
import 'package:caneta_plus/telas/onboarding/componentes_onboarding.dart';
import 'package:caneta_plus/telas/onboarding/passo_tratamento.dart'
    show TextosTratamento;
import 'package:caneta_plus/tema/tokens.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Abre a folha de registro. [local] já escolhido na grade, ou o sugerido.
Future<void> abrirRegistroAplicacao(
  BuildContext context, {
  required Tratamento tratamento,
  required LocalAplicacao sugerido,
  LocalAplicacao? local,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  backgroundColor: Cores.card,
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(Raios.lg)),
  ),
  builder: (_) => RegistrarAplicacaoFolha(
    tratamento: tratamento,
    sugerido: sugerido,
    local: local ?? sugerido,
  ),
);

/// Data e hora (padrão: agora), local (padrão: sugerido) e dose (padrão: o
/// texto da receita, editável só como texto; o app nunca sugere dose).
class RegistrarAplicacaoFolha extends ConsumerStatefulWidget {
  const RegistrarAplicacaoFolha({
    super.key,
    required this.tratamento,
    required this.sugerido,
    required this.local,
  });

  final Tratamento tratamento;
  final LocalAplicacao sugerido;
  final LocalAplicacao local;

  @override
  ConsumerState<RegistrarAplicacaoFolha> createState() => _FolhaState();
}

class _FolhaState extends ConsumerState<RegistrarAplicacaoFolha> {
  late DateTime _em = ref.read(relogioProvider)();
  late LocalAplicacao _local = widget.local;
  late final _dose = TextEditingController(text: widget.tratamento.doseTexto);
  final _form = GlobalKey<FormState>();
  bool _enviando = false;
  String? _erro;

  @override
  void dispose() {
    _dose.dispose();
    super.dispose();
  }

  Future<void> _escolherData() async {
    final agora = ref.read(relogioProvider)();
    final d = await showDatePicker(
      context: context,
      initialDate: _em,
      firstDate: DateTime(agora.year - 1),
      lastDate: agora,
    );
    if (d == null) return;
    setState(
      () => _em = DateTime(d.year, d.month, d.day, _em.hour, _em.minute),
    );
  }

  Future<void> _escolherHora() async {
    final h = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_em),
    );
    if (h == null) return;
    setState(
      () => _em = DateTime(_em.year, _em.month, _em.day, h.hour, h.minute),
    );
  }

  Future<void> _registrar() async {
    if (_enviando || !_form.currentState!.validate()) return;
    if (_em.isAfter(ref.read(relogioProvider)())) {
      setState(() => _erro = MsgOnboarding.dataFutura);
      return;
    }
    setState(() {
      _enviando = true;
      _erro = null;
    });
    try {
      await ref
          .read(registrosRepositorioProvider)
          .registrarAplicacao(em: _em, doseTexto: _dose.text, local: _local);
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (mounted) {
        setState(() => _erro = 'Não foi possível registrar. Tente de novo.');
      }
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final texto = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(Espacos.s6),
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text('Registrar aplicação', style: texto.titleMedium),
              ),
              const SizedBox(height: Espacos.s4),
              const RotuloCampo('Quando'),
              Wrap(
                spacing: Espacos.s2,
                runSpacing: Espacos.s2,
                children: [
                  _botaoQuando(
                    formatarRegistro(_em).split(' · ').first,
                    'Alterar data',
                    _escolherData,
                  ),
                  _botaoQuando(
                    formatarRegistro(_em).split(' · ').last,
                    'Alterar hora',
                    _escolherHora,
                  ),
                ],
              ),
              const SizedBox(height: Espacos.s4),
              CampoEscolha<LocalAplicacao>(
                key: const ValueKey('folha:local'),
                rotulo: 'Local',
                initialValue: _local,
                opcoes: {
                  for (final l in LocalAplicacao.values)
                    l: l == widget.sugerido
                        ? '${l.rotulo} · sugerido'
                        : l.rotulo,
                },
                aoMudar: (l) => setState(() => _local = l),
              ),
              CampoOnboarding(
                rotulo: 'Dose',
                controlador: _dose,
                aviso: TextosTratamento.avisoDose,
                validador: (v) =>
                    (v ?? '').trim().isEmpty ? MsgOnboarding.dose : null,
              ),
              if (_erro != null) ...[
                MensagemConta(_erro!),
                const SizedBox(height: Espacos.s4),
              ],
              BotaoAcao(
                texto: 'Registrar',
                onPressed: _enviando ? null : _registrar,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _botaoQuando(String valor, String rotulo, VoidCallback aoTocar) =>
      Semantics(
        label: '$rotulo: $valor',
        excludeSemantics: true,
        button: true,
        child: OutlinedButton(
          onPressed: aoTocar,
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(88, 48),
            foregroundColor: Cores.ink,
            side: const BorderSide(color: Cores.borderStrong),
          ),
          child: Text(valor),
        ),
      );
}
