import 'dart:developer' as dev;

import 'package:caneta_plus/dados/local/banco.dart';
import 'package:caneta_plus/dados/providers.dart';
import 'package:caneta_plus/dados/repositorios/conteudo_repositorio.dart';
import 'package:caneta_plus/dados/repositorios/registros_repositorio.dart';
import 'package:caneta_plus/dominio/alarmes.dart';
import 'package:caneta_plus/dominio/datas.dart';
import 'package:caneta_plus/dominio/formatos.dart';
import 'package:caneta_plus/telas/comum/abrir_link.dart';
import 'package:caneta_plus/telas/comum/botoes.dart';
import 'package:caneta_plus/telas/comum/cartao.dart';
import 'package:caneta_plus/telas/sintomas/sintomas_componentes.dart';
import 'package:caneta_plus/tema/tokens.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Textos da tela aprovada "Sintomas" (`design/telas/Sintomas.dc.html`).
abstract final class TextosSintomas {
  static const titulo = 'Como você está?';
  static const legenda = '0 = nada · 1 = leve · 2 = moderado · 3 = forte';
  static const modoNausea = ' Quer trocar o cardápio pelo modo dia de náusea?';
  static const salvar = 'Salvar registro';

  /// "Náusea moderada hoje." (2) ou "Náusea forte hoje." (3).
  static String nauseaHoje(int n) =>
      'Náusea ${n >= 3 ? 'forte' : 'moderada'} hoje.';

  // Fora da tela aprovada (retornos de ação).
  static const salvo = 'Registro salvo.';
  static const erroSalvar = 'Não foi possível salvar. Tente de novo.';
  static const semTelefone =
      'Não foi possível abrir o telefone. Ligue para o 192.';
}

/// Sintomas na ordem da tela: código (prefixo das chaves) e nome.
const _sintomas = [
  ('nausea', 'Náusea'),
  ('vomito', 'Vômito'),
  ('intestino_preso', 'Intestino preso'),
  ('azia', 'Azia'),
  ('cansaco', 'Cansaço'),
  ('tontura', 'Tontura'),
  ('falta_apetite', 'Falta de apetite'),
  ('diarreia', 'Diarreia'),
];

class SintomasTela extends ConsumerWidget {
  const SintomasTela({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hoje = ref.watch(sintomaDeHojeProvider);
    return Scaffold(
      body: SafeArea(
        child: hoje.hasValue || hoje.hasError
            ? _Formulario(inicial: hoje.value)
            : const Center(
                child: CircularProgressIndicator(semanticsLabel: 'Carregando'),
              ),
      ),
    );
  }
}

class _Formulario extends ConsumerStatefulWidget {
  const _Formulario({required this.inicial});

  /// Registro de hoje já salvo (editar substitui).
  final Sintoma? inicial;

  @override
  ConsumerState<_Formulario> createState() => _FormularioState();
}

class _FormularioState extends ConsumerState<_Formulario> {
  late final Map<String, int?> _valores;
  late final Set<String> _alarmes;
  var _salvando = false;

  @override
  void initState() {
    super.initState();
    final s = widget.inicial;
    _valores = {
      'nausea': s?.nausea,
      'vomito': s?.vomito,
      'intestino_preso': s?.intestinoPreso,
      'azia': s?.azia,
      'cansaco': s?.cansaco,
      'tontura': s?.tontura,
      'falta_apetite': s?.faltaApetite,
      'diarreia': s?.diarreia,
    };
    _alarmes = {...?s?.alarmes};
  }

  bool get _temAlgo =>
      widget.inicial != null ||
      _alarmes.isNotEmpty ||
      _valores.values.any((v) => v != null);

