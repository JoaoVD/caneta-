import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../dados/providers.dart';
import '../../dados/repositorios/rotina_repositorio.dart';
import '../../dados/repositorios/sugestao_repositorio.dart';
import '../../dominio/rotina.dart';
import '../../dominio/sugestao.dart';
import '../../tema/tokens.dart';
import '../comum/botoes.dart';
import '../comum/cartao.dart';
import '../rotina/componentes_rotina.dart';

/// Textos do cartão "O que eu como agora?" (canvas "Caneta+ — Tela central";
/// porquês e avisos em revisão).
abstract final class TextosComerAgora {
  static const comoEsta = 'COMO VOCÊ ESTÁ AGORA?';
  static const titulo = 'O QUE EU COMO AGORA?';
  static const comiIsso = 'Comi isso';
  static const outraIdeia = 'Outra ideia';
  static const comiOutra = 'Comi outra coisa';
  static const maisIdeias = 'Mais ideias para cada momento no Premium';
  static const semConexao =
      'Sem conexão. As ideias aparecem quando você voltar a ficar online.';
  static const erro = 'Não foi possível carregar as ideias.';
  static const tentar = 'Tentar de novo';
  static const semPreferencias =
      'Conte o que você costuma comer no seu cadastro para receber ideias.';
  static const restricao =
      'Ainda não temos ideias seguras para a sua restrição alimentar.';
  static const nenhuma =
      'Nenhuma ideia para este momento agora. Tente outra opção acima.';
  static const outraTitulo = 'O que você comeu?';
  static const outraTexto =
      'Se souber, informe quanto de proteína tinha. Se não, registre assim mesmo.';
  static const outraCampo = 'Proteína aproximada (g)';
  static const outraInvalida = 'Use um número de 0 a 150.';
  static const registrar = 'Registrar';
  static const semEstimativa = 'Registrar sem estimativa';

  static String proteinaDa(int g) => '+$g g de proteína';
  static String registrado(MomentoRefeicao m) => '${m.rotulo} registrado.';
  static String faltam(int total, int meta) => total >= meta
      ? 'Meta de proteína de hoje alcançada.'
      : 'Faltam ${meta - total} g de proteína hoje.';
}

/// Cartão central da tela Hoje: como a pessoa está, uma ideia de refeição
/// para agora e a proteína do dia.
class CartaoOQueComerAgora extends ConsumerStatefulWidget {
  const CartaoOQueComerAgora({super.key});

  @override
  ConsumerState<CartaoOQueComerAgora> createState() =>
      _CartaoOQueComerAgoraState();
}

class _CartaoOQueComerAgoraState extends ConsumerState<CartaoOQueComerAgora> {
  int _vez = 0;
  bool _salvando = false;

  void _escolher(EstadoAgora estado) {
    ref.read(estadoAgoraProvider.notifier).escolher(estado);
    setState(() => _vez = 0);
  }

