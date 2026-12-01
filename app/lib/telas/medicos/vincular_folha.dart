import 'package:caneta_plus/dados/repositorios/vinculos_repositorio.dart';
import 'package:caneta_plus/telas/comum/botoes.dart';
import 'package:caneta_plus/telas/conta/campos_conta.dart';
import 'package:caneta_plus/telas/medicos/campos_vinculo.dart';
import 'package:caneta_plus/telas/medicos/textos_medicos.dart';
import 'package:caneta_plus/tema/tokens.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Abre a folha "Vincular médico". Devolve null se não vinculou; senão, se
/// a lista foi atualizada depois do vínculo (false: ficou a guardada).
Future<bool?> abrirVincularFolha(BuildContext context) =>
    showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Cores.card,
      builder: (_) => const VincularFolha(),
    );

/// Código do médico, consentimento de compartilhamento e "Vincular".
/// Erros aparecem na folha, que continua aberta.
class VincularFolha extends ConsumerStatefulWidget {
  const VincularFolha({super.key});

  @override
  ConsumerState<VincularFolha> createState() => _VincularFolhaState();
}

class _VincularFolhaState extends ConsumerState<VincularFolha> {
  final _form = GlobalKey<FormState>();
  final _codigo = TextEditingController();
  bool _enviando = false;
  String? _erro;

  @override
  void dispose() {
    _codigo.dispose();
    super.dispose();
  }

  Future<void> _vincular() async {
    if (_enviando || !_form.currentState!.validate()) return;
    setState(() {
      _enviando = true;
      _erro = null;
    });
    try {
      final atualizada = await ref
          .read(vinculosRepositorioProvider)
          .vincular(_codigo.text);
      if (mounted) Navigator.of(context).pop(atualizada);
    } catch (e) {
      final mensagem = e is ErroVinculo
          ? e.mensagem
          : const ErroVinculo.generico().mensagem;
      if (mounted) setState(() => _erro = mensagem);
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
        padding: const EdgeInsets.all(Espacos.s4),
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        TextosMedicos.folhaTitulo,
                        style: texto.titleLarge,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    tooltip: TextosMedicos.fechar,
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: Espacos.s4),
              CampoCodigoMedico(controlador: _codigo),
              const CampoConsentimentoMedico(),
              const SizedBox(height: Espacos.s4),
              if (_erro != null) ...[
                MensagemConta(_erro!),
                const SizedBox(height: Espacos.s4),
              ],
              BotaoPrincipal(
                texto: TextosMedicos.vincular,
                onPressed: _enviando ? null : _vincular,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
