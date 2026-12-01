import 'package:caneta_plus/dados/repositorios/conta_repositorio.dart';
import 'package:caneta_plus/dados/repositorios/login_social.dart';
import 'package:caneta_plus/telas/comum/botoes_marcas.dart';
import 'package:caneta_plus/telas/conta/campos_conta.dart';
import 'package:caneta_plus/tema/tokens.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Botões "Continuar com o Google" (só com a configuração completa, veja
/// [googleConfigurado]) e (só no iOS) "Continuar com a Apple".
///
/// A Apple só aparece no iOS: lá o login é nativo e a App Store exige a
/// opção quando há login de terceiros. No Android o login da Apple seria uma
/// página web com Service ID e URL de retorno, sem ganho para quem usa
/// Android (que já tem conta Google) — fica fora por ora.
///
/// Depois do login, o estado da conta decide onboarding ou app pronto; esta
/// parte não navega.
class EntrarSocial extends ConsumerStatefulWidget {
  const EntrarSocial({super.key});

  @override
  ConsumerState<EntrarSocial> createState() => _EntrarSocialState();
}

class _EntrarSocialState extends ConsumerState<EntrarSocial> {
  bool _enviando = false;
  String? _erro;

  Future<void> _executar(Future<void> Function(ContaRepositorio) acao) async {
    setState(() {
      _enviando = true;
      _erro = null;
    });
    try {
      await acao(ref.read(contaRepositorioProvider));
    } on LoginCancelado {
      // Fechar a janela do Google/Apple não é erro: nada a mostrar.
    } catch (e) {
      if (mounted) setState(() => _erro = traduzirErroConta(e));
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ios = defaultTargetPlatform == TargetPlatform.iOS;
    final google = ref.watch(googleConfiguradoProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (google)
          BotaoGoogle(
            onPressed: _enviando
                ? null
                : () => _executar((c) => c.entrarComGoogle()),
          ),
        if (ios) ...[
          if (google) const SizedBox(height: Espacos.s3),
          BotaoApple(
            onPressed: _enviando
                ? null
                : () => _executar((c) => c.entrarComApple()),
          ),
        ],
        if (_erro != null) ...[
          const SizedBox(height: Espacos.s3),
          MensagemConta(_erro!),
        ],
      ],
    );
  }
}