  Future<void> _registrar(
    SugestaoDoMomento s,
    String resultado, {
    Receita? receita,
    int proteina = 0,
  }) async {
    setState(() => _salvando = true);
    try {
      await ref
          .read(registrosRotinaProvider)
          .refeicao(
            ref.read(relogioProvider)(),
            s.momento,
            resultado,
            receita: receita,
            proteina: proteina,
            meta: s.meta,
          );
    } catch (_) {
      if (mounted) mensagemRegistro(context);
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  Future<void> _comiOutra(SugestaoDoMomento s) async {
    final proteina = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => const _FolhaComiOutra(),
    );
    if (proteina != null && mounted) {
      await _registrar(s, 'outra', proteina: proteina);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (ref.watch(lerSugestaoProvider) == null) return const SizedBox.shrink();
    final estado = ref.watch(estadoAgoraProvider);
    final sugestao = ref.watch(sugestaoProvider(estado));
    if (sugestao is AsyncData<SugestaoDoMomento?> && sugestao.value == null) {
      return const SizedBox.shrink();
    }
    final locais = ref.watch(registrosLocaisDaSemanaProvider).value ?? {};
    final texto = Theme.of(context).textTheme;

    return CartaoCaneta(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(TextosComerAgora.comoEsta, style: texto.labelSmall),
          const SizedBox(height: Espacos.s2),
          Wrap(
            spacing: Espacos.s2,
            runSpacing: Espacos.s2,
            children: [
              for (final e in EstadoAgora.values)
                ChoiceChip(
                  label: Text(e.rotulo),
                  selected: e == estado,
                  showCheckmark: false,
                  materialTapTargetSize: MaterialTapTargetSize.padded,
                  onSelected: (_) => _escolher(e),
                ),
            ],
          ),
          const SizedBox(height: Espacos.s4),
          ...sugestao.when(
            loading: () => const [
              Center(
                child: Padding(
                  padding: EdgeInsets.all(Espacos.s4),
                  child: CircularProgressIndicator(
                    semanticsLabel: 'Carregando ideias',
                  ),
                ),
              ),
            ],
            error: (erro, _) => [
              Text(
                erro is SemSugestaoOffline
                    ? TextosComerAgora.semConexao
                    : TextosComerAgora.erro,
              ),
              if (erro is! SemSugestaoOffline)
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    onPressed: () => ref.invalidate(sugestaoProvider(estado)),
                    child: const Text(TextosComerAgora.tentar),
                  ),
                ),
            ],
            data: (s) => _conteudo(context, s!, locais),
          ),
        ],
      ),
    );
  }

  List<Widget> _conteudo(
    BuildContext context,
    SugestaoDoMomento s,
    JsonRotina locais,
  ) {
    final texto = Theme.of(context).textTheme;
    final registro = s.registroDoMomento(locais);
    final total = s.proteinaHoje(locais);
    final ideia = s.ideia(_vez);
    final aviso = !s.temPreferencias
        ? TextosComerAgora.semPreferencias
        : s.restricaoDesconhecida
        ? TextosComerAgora.restricao
        : ideia == null
        ? TextosComerAgora.nenhuma
        : null;
    return [
      Text(
        '${TextosComerAgora.titulo} · ${s.momento.rotulo.toUpperCase()}',
        style: texto.labelSmall,
      ),
      if (ideia != null && aviso == null)
        Text(
          TextosComerAgora.proteinaDa(ideia.proteina),
          style: texto.labelMedium?.copyWith(color: Cores.primaryStrong),
        ),
      const SizedBox(height: Espacos.s1),
      if (aviso != null)
        Text(aviso, style: texto.bodyLarge)
      else ...[
        Text(ideia!.nome, style: texto.titleLarge),
        const SizedBox(height: Espacos.s1),
        Text(
          s.estado.porque,
          style: texto.bodyMedium?.copyWith(color: Cores.inkMuted),
        ),
        Text('${ideia.porcao} · ${ideia.minutos} min', style: texto.bodySmall),
        if (registro != null) ...[
          const SizedBox(height: Espacos.s2),
          Row(
            children: [
              const Icon(Icons.check_circle_outline, color: Cores.primary),
              const SizedBox(width: Espacos.s2),
              Expanded(child: Text(TextosComerAgora.registrado(s.momento))),
            ],
          ),
        ],
        const SizedBox(height: Espacos.s3),
        BotaoPrincipal(
          texto: TextosComerAgora.comiIsso,
          onPressed: _salvando
              ? null
              : () => _registrar(s, 'sugerida', receita: ideia),
        ),
        const SizedBox(height: Espacos.s2),
        BotaoSecundario(
          texto: TextosComerAgora.outraIdeia,
          onPressed: s.sugestoes.length < 2
              ? null
              : () => setState(() => _vez++),
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            onPressed: _salvando ? null : () => _comiOutra(s),
            child: const Text(TextosComerAgora.comiOutra),
          ),
        ),
        if (!s.premium)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => context.push('/assinatura'),
              child: const Text(TextosComerAgora.maisIdeias),
            ),
          ),
      ],
      const SizedBox(height: Espacos.s3),
      const Divider(color: Cores.border, height: 1),
      const SizedBox(height: Espacos.s3),
      ProgressoProteina(total: total, meta: s.meta),
      if (s.meta != null) ...[
        const SizedBox(height: Espacos.s1),
        Text(TextosComerAgora.faltam(total, s.meta!), style: texto.bodySmall),
      ],
    ];
  }
}

/// "Comi outra coisa": proteína aproximada (opcional). Devolve os gramas,
/// 0 sem estimativa, ou null se fechou sem registrar.
class _FolhaComiOutra extends StatefulWidget {
  const _FolhaComiOutra();

  @override
  State<_FolhaComiOutra> createState() => _FolhaComiOutraState();
}

class _FolhaComiOutraState extends State<_FolhaComiOutra> {
  final _gramas = TextEditingController();
  String? _erro;

  @override
  void dispose() {
    _gramas.dispose();
    super.dispose();
  }

  void _registrar() {
    final g = int.tryParse(_gramas.text.trim());
    if (g == null || g < 0 || g > 150) {
      setState(() => _erro = TextosComerAgora.outraInvalida);
      return;
    }
    Navigator.of(context).pop(g);
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: EdgeInsets.fromLTRB(
        Espacos.s4,
        0,
        Espacos.s4,
        Espacos.s4 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            TextosComerAgora.outraTitulo,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: Espacos.s2),
          const Text(TextosComerAgora.outraTexto),
          const SizedBox(height: Espacos.s3),
          TextField(
            controller: _gramas,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: InputDecoration(
              labelText: TextosComerAgora.outraCampo,
              errorText: _erro,
            ),
            onSubmitted: (_) => _registrar(),
          ),
          const SizedBox(height: Espacos.s3),
          BotaoPrincipal(
            texto: TextosComerAgora.registrar,
            onPressed: _registrar,
          ),
          const SizedBox(height: Espacos.s2),
          BotaoSecundario(
            texto: TextosComerAgora.semEstimativa,
            onPressed: () => Navigator.of(context).pop(0),
          ),
        ],
      ),
    ),
  );
}
