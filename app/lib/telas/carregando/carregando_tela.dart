import 'package:caneta_plus/dados/repositorios/conta_repositorio.dart';
import 'package:caneta_plus/telas/comum/botoes.dart';
import 'package:caneta_plus/telas/conta/campos_conta.dart';
import 'package:caneta_plus/tema/tokens.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Espera do estado da conta. Se a consulta falhar sem cache, avisa e deixa
/// tentar de novo (o app também tenta sozinho).
class CarregandoTela extends ConsumerWidget {
  const CarregandoTela({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final falhou = ref.watch(falhaCarregamentoProvider).value ?? false;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(Espacos.s6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircularProgressIndicator(semanticsLabel: 'Carregando'),
                if (falhou) ...[
                  const SizedBox(height: Espacos.s6),
                  const MensagemConta(
                    'Sem conexão. Tente de novo quando estiver online.',
                  ),
                  const SizedBox(height: Espacos.s4),
                  BotaoSecundario(
                    texto: 'Tentar de novo',
                    onPressed: () =>
                        ref.read(contaRepositorioProvider).reavaliar(),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
