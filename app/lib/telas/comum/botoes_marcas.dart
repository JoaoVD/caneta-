import 'package:material_ui/material_ui.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart'
    show AppleLogoPainter;

import '../../tema/tokens.dart';

// EXCEÇÃO À REGRA "cores só de tokens": estas são cores de marcas de
// terceiros, exigidas pelas regras visuais do Google (Sign in with Google
// branding guidelines, tema claro) e da Apple (HIG, Sign in with Apple, estilo
// preto). Não use em nenhum outro lugar do app.
class _CoresGoogle {
  static const fundo = Color(0xFFFFFFFF);
  static const borda = Color(0xFF747775);
  static const texto = Color(0xFF1F1F1F);
  static const azul = Color(0xFF4285F4);
  static const verde = Color(0xFF34A853);
  static const amarelo = Color(0xFFFBBC05);
  static const vermelho = Color(0xFFEA4335);
}

class _CoresApple {
  static const fundo = Color(0xFF000000);
  static const texto = Color(0xFFFFFFFF);
}

const double _alturaMinima = 52;
const double _tamanhoMarca = 20;

/// "Continuar com o Google": fundo branco, borda cinza, "G" colorido.
class BotaoGoogle extends StatelessWidget {
  const BotaoGoogle({super.key, required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => _BotaoMarca(
    texto: 'Continuar com o Google',
    onPressed: onPressed,
    fundo: _CoresGoogle.fundo,
    corTexto: _CoresGoogle.texto,
    borda: const BorderSide(color: _CoresGoogle.borda),
    // Roboto é a fonte pedida pelo Google (no iOS cai na fonte do sistema).
    familia: 'Roboto',
    marca: const CustomPaint(painter: _GooglePainter()),
  );
}

/// "Continuar com a Apple": fundo preto, logo e texto brancos.
class BotaoApple extends StatelessWidget {
  const BotaoApple({super.key, required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => _BotaoMarca(
    texto: 'Continuar com a Apple',
    onPressed: onPressed,
    fundo: _CoresApple.fundo,
    corTexto: _CoresApple.texto,
    // Fonte do sistema (SF no iOS), como pede a Apple.
    familia: null,
    // Logo oficial desenhado pelo pacote sign_in_with_apple, na proporção
    // 25:31 (largura:altura) usada pelo botão do próprio pacote.
    marca: const Padding(
      padding: EdgeInsets.only(bottom: 2),
      child: CustomPaint(painter: AppleLogoPainter(color: _CoresApple.texto)),
    ),
    larguraMarca: _tamanhoMarca * 25 / 31,
  );
}

class _BotaoMarca extends StatelessWidget {
  const _BotaoMarca({
    required this.texto,
    required this.onPressed,
    required this.fundo,
    required this.corTexto,
    required this.familia,
    required this.marca,
    this.borda,
    this.larguraMarca = _tamanhoMarca,
  });

  final String texto;
  final VoidCallback? onPressed;
  final Color fundo;
  final Color corTexto;
  final String? familia;
  final Widget marca;
  final BorderSide? borda;
  final double larguraMarca;

  @override
  Widget build(BuildContext context) {
    // Desabilitado (outro login em andamento): mesmas cores, esmaecidas.
    final opacidade = onPressed == null ? 0.5 : 1.0;
    return Opacity(
      opacity: opacidade,
      child: SizedBox(
        width: double.infinity,
        child: FilledButton(
          onPressed: onPressed,
          style: ButtonStyle(
            minimumSize: const WidgetStatePropertyAll(Size(64, _alturaMinima)),
            padding: const WidgetStatePropertyAll(
              EdgeInsets.symmetric(
                horizontal: Espacos.s4,
                vertical: Espacos.s3,
              ),
            ),
            backgroundColor: WidgetStatePropertyAll(fundo),
            foregroundColor: WidgetStatePropertyAll(corTexto),
            overlayColor: WidgetStatePropertyAll(
              corTexto.withValues(alpha: 0.12),
            ),
            side: borda == null ? null : WidgetStatePropertyAll(borda),
            shape: const WidgetStatePropertyAll(StadiumBorder()),
            elevation: const WidgetStatePropertyAll(0),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ExcludeSemantics(
                child: SizedBox(
                  width: larguraMarca,
                  height: _tamanhoMarca,
                  child: marca,
                ),
              ),
              const SizedBox(width: Espacos.s3),
              Flexible(
                child: Text(
                  texto,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: familia,
                    fontSize: 16,
                    height: 1.25,
                    fontWeight: FontWeight.w500,
                    color: corTexto,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// O "G" do Google, com os caminhos e cores do SVG oficial (viewBox 48×48)
/// das diretrizes de marca do Sign in with Google.
class _GooglePainter extends CustomPainter {
  const _GooglePainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 48, size.height / 48);
    void pintar(Color cor, Path caminho) =>
        canvas.drawPath(caminho, Paint()..color = cor);

    pintar(
      _CoresGoogle.vermelho,
      Path()
        ..moveTo(24, 9.5)
        ..relativeCubicTo(3.54, 0, 6.71, 1.22, 9.21, 3.6)
        ..relativeLineTo(6.85, -6.85)
        ..cubicTo(35.9, 2.38, 30.47, 0, 24, 0)
        ..cubicTo(14.62, 0, 6.51, 5.38, 2.56, 13.22)
        ..relativeLineTo(7.98, 6.19)
        ..cubicTo(12.43, 13.72, 17.74, 9.5, 24, 9.5)
        ..close(),
    );
    pintar(
      _CoresGoogle.azul,
      Path()
        ..moveTo(46.98, 24.55)
        ..relativeCubicTo(0, -1.57, -.15, -3.09, -.38, -4.55)
        ..lineTo(24, 20)
        ..relativeLineTo(0, 9.02)
        ..relativeLineTo(12.94, 0)
        ..relativeCubicTo(-.58, 2.96, -2.26, 5.48, -4.78, 7.18)
        ..relativeLineTo(7.73, 6)
        ..relativeCubicTo(4.51, -4.18, 7.09, -10.36, 7.09, -17.65)
        ..close(),
    );
    pintar(
      _CoresGoogle.amarelo,
      Path()
        ..moveTo(10.53, 28.59)
        ..relativeCubicTo(-.48, -1.45, -.76, -2.99, -.76, -4.59)
        // `s` do SVG: o primeiro controle é o reflexo do anterior.
        ..relativeCubicTo(0, -1.6, .27, -3.14, .76, -4.59)
        ..relativeLineTo(-7.98, -6.19)
        ..cubicTo(.92, 16.46, 0, 20.12, 0, 24)
        ..relativeCubicTo(0, 3.88, .92, 7.54, 2.56, 10.78)
        ..relativeLineTo(7.97, -6.19)
        ..close(),
    );
    pintar(
      _CoresGoogle.verde,
      Path()
        ..moveTo(24, 48)
        ..relativeCubicTo(6.48, 0, 11.93, -2.13, 15.89, -5.81)
        ..relativeLineTo(-7.73, -6)
        ..relativeCubicTo(-2.15, 1.45, -4.92, 2.3, -8.16, 2.3)
        ..relativeCubicTo(-6.26, 0, -11.57, -4.22, -13.47, -9.91)
        ..relativeLineTo(-7.98, 6.19)
        ..cubicTo(6.51, 42.62, 14.62, 48, 24, 48)
        ..close(),
    );
  }

  @override
  bool shouldRepaint(_GooglePainter oldDelegate) => false;
}
