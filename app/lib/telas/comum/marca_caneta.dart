import 'dart:math' as math;

import 'package:caneta_plus/tema/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Marca do Caneta+ (ícone do app), desenhada com a geometria exata de
/// `design/assets/canetaplus-icone.svg` (viewBox 132 x 132).
class MarcaCaneta extends StatelessWidget {
  const MarcaCaneta({super.key, this.tamanho = 88});

  final double tamanho;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Ícone Caneta+',
      image: true,
      child: ExcludeSemantics(
        child: CustomPaint(
          size: Size.square(tamanho),
          painter: const MarcaCanetaPintor(),
        ),
      ),
    );
  }
}

class MarcaCanetaPintor extends CustomPainter {
  const MarcaCanetaPintor();

  static const double _lado = 132;

  static RRect _ret(double x, double y, double l, double a, double r) =>
      RRect.fromLTRBR(x, y, x + l, y + a, Radius.circular(r));

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / _lado, size.height / _lado);
    final tinta = Paint()..isAntiAlias = true;

    canvas.drawRRect(_ret(0, 0, 132, 132, 30), tinta..color = Cores.primary);

    // <g transform="rotate(-45 66 66)">
    canvas.save();
    canvas.translate(66, 66);
    canvas.rotate(-math.pi / 4);
    canvas.translate(-66, -66);
    canvas.drawRRect(_ret(26, 56, 64, 20, 10), tinta..color = Cores.card);
    canvas.drawRRect(_ret(44, 61, 16, 10, 3), tinta..color = Cores.primarySoft);
    canvas.drawRRect(_ret(88, 60, 16, 12, 4), tinta..color = Cores.accent);
    canvas.restore();

    canvas.drawRRect(_ret(88, 24, 8, 26, 4), tinta..color = Cores.accent);
    canvas.drawRRect(_ret(79, 33, 26, 8, 4), tinta..color = Cores.accent);
    canvas.restore();
  }

  @override
  bool shouldRepaint(MarcaCanetaPintor antigo) => false;
}
