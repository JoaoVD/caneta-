import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../dados/providers.dart';
import '../../dados/repositorios/prato_repositorio.dart';
import '../../dados/repositorios/rotina_repositorio.dart';
import '../../dominio/prato.dart';
import '../../dominio/rotina.dart';
import '../../tema/tokens.dart';
import '../comum/botoes.dart';
import '../comum/cartao.dart';
import '../rotina/componentes_rotina.dart';
import 'componentes_prato.dart';
import 'textos_prato.dart';

export 'textos_prato.dart';

/// O que a tela precisa: a foto, a refeição do momento e a meta do dia.
class PedidoFotoPrato {
  const PedidoFotoPrato({required this.foto, required this.momento, this.meta});

  final FotoEscolhida foto;
  final MomentoRefeicao momento;
  final int? meta;
}

/// "Seu prato": analisa a foto, mostra a proteína e os itens (gramas
/// ajustáveis) e registra a refeição.
class FotoPratoTela extends ConsumerStatefulWidget {
  const FotoPratoTela({super.key, required this.pedido});

  final PedidoFotoPrato pedido;

  @override
  ConsumerState<FotoPratoTela> createState() => _FotoPratoTelaState();
}

class _FotoPratoTelaState extends ConsumerState<FotoPratoTela> {
  AnalisePrato? _analise;
  List<ItemPrato> _itens = const [];
  MotivoErroPrato? _erro;
  bool _salvando = false;

  @override
  void initState() {
    super.initState();
    _analisar();
  }

  Future<void> _analisar() async {
    setState(() {
      _erro = null;
      _analise = null;
    });
    final analisar = ref.read(analisarPratoProvider);
    try {
      if (!await _consentiu()) {
        if (mounted) setState(() => _erro = MotivoErroPrato.consentimento);
        return;
      }
      if (analisar == null) throw const ErroPrato(MotivoErroPrato.modelo);
      final a = await analisar(widget.pedido.foto);
      if (mounted) {
        setState(() {
          _analise = a;
          _itens = a.itens;
        });
      }
    } on ErroPrato catch (e) {
      if (mounted) setState(() => _erro = e.motivo);
    } catch (_) {
      if (mounted) setState(() => _erro = MotivoErroPrato.modelo);
    }
  }

  /// Sem consentimento ativo, a foto não sai do aparelho. Se a consulta
  /// falhar, segue: o servidor confere de novo antes de analisar.
  Future<bool> _consentiu() async {
    final consultar = ref.read(consentimentoFotoAtivoProvider);
    if (consultar == null) return true;
    try {
      return await consultar();
    } catch (_) {
      return true;
    }
  }

  /// Registra o consentimento para enviar a foto e analisa.
  Future<void> _aceitar() async {
    final aceitar = ref.read(aceitarEnvioDaFotoProvider);
    setState(() => _salvando = true);
    try {
      if (aceitar == null) throw const ErroPrato(MotivoErroPrato.modelo);
      await aceitar();
      if (!mounted) return;
      setState(() => _salvando = false);
      await _analisar();
    } catch (_) {
      if (mounted) {
        setState(() {
          _salvando = false;
          _erro = MotivoErroPrato.conexao;
        });
      }
    }
  }

  void _ajustar(int indice, int delta) => setState(() {
    _itens = [
      for (var i = 0; i < _itens.length; i++)
        i == indice ? _itens[i].comGramas(_itens[i].gramas + delta) : _itens[i],
    ];
  });

  Future<void> _registrar() async {
    setState(() => _salvando = true);
    try {
      await ref
          .read(registrosRotinaProvider)
          .refeicao(
            ref.read(relogioProvider)(),
            widget.pedido.momento,
            'outra',
            proteina: proteinaParaRegistrar(_itens),
            meta: widget.pedido.meta,
          );
      if (mounted) context.pop(true);
    } catch (_) {
      if (mounted) {
        setState(() => _salvando = false);
        mensagemRegistro(context);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final analise = _analise;
    final erro = _erro;
    return Scaffold(
      appBar: AppBar(title: const Text(TextosPrato.titulo)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(Espacos.s4),
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(Raios.md),
              child: Image.memory(
                widget.pedido.foto.bytes,
                height: 160,
                fit: BoxFit.cover,
                semanticLabel: 'Foto do seu prato',
              ),
            ),
            const SizedBox(height: Espacos.s3),
            if (erro == MotivoErroPrato.consentimento)
              ConsentimentoFoto(aoAceitar: _aceitar, enviando: _salvando)
            else if (erro != null)
              ProblemaPrato(motivo: erro, aoTentar: _analisar)
            else if (analise == null)
              const AnalisandoPrato()
            else if (!analise.eComida || _itens.isEmpty)
              const ProblemaPrato(semComida: true)
            else
              ..._resultado(context, analise),
          ],
        ),
      ),
    );
  }

  List<Widget> _resultado(BuildContext context, AnalisePrato a) {
    final texto = Theme.of(context).textTheme;
    return [
      CartaoCaneta(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(TextosPrato.proteinaRotulo, style: texto.labelSmall),
            Text(
              TextosPrato.total(proteinaTotal(_itens)),
              style: texto.headlineSmall,
            ),
            const SizedBox(height: Espacos.s1),
            Text(TextosPrato.dica, style: texto.bodySmall),
          ],
        ),
      ),
      const SizedBox(height: Espacos.s3),
      CartaoCaneta(
        child: Column(
          children: [
            for (var i = 0; i < _itens.length; i++)
              LinhaItemPrato(
                item: _itens[i],
                aoMenos: () => _ajustar(i, -10),
                aoMais: () => _ajustar(i, 10),
              ),
          ],
        ),
      ),
      const SizedBox(height: Espacos.s3),
      Wrap(
        spacing: Espacos.s4,
        runSpacing: Espacos.s1,
        children: [
          Text(
            '${TextosPrato.carboidrato}: ${TextosPrato.gramas(a.carboidrato)}',
          ),
          Text('${TextosPrato.gordura}: ${TextosPrato.gramas(a.gordura)}'),
          Text(
            '${a.kcal} kcal',
            semanticsLabel: '${TextosPrato.energia}: ${a.kcal} kcal',
          ),
        ],
      ),
      if (!a.premium && a.restantes != null) ...[
        const SizedBox(height: Espacos.s2),
        Text(TextosPrato.restantes(a.restantes!), style: texto.bodySmall),
      ],
      const SizedBox(height: Espacos.s4),
      BotaoAcao(
        texto: TextosPrato.registrar,
        onPressed: _salvando ? null : _registrar,
      ),
    ];
  }
}
