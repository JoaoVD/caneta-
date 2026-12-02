import 'package:flutter/services.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../dados/repositorios/assinatura_repositorio.dart';
import '../../dados/repositorios/lembretes_habitos_repositorio.dart';
import '../../dados/repositorios/relatorios_repositorio.dart';
import '../../dados/repositorios/rotina_repositorio.dart';
import '../../dominio/formatos.dart';
import '../../tema/tokens.dart';
import '../comum/botoes.dart';
import '../comum/cartao.dart';

class AssinaturaTela extends ConsumerStatefulWidget {
  const AssinaturaTela({super.key});

  @override
  ConsumerState<AssinaturaTela> createState() => _AssinaturaTelaState();
}

class _AssinaturaTelaState extends ConsumerState<AssinaturaTela> {
  String _plano = 'trimestral';
  bool _ocupado = false;

  Future<void> _executar(Future<void> Function() acao) async {
    if (_ocupado) return;
    setState(() => _ocupado = true);
    try {
      await acao();
      if (!mounted) return;
      _atualizar();
    } catch (e) {
      if (!mounted) return;
      if (e is PlatformException &&
          PurchasesErrorHelper.getErrorCode(e) ==
              PurchasesErrorCode.purchaseCancelledError) {
        return;
      }
      final mensagem = e is ErroAssinatura
          ? e.mensagem
          : 'Não foi possível concluir. Tente novamente.';
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(mensagem)));
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  void _atualizar() {
    ref.invalidate(assinaturaProvider);
    ref.invalidate(validadeLembretesRefeicoesProvider);
    ref.invalidate(precosDasLojasProvider);
    ref.invalidate(rotinaServidorProvider);
    ref.invalidate(relatorioProvider);
  }

