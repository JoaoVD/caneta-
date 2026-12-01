import 'package:material_ui/material_ui.dart';

import '../../tema/tokens.dart';

/// Cartão da marca: fundo `card` (ou [cor]), borda fina `border`, raio `md`.
class CartaoCaneta extends StatelessWidget {
  const CartaoCaneta({super.key, required this.child, this.cor = Cores.card});

  final Widget child;
  final Color cor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(Espacos.s4),
      decoration: BoxDecoration(
        color: cor,
        border: Border.all(color: Cores.border),
        borderRadius: BorderRadius.circular(Raios.md),
      ),
      child: child,
    );
  }
}
