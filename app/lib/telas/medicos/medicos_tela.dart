import 'compartilhar_habitos.dart';

import 'package:caneta_plus/dados/providers.dart';
import 'package:caneta_plus/dados/repositorios/vinculos_repositorio.dart';
import 'package:caneta_plus/telas/comum/botoes.dart';
import 'package:caneta_plus/telas/comum/cartao.dart';
import 'package:caneta_plus/telas/conta/campos_conta.dart';
import 'package:caneta_plus/telas/medicos/textos_medicos.dart';
import 'package:caneta_plus/telas/medicos/vincular_folha.dart';
import 'package:caneta_plus/tema/tokens.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

export 'package:caneta_plus/telas/medicos/textos_medicos.dart';

/// Médicos vinculados com o próximo retorno; adicionar e desvincular.
/// Mostra a lista guardada no aparelho e a atualiza ao abrir.
class MedicosTela extends ConsumerStatefulWidget {
  const MedicosTela({super.key});

  @override
  ConsumerState<MedicosTela> createState() => _MedicosTelaState();
}

class _MedicosTelaState extends ConsumerState<MedicosTela> {
  bool _desatualizada = false;
  String? _erro;

  VinculosRepositorio get _repo => ref.read(vinculosRepositorioProvider);

  @override
  void initState() {
    super.initState();
    _atualizar();
  }

  Future<void> _atualizar() async {
    final ok = await _repo.atualizar();
    if (mounted) setState(() => _desatualizada = !ok);
  }

  void _avisar(String texto) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(texto)));

  Future<void> _adicionar() async {
    setState(() => _erro = null);
    final atualizada = await abrirVincularFolha(context);
    if (atualizada == null || !mounted) return;
    setState(() => _desatualizada = !atualizada);
    _avisar(TextosMedicos.vinculado);
  }

  Future<void> _desvincular(MedicoVinculado m) async {
    setState(() => _erro = null);
    final confirmou = await showDialog<bool>(
      context: context,
      builder: (contexto) => AlertDialog(
        title: Text(TextosMedicos.confirmarTitulo(m.nome)),
        content: const Text(TextosMedicos.confirmarCorpo),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(contexto).pop(false),
            style: TextButton.styleFrom(
              minimumSize: const Size(44, 44),
              foregroundColor: Cores.primaryStrong,
            ),
            child: const Text(TextosMedicos.cancelar),
          ),
          TextButton(
            onPressed: () => Navigator.of(contexto).pop(true),
            style: TextButton.styleFrom(
              minimumSize: const Size(44, 44),
              foregroundColor: Cores.primaryStrong,
            ),
            child: const Text(TextosMedicos.desvincular),
          ),
        ],
      ),
    );
    if (confirmou != true) return;
    try {
      await _repo.desvincular(m.medicoId);
      if (mounted) _avisar(TextosMedicos.desvinculado);
    } catch (e) {
      final mensagem = e is ErroVinculo
          ? e.mensagem
          : const ErroVinculo.generico().mensagem;
      if (mounted) setState(() => _erro = mensagem);
    }
  }

  @override
  Widget build(BuildContext context) {
    final medicos = ref.watch(medicosVinculadosProvider).value;
    return Scaffold(
      appBar: AppBar(title: const Text(TextosMedicos.titulo)),
      body: SafeArea(
        child: medicos == null
            ? const Center(
                child: CircularProgressIndicator(
                  semanticsLabel: TextosMedicos.carregando,
                ),
              )
            : _lista(medicos),
      ),
    );
  }

  Widget _lista(List<MedicoVinculado> medicos) {
    final texto = Theme.of(context).textTheme;
    final agora = ref.read(relogioProvider)();
    final hoje = DateTime(agora.year, agora.month, agora.day);
    return ListView(
      padding: const EdgeInsets.all(Espacos.s4),
      children: [
        if (_erro != null) ...[
          MensagemConta(_erro!),
          const SizedBox(height: Espacos.s4),
        ],
        if (_desatualizada) ...[
          const MensagemConta(TextosMedicos.listaSalva, erro: false),
          const SizedBox(height: Espacos.s4),
        ],
        if (medicos.isEmpty) ...[
          Text(TextosMedicos.vazio, style: texto.titleMedium),
          const SizedBox(height: Espacos.s2),
          Text(
            TextosMedicos.vazioApoio,
            style: texto.bodyMedium?.copyWith(color: Cores.inkMuted),
          ),
          const SizedBox(height: Espacos.s4),
        ],
        for (final m in medicos) ...[
          _CartaoMedico(
            medico: m,
            hoje: hoje,
            aoDesvincular: () => _desvincular(m),
          ),
          CompartilharHabitos(medico: m),
          const SizedBox(height: Espacos.s3),
        ],
        const SizedBox(height: Espacos.s2),
        BotaoPrincipal(texto: TextosMedicos.adicionar, onPressed: _adicionar),
      ],
    );
  }
}

class _CartaoMedico extends StatelessWidget {
  const _CartaoMedico({
    required this.medico,
    required this.hoje,
    required this.aoDesvincular,
  });

  final MedicoVinculado medico;
  final DateTime hoje;
  final VoidCallback aoDesvincular;

  @override
  Widget build(BuildContext context) {
    final texto = Theme.of(context).textTheme;
    final r = medico.proximoRetorno;
    // Médico não verificado: o status no lugar do retorno (texto + ícone).
    final (icone, linha) = switch (medico.status) {
      'verificado' => (
        Icons.event_outlined,
        r != null && !r.isBefore(hoje)
            ? TextosMedicos.retorno(r)
            : TextosMedicos.semRetorno,
      ),
      'recusado' => (Icons.hourglass_empty, TextosMedicos.recusado),
      _ => (Icons.hourglass_empty, TextosMedicos.pendente),
    };
    return CartaoCaneta(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(medico.nome, style: texto.titleMedium),
          ),
          Text(
            medico.especialidade,
            style: texto.bodyMedium?.copyWith(color: Cores.inkMuted),
          ),
          const SizedBox(height: Espacos.s2),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ExcludeSemantics(child: Icon(icone, size: 20, color: Cores.ink)),
              const SizedBox(width: Espacos.s2),
              Expanded(child: Text(linha, style: texto.bodyMedium)),
            ],
          ),
          const SizedBox(height: Espacos.s3),
          BotaoSecundario(
            texto: TextosMedicos.desvincular,
            rotuloAcessivel: TextosMedicos.desvincularRotulo(medico.nome),
            onPressed: aoDesvincular,
          ),
        ],
      ),
    );
  }
}
