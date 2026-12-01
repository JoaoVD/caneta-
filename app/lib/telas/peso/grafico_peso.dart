import 'package:caneta_plus/dominio/formatos.dart';
import 'package:caneta_plus/dominio/peso.dart';
import 'package:caneta_plus/tema/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Linha simples dos pesos (já ordenados, do mais antigo ao mais recente),
/// em `primary`. Sem cores de "bom" ou "ruim". Leitores de tela ouvem o
/// resumo com o primeiro e o último valor.
class GraficoPeso extends StatelessWidget {
  const GraficoPeso({super.key, required this.pontos});

  final List<PontoPeso> pontos;

  @override
  Widget build(BuildContext context) {
    final texto = Theme.of(context).textTheme;
    final legenda = texto.bodySmall?.copyWith(color: Cores.inkMuted);
    final kgs = pontos.map((p) => p.kg);
    final maior = kgs.reduce((a, b) => a > b ? a : b);
    final menor = kgs.reduce((a, b) => a < b ? a : b);
    return Semantics(
      label: resumoGraficoPeso(pontos),
      container: true,
      image: true,
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(formatarKg(maior), style: legenda),
          const SizedBox(height: Espacos.s1),
          SizedBox(
            height: 140,
            child: CustomPaint(painter: _PintorLinha(pontos)),
          ),
          const SizedBox(height: Espacos.s1),
          Text(formatarKg(menor), style: legenda),
          const SizedBox(height: Espacos.s2),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: Espacos.s2,
            children: [
              Text(formatarDiaMes(pontos.first.dia), style: legenda),
              if (pontos.length > 1)
                Text(formatarDiaMes(pontos.last.dia), style: legenda),
            ],
          ),
        ],
      ),
    );
  }
}

class _PintorLinha extends CustomPainter {
  _PintorLinha(this.pontos);

  final List<PontoPeso> pontos;

  static const _raio = 4.0;

  @override
  void paint(Canvas canvas, Size size) {
    final inicio = pontos.first.dia;
    final dias = pontos.last.dia.difference(inicio).inHours / 24;
    final kgs = pontos.map((p) => p.kg);
    final maior = kgs.reduce((a, b) => a > b ? a : b);
    final menor = kgs.reduce((a, b) => a < b ? a : b);
    final faixa = maior - menor;
    final largura = size.width - 2 * _raio;
    final altura = size.height - 2 * _raio;

    Offset posicao(PontoPeso p) {
      final x = dias == 0
          ? size.width / 2
          : _raio + largura * (p.dia.difference(inicio).inHours / 24) / dias;
      final y = faixa == 0
          ? size.height / 2
          : _raio + altura * (maior - p.kg) / faixa;
      return Offset(x, y);
    }

    final linha = Paint()
      ..color = Cores.primary
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round;
    final ponto = Paint()..color = Cores.primary;
    final caminho = Path();
    for (final (i, p) in pontos.indexed) {
      final o = posicao(p);
      i == 0 ? caminho.moveTo(o.dx, o.dy) : caminho.lineTo(o.dx, o.dy);
      canvas.drawCircle(o, _raio, ponto);
    }
    canvas.drawPath(caminho, linha);
  }

  @override
  bool shouldRepaint(_PintorLinha antigo) => antigo.pontos != pontos;
}
