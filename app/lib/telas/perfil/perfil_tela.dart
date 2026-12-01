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
class PerfilTela extends ConsumerWidget {
  const PerfilTela({super.key});

  Future<void> _sair(BuildContext context, WidgetRef ref) async {
    final conta = ref.read(contaRepositorioProvider);
    final pendentes = await conta.pendentesDeEnvio();
    if (!context.mounted) return;
    final botao = TextButton.styleFrom(
      minimumSize: const Size(44, 44),
      foregroundColor: Cores.primaryStrong,
    );
    final confirmou = await showDialog<bool>(
      context: context,
      builder: (contexto) => AlertDialog(
        title: const Text(TextosPerfil.confirmarTitulo),
        content: Text(
          pendentes > 0
              ? TextosPerfil.pendentes(pendentes)
              : TextosPerfil.semPendencias,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(contexto).pop(false),
            style: botao,
            child: const Text(TextosPerfil.cancelar),
          ),
          TextButton(
            onPressed: () => Navigator.of(contexto).pop(true),
            style: botao,
            child: const Text(TextosPerfil.confirmar),
          ),
        ],
      ),
    );
    if (confirmou != true) return;
    try {
      // O roteador leva à Boas-vindas quando a conta fica `deslogado`.
      await conta.sair();
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(traduzirErroConta(e))));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text(TextosPerfil.titulo)),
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
            const Divider(),
            ListTile(
              minTileHeight: 56,
              leading: const Icon(Icons.logout),
              title: const Text(TextosPerfil.sair),
              onTap: () => _sair(context, ref),
            ),
          ],
        ),
      ),
      bottomNavigationBar: const BarraNavegacao(indiceAtual: 4),
    );
  }
}
