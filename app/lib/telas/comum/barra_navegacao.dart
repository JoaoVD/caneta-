import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../tema/tokens.dart';

class _Destino {
  const _Destino(this.rotulo, this.icone, this.rota);
  final String rotulo;
  final IconData icone;
  final String rota;
}

const _destinos = [
  _Destino('Hoje', Icons.today_outlined, '/hoje'),
  _Destino('Caneta', Icons.vaccines_outlined, '/caneta'),
  _Destino('Comer', Icons.restaurant_outlined, '/em-breve'),
  _Destino('Treino', Icons.fitness_center_outlined, '/em-breve'),
  _Destino('Perfil', Icons.person_outline, '/perfil'),
];

/// Barra de navegação inferior com 5 itens. Comer e Treino abrem "Em breve"
/// nesta etapa. O item ativo usa `primary`.
class BarraNavegacao extends StatelessWidget {
  const BarraNavegacao({super.key, required this.indiceAtual});

  final int indiceAtual;

  @override
  Widget build(BuildContext context) {
    return NavigationBarTheme(
      data: NavigationBarThemeData(
        backgroundColor: Cores.card,
        indicatorColor: Cores.primaryTint,
        surfaceTintColor: Colors.transparent,
        iconTheme: WidgetStateProperty.resolveWith((estados) {
          final ativo = estados.contains(WidgetState.selected);
          return IconThemeData(color: ativo ? Cores.primary : Cores.inkMuted);
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((estados) {
          final ativo = estados.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: ativo ? Cores.primary : Cores.inkMuted,
          );
        }),
      ),
      child: NavigationBar(
        selectedIndex: indiceAtual,
        onDestinationSelected: (i) => context.go(_destinos[i].rota),
        destinations: [
          for (final d in _destinos)
            NavigationDestination(icon: Icon(d.icone), label: d.rotulo),
        ],
      ),
    );
  }
}