  void _aviso(String texto) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(texto)));

  Future<void> _ligar() async {
    var abriu = false;
    try {
      abriu = await ref.read(abrirLinkProvider)(Uri.parse('tel:192'));
    } catch (e) {
      dev.log('Telefone não abriu: ${e.runtimeType}', name: 'caneta');
    }
    if (!abriu && mounted) _aviso(TextosSintomas.semTelefone);
  }

  Future<void> _salvar(List<SinalAlarme> sinais) async {
    setState(() => _salvando = true);
    // Só códigos da lista atual: o servidor recusa códigos desconhecidos.
    final alarmes = [
      for (final s in sinais)
        if (_alarmes.contains(s.codigo)) s.codigo,
    ];
    try {
      await ref
          .read(registrosRepositorioProvider)
          .registrarSintoma(
            dia: soData(ref.read(relogioProvider)()),
            nausea: _valores['nausea'],
            vomito: _valores['vomito'],
            intestinoPreso: _valores['intestino_preso'],
            azia: _valores['azia'],
            cansaco: _valores['cansaco'],
            tontura: _valores['tontura'],
            faltaApetite: _valores['falta_apetite'],
            diarreia: _valores['diarreia'],
            alarmes: alarmes,
            nota: widget.inicial?.nota,
          );
      if (mounted) _aviso(TextosSintomas.salvo);
    } catch (e) {
      dev.log('Sintoma não salvo: ${e.runtimeType}', name: 'caneta');
      if (mounted) _aviso(TextosSintomas.erroSalvar);
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final texto = Theme.of(context).textTheme;
    // Enquanto a cópia local carrega, a lista embutida: o alarme nunca falta.
    final sinais =
        ref.watch(sinaisAlarmeProvider).value ?? sinaisAlarmeEmbutidos;
    final nausea = _valores['nausea'];
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        Espacos.s4,
        Espacos.s6,
        Espacos.s4,
        Espacos.s6,
      ),
      children: [
        Text(
          formatarDataPorExtenso(ref.watch(relogioProvider)()),
          style: texto.bodySmall,
        ),
        Semantics(
          header: true,
          child: Text(TextosSintomas.titulo, style: texto.headlineSmall),
        ),
        const SizedBox(height: Espacos.s1),
        Text(TextosSintomas.legenda, style: texto.bodySmall),
        const SizedBox(height: Espacos.s3),
        CartaoCaneta(
          child: Column(
            children: [
              for (final (i, (codigo, nome)) in _sintomas.indexed) ...[
                if (i > 0) const Divider(height: 1, color: Cores.border),
                EscalaSintoma(
                  codigo: codigo,
                  nome: nome,
                  valor: _valores[codigo],
                  aoEscolher: (n) => setState(() => _valores[codigo] = n),
                ),
              ],
            ],
          ),
        ),
        if (sugerirModoNausea(nausea)) ...[
          const SizedBox(height: Espacos.s3),
          _CartaoModoNausea(intensidade: nausea!),
        ],
        const SizedBox(height: Espacos.s3),
        BlocoAlarmes(
          sinais: sinais,
          marcados: _alarmes,
          aoMarcar: (codigo, marcado) => setState(
            () => marcado ? _alarmes.add(codigo) : _alarmes.remove(codigo),
          ),
          aoLigar: _ligar,
        ),
        const SizedBox(height: Espacos.s6),
        BotaoPrincipal(
          texto: TextosSintomas.salvar,
          onPressed: _temAlgo && !_salvando ? () => _salvar(sinais) : null,
        ),
      ],
    );
  }
}

/// O cardápio oferece a troca quando o paciente confirma o modo náusea.
class _CartaoModoNausea extends StatelessWidget {
  const _CartaoModoNausea({required this.intensidade});

  final int intensidade;

  @override
  Widget build(BuildContext context) {
    final texto = Theme.of(context).textTheme;
    return Material(
      color: Cores.primaryTint,
      borderRadius: BorderRadius.circular(Raios.md),
      child: InkWell(
        borderRadius: BorderRadius.circular(Raios.md),
        onTap: () => context.push('/comer?nausea=1'),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: Espacos.s4,
              vertical: Espacos.s3,
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.dark_mode_outlined,
                  color: Cores.primaryStrong,
                ),
                const SizedBox(width: Espacos.s3),
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: TextosSintomas.nauseaHoje(intensidade),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const TextSpan(text: TextosSintomas.modoNausea),
                      ],
                    ),
                    style: texto.bodyLarge,
                  ),
                ),
                const Icon(Icons.chevron_right, color: Cores.primaryStrong),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
