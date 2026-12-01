import 'package:caneta_plus/telas/comum/barra_navegacao.dart';
import 'package:caneta_plus/tema/tokens.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Perfil (provisório nesta etapa): por enquanto, só a entrada para Meus
/// médicos.
class PerfilTela extends StatelessWidget {
  const PerfilTela({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Perfil')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: Espacos.s2),
          children: [
            ListTile(
              minTileHeight: 56,
              leading: const Icon(Icons.medical_services_outlined),
              title: const Text('Meus médicos'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push('/medicos'),
            ),
          ],
        ),
      ),
      bottomNavigationBar: const BarraNavegacao(indiceAtual: 4),
    );
  }
}
