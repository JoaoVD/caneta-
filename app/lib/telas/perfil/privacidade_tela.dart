import 'package:caneta_plus/dados/repositorios/conta_repositorio.dart';
import 'package:caneta_plus/dados/repositorios/privacidade_repositorio.dart';
import 'package:caneta_plus/tema/tokens.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

class PrivacidadeTela extends ConsumerStatefulWidget {
  const PrivacidadeTela({super.key});

  @override
  ConsumerState<PrivacidadeTela> createState() => _PrivacidadeTelaState();
}

class _PrivacidadeTelaState extends ConsumerState<PrivacidadeTela> {
  bool _ocupado = false;

  Future<void> _executar(Future<void> Function() acao) async {
    if (_ocupado) return;
    setState(() => _ocupado = true);
    try {
      await acao();
    } catch (erro) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(traduzirErroConta(erro))));
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  Future<void> _baixar(PrivacidadeRepositorio repo) => _executar(() async {
    final bytes = await repo.baixarDados();
    if (!mounted) return;
    final caixa = context.findRenderObject() as RenderBox?;
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile.fromData(bytes, mimeType: 'application/json')],
        fileNameOverrides: ['caneta-meus-dados.json'],
        sharePositionOrigin: caixa == null
            ? null
            : caixa.localToGlobal(Offset.zero) & caixa.size,
      ),
    );
  });

  Future<String?> _confirmarExclusao() => showDialog<String>(
    context: context,
    builder: (_) => const _ConfirmarExclusao(),
  );

  Future<void> _excluir(PrivacidadeRepositorio repo) => _executar(() async {
    final confirmacao = await _confirmarExclusao();
    if (!mounted || confirmacao == null) return;
    final conta = ref.read(contaRepositorioProvider);
    await conta.pendentesDeEnvio();
    await repo.solicitarExclusao(confirmacao);
    await conta.sair();
  });

  @override
  Widget build(BuildContext context) {
    final repo = ref.watch(privacidadeRepositorioProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Privacidade')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: Espacos.s2),
          children: [
            ListTile(
              leading: const Icon(Icons.file_download_outlined),
              title: const Text('Baixar meus dados'),
              subtitle: const Text(
                'Salve uma cópia dos seus registros em JSON.',
              ),
              enabled: !_ocupado && repo != null,
              onTap: repo == null ? null : () => _baixar(repo),
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline),
              title: const Text('Excluir minha conta'),
              enabled: !_ocupado && repo != null,
              onTap: repo == null ? null : () => _excluir(repo),
            ),
            if (_ocupado)
              const Center(
                child: CircularProgressIndicator(
                  semanticsLabel: 'Processando solicitação',
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ConfirmarExclusao extends StatefulWidget {
  const _ConfirmarExclusao();

  @override
  State<_ConfirmarExclusao> createState() => _ConfirmarExclusaoState();
}

class _ConfirmarExclusaoState extends State<_ConfirmarExclusao> {
  String _texto = '';

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Excluir minha conta?'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Seus registros serão excluídos e você perderá o acesso à conta. '
              'Caso tenha uma assinatura ativa, cancele a renovação no serviço em que assinou.',
            ),
            const SizedBox(height: Espacos.s3),
            TextField(
              onChanged: (valor) => setState(() => _texto = valor),
              textCapitalization: TextCapitalization.characters,
              autocorrect: false,
              decoration: const InputDecoration(labelText: 'Digite EXCLUIR'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Voltar'),
        ),
        TextButton(
          onPressed: _texto == 'EXCLUIR'
              ? () => Navigator.pop(context, _texto)
              : null,
          child: const Text('Excluir conta'),
        ),
      ],
    );
  }
}
