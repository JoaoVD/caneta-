import 'package:caneta_plus/tema/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Logo do cabeçalho (tela aprovada "Main"): a letra "C" seguida do selo
/// "+". Tamanho fixo (não cresce com a fonte do sistema); lida como
/// "Caneta+".
class LogoCaneta extends StatelessWidget {
  const LogoCaneta({super.key});

  /// Lado do selo, como no mock (20 px).
  static const double ladoSelo = 20;

  @override
  Widget build(BuildContext context) {
    final letra = Theme.of(context).textTheme.titleMedium
        ?.copyWith(fontWeight: FontWeight.w800, color: Cores.ink);
    return Semantics(
      container: true,
      label: 'Caneta+',
      image: true,
      child: ExcludeSemantics(
        child: MediaQuery.withNoTextScaling(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('C', style: letra),
              const SizedBox(width: Espacos.s1),
              const CustomPaint(
                size: Size.square(ladoSelo),
                painter: SeloCanetaPintor(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Selo "+" com a geometria exata de `design/assets/canetaplus-selo.svg`
/// (viewBox 30 x 30): fundo `accent` com raio `sm`, cruz em `ink`.
class SeloCanetaPintor extends CustomPainter {
  const SeloCanetaPintor();

  static const double _lado = 30;

  static RRect _ret(double x, double y, double l, double a, double r) =>
      RRect.fromLTRBR(x, y, x + l, y + a, Radius.circular(r));

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / _lado, size.height / _lado);
    final tinta = Paint()..isAntiAlias = true;
    canvas.drawRRect(_ret(0, 0, 30, 30, Raios.sm), tinta..color = Cores.accent);
    canvas.drawRRect(_ret(13.5, 7, 3, 16, 1.5), tinta..color = Cores.ink);
    canvas.drawRRect(_ret(7, 13.5, 16, 3, 1.5), tinta..color = Cores.ink);
    canvas.restore();
  }

  @override
  bool shouldRepaint(SeloCanetaPintor antigo) => false;
}
