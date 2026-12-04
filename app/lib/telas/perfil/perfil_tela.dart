import 'package:caneta_plus/dados/repositorios/biblioteca_repositorio.dart';
import 'package:caneta_plus/dados/repositorios/privacidade_repositorio.dart';
import 'package:caneta_plus/dados/repositorios/perfil_repositorio.dart';
import 'package:caneta_plus/dados/repositorios/assinatura_repositorio.dart';
import 'package:caneta_plus/dados/repositorios/relatorios_repositorio.dart';
import 'package:caneta_plus/dados/repositorios/conta_repositorio.dart';
import 'package:caneta_plus/telas/comum/barra_navegacao.dart';
import 'package:caneta_plus/tema/tokens.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

abstract final class TextosPerfil {
  static const titulo = 'Perfil';
  static const tratamento = 'Seu tratamento';
  static const medicos = 'Meus médicos';
  static const sair = 'Sair da conta';
  static const confirmarTitulo = 'Sair da conta?';
  static const semPendencias =
      'Seus registros continuam guardados na sua conta.';
  static const cancelar = 'Cancelar';
  static const confirmar = 'Sair';

  /// Aviso de perda: [n] registros ainda não chegaram ao servidor.
  static String pendentes(int n) => n == 1
      ? 'Você tem 1 registro ainda não enviado. Se sair agora, ele será '
            'perdido.'
      : 'Você tem $n registros ainda não enviados. Se sair agora, eles serão '
            'perdidos.';
}

/// Perfil (provisório nesta etapa): tratamento, Meus médicos e sair.
class PerfilTela extends ConsumerStatefulWidget {
  const PerfilTela({super.key});

  @override
  ConsumerState<PerfilTela> createState() => _PerfilTelaState();
}

class _PerfilTelaState extends ConsumerState<PerfilTela> {
  bool _abrindoConfirmacao = false;

  Future<void> _sair() async {
    if (_abrindoConfirmacao) return;
    _abrindoConfirmacao = true;
    try {
      final conta = ref.read(contaRepositorioProvider);
      final pendentes = await conta.pendentesDeEnvio();
      if (!mounted) return;
      final botao = TextButton.styleFrom(
        minimumSize: const Size(44, 44),
        foregroundColor: Cores.primaryStrong,
      );
      var enviando = false;
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (contexto) => StatefulBuilder(
          builder: (contexto, atualizar) => PopScope(
            canPop: !enviando,
            child: AlertDialog(
              title: const Text(TextosPerfil.confirmarTitulo),
              content: enviando
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const CircularProgressIndicator(),
                        const SizedBox(height: Espacos.s3),
                        Semantics(
                          liveRegion: true,
                          child: const Text('Enviando registros e saindo…'),
                        ),
                      ],
                    )
                  : Text(
                      pendentes > 0
                          ? TextosPerfil.pendentes(pendentes)
                          : TextosPerfil.semPendencias,
                    ),
              actions: [
                TextButton(
                  onPressed: enviando
                      ? null
                      : () => Navigator.of(contexto).pop(),
                  style: botao,
                  child: const Text(TextosPerfil.cancelar),
                ),
                TextButton(
                  onPressed: enviando
                      ? null
                      : () async {
                          atualizar(() => enviando = true);
                          try {
                            await conta.sair();
                            if (contexto.mounted) Navigator.of(contexto).pop();
                          } catch (e) {
                            if (!contexto.mounted) return;
                            atualizar(() => enviando = false);
                            ScaffoldMessenger.of(contexto).showSnackBar(
                              SnackBar(content: Text(traduzirErroConta(e))),
                            );
                          }
                        },
                  style: botao,
                  child: const Text(TextosPerfil.confirmar),
                ),
              ],
            ),
          ),
        ),
      );
    } finally {
      _abrindoConfirmacao = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final nome = ref.watch(nomePerfilProvider).value?.trim();
    return Scaffold(
      appBar: AppBar(
        title: Text(
          nome == null || nome.isEmpty ? TextosPerfil.titulo : nome,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: Espacos.s2),
          children: [
            ListTile(
              minTileHeight: 56,
              leading: const Icon(Icons.edit_calendar_outlined),
              title: const Text(TextosPerfil.tratamento),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push('/perfil/tratamento'),
            ),
            ListTile(
              minTileHeight: 56,
              leading: const Icon(Icons.medical_services_outlined),
              title: const Text(TextosPerfil.medicos),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push('/medicos'),
            ),
            if (ref.watch(relatoriosRepositorioProvider) != null)
              ListTile(
                minTileHeight: 56,
                leading: const Icon(Icons.summarize_outlined),
                title: const Text('Relatórios'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push('/relatorios'),
              ),
            if (ref.watch(assinaturaRepositorioProvider) != null)
              ListTile(
                minTileHeight: 56,
                leading: const Icon(Icons.star_border),
                title: const Text('Caneta+ Premium'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push('/assinatura'),
              ),
            if (ref.watch(lerArtigosProvider) != null)
              ListTile(
                minTileHeight: 56,
                leading: const Icon(Icons.menu_book_outlined),
                title: const Text('Biblioteca'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push('/biblioteca'),
              ),
            if (ref.watch(privacidadeRepositorioProvider) != null)
              ListTile(
                minTileHeight: 56,
                leading: const Icon(Icons.privacy_tip_outlined),
                title: const Text('Privacidade'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push('/perfil/privacidade'),
              ),
            ListTile(
              minTileHeight: 56,
              leading: const Icon(Icons.notifications_none),
              title: const Text('Lembretes'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push('/perfil/lembretes'),
            ),
            const Divider(),
            ListTile(
              minTileHeight: 56,
              leading: const Icon(Icons.logout),
              title: const Text(TextosPerfil.sair),
              onTap: _sair,
            ),
          ],
        ),
      ),
      bottomNavigationBar: const BarraNavegacao(indiceAtual: 4),
    );
  }
}