  Future<void> _checkout(AssinaturaRepositorio repo, String textoPreco) async {
    final escolheu = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Continuar para a AbacatePay?'),
        content: Text(
          'A assinatura custa $textoPreco por ciclo e renova automaticamente até você cancelar. O pagamento é feito na AbacatePay.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Voltar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Continuar'),
          ),
        ],
      ),
    );
    if (!mounted || escolheu != true) return;
    await _executar(() async {
      final url = await repo.checkout(_plano);
      if (mounted &&
          !await launchUrl(url, mode: LaunchMode.externalApplication)) {
        throw const ErroAssinatura('Não foi possível abrir o navegador.');
      }
    });
  }

  Future<void> _cancelar(AssinaturaRepositorio repo) async {
    final confirmou = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancelar a renovação?'),
        content: const Text(
          'Seu acesso continua até o fim do período que você já pagou.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Voltar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Cancelar renovação'),
          ),
        ],
      ),
    );
    if (mounted && confirmou == true) await _executar(repo.cancelar);
  }

  @override
  Widget build(BuildContext context) {
    final consulta = ref.watch(assinaturaProvider);
    final repo = ref.watch(assinaturaRepositorioProvider);
    final loja = repo?.lojasDisponiveis == true;
    final precosLoja = loja ? ref.watch(precosDasLojasProvider) : null;
    final precosNativos = precosLoja?.value ?? const <String, String>{};
    final moeda = NumberFormat.simpleCurrency(locale: 'pt_BR', name: 'BRL');
    return Scaffold(
      appBar: AppBar(title: const Text('Caneta+ Premium')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(Espacos.s4),
          children: [
            Text(
              'Tire o melhor do seu acompanhamento',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: Espacos.s2),
            const Text(
              'Planos de alimentação, fichas de treino e relatórios para você e seu médico.',
            ),
            const SizedBox(height: Espacos.s4),
            ...consulta.when(
              loading: () => [
                const Center(
                  child: CircularProgressIndicator(
                    semanticsLabel: 'Carregando assinatura',
                  ),
                ),
              ],
              error: (_, _) => [
                const Text('Não foi possível consultar a assinatura.'),
                TextButton(
                  onPressed: _atualizar,
                  child: const Text('Tentar de novo'),
                ),
              ],
              data: (dados) {
                final validade = DateTime.tryParse(
                  '${dados.status['valida_ate']}',
                );
                final selecionado = dados.precos
                    .where((p) => p['plano'] == _plano)
                    .firstOrNull;
                final pendente = dados.status['pedido_abacate'] as String?;
                final renovacao = dados.status['renovacao_abacate'] == true;
                return [
                  if (validade != null)
                    CartaoCaneta(
                      child: Text(
                        'Premium ativo até ${formatarDataPorExtenso(validade)}.',
                      ),
                    ),
                  for (final preco in dados.precos)
                    if (!loja || precosNativos.containsKey(preco['plano']))
                      Padding(
                        padding: const EdgeInsets.only(bottom: Espacos.s2),
                        child: CartaoCaneta(
                          cor: _plano == preco['plano']
                              ? Cores.primaryTint
                              : Cores.card,
                          child: ListTile(
                            contentPadding: EdgeInsets.zero,
                            selected: _plano == preco['plano'],
                            onTap: _ocupado
                                ? null
                                : () => setState(
                                    () => _plano = preco['plano'] as String,
                                  ),
                            title: Text(_nome(preco['plano'])),
                            subtitle: preco['plano'] == 'trimestral'
                                ? const Text('Plano em destaque')
                                : null,
                            trailing: Text(
                              precosNativos[preco['plano']] ??
                                  moeda.format(
                                    (preco['valor_centavos'] as num) / 100,
                                  ),
                            ),
                          ),
                        ),
                      ),
                  if (repo != null && dados.status['pode_testar'] == true)
                    BotaoPrincipal(
                      texto: 'Começar 7 dias grátis',
                      onPressed: _ocupado ? null : () => _executar(repo.testar),
                    ),
                  if (repo != null &&
                      repo.checkoutDisponivel &&
                      validade == null &&
                      !renovacao &&
                      selecionado != null)
                    BotaoSecundario(
                      texto: pendente == null
                          ? 'Assinar com a AbacatePay'
                          : 'Continuar checkout',
                      onPressed:
                          _ocupado || (pendente != null && pendente != _plano)
                          ? null
                          : () => _checkout(
                              repo,
                              moeda.format(
                                (selecionado['valor_centavos'] as num) / 100,
                              ),
                            ),
                    ),
                  if (loja && precosLoja?.isLoading == true)
                    const Text('Consultando planos na loja…'),
                  if (loja &&
                      precosLoja?.isLoading == false &&
                      precosNativos.isEmpty)
                    const Text(
                      'A loja está indisponível. Tente atualizar o acesso.',
                    ),
                  if (repo != null && loja) ...[
                    if (validade == null &&
                        pendente == null &&
                        precosNativos.containsKey(_plano))
                      BotaoSecundario(
                        texto: 'Assinar pela loja',
                        onPressed: _ocupado
                            ? null
                            : () => _executar(() => repo.comprarNaLoja(_plano)),
                      ),
                    TextButton(
                      onPressed: _ocupado
                          ? null
                          : () => _executar(repo.restaurarNaLoja),
                      child: const Text('Restaurar compras'),
                    ),
                    TextButton(
                      onPressed: _ocupado
                          ? null
                          : () => _executar(() async {
                              if (!await launchUrl(
                                repo.gerenciarNaLoja,
                                mode: LaunchMode.externalApplication,
                              )) {
                                throw const ErroAssinatura(
                                  'Não foi possível abrir a loja.',
                                );
                              }
                            }),
                      child: const Text('Gerenciar assinatura na loja'),
                    ),
                  ],
                  if (pendente != null && !renovacao && validade == null)
                    Text(
                      'Plano ${_nome(pendente).toLowerCase()} iniciado. Selecione esse plano para retomar.',
                    ),
                  if (repo != null && renovacao)
                    TextButton(
                      onPressed: _ocupado ? null : () => _cancelar(repo),
                      child: const Text('Cancelar renovação'),
                    ),
                  TextButton(
                    onPressed: _ocupado
                        ? null
                        : () {
                            if (loja && repo != null) {
                              _executar(repo.atualizarDaLoja);
                            } else {
                              _atualizar();
                            }
                          },
                    child: const Text('Atualizar acesso'),
                  ),
                ];
              },
            ),
            if (_ocupado)
              const Center(
                child: CircularProgressIndicator(
                  semanticsLabel: 'Processando solicitação',
                ),
              ),
          ],
        ),
      ),
    );
  }

  String _nome(Object? plano) => switch (plano) {
    'mensal' => 'Mensal',
    'trimestral' => 'Trimestral',
    'anual' => 'Anual',
    _ => 'Plano',
  };
}
