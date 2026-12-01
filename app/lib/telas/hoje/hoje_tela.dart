import 'package:caneta_plus/dados/conexao.dart';
import 'package:caneta_plus/dados/local/banco.dart';
import 'package:caneta_plus/dados/providers.dart';
import 'package:caneta_plus/dados/repositorios/perfil_repositorio.dart';
import 'package:caneta_plus/dados/repositorios/registros_repositorio.dart';
import 'package:caneta_plus/dados/repositorios/tratamento_repositorio.dart';
import 'package:caneta_plus/dominio/datas.dart';
import 'package:caneta_plus/dominio/formatos.dart';
import 'package:caneta_plus/dominio/modelos.dart';
import 'package:caneta_plus/dominio/proxima_aplicacao.dart';
import 'package:caneta_plus/dominio/rodizio.dart';
import 'package:caneta_plus/telas/agua/adicionar_agua.dart';
import 'package:caneta_plus/telas/caneta/caneta_tela.dart';
import 'package:caneta_plus/telas/caneta/registrar_aplicacao_folha.dart';
import 'package:caneta_plus/telas/comum/barra_navegacao.dart';
import 'package:caneta_plus/telas/comum/cartao.dart';
import 'package:caneta_plus/telas/comum/logo_caneta.dart';
import 'package:caneta_plus/telas/hoje/cartao_agua_hoje.dart';
import 'package:caneta_plus/telas/hoje/cartoes_rotina_hoje.dart';
import 'package:caneta_plus/telas/hoje/hoje_cartoes.dart';
import 'package:caneta_plus/telas/hoje/textos_hoje.dart';
import 'package:caneta_plus/tema/tokens.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

export 'package:caneta_plus/telas/hoje/textos_hoje.dart';

/// Lembrete de peso a partir de quantos dias desde o último registro.
const _diasLembretePeso = 7;

/// Tela inicial ("Main" aprovada). Sintomas, Peso e Água mantêm a Hoje na pilha.
class HojeTela extends ConsumerWidget {
  const HojeTela({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final agora = ref.watch(relogioProvider)();
    final tratamento = ref.watch(tratamentoAtivoProvider);
    final aplicacoes = ref.watch(aplicacoesProvider);
    final pesos = ref.watch(pesosProvider);
    final resumoAgua = resumoAguaDeHoje(ref);
    final t = tratamento.value;
    final ultimoPeso = pesos.value?.firstOrNull?.medidoEm;
    final lembrarPeso =
        pesos.hasValue &&
        (ultimoPeso == null ||
            diasDesde(ultimoPeso, agora) >= _diasLembretePeso);

    return Scaffold(
      bottomNavigationBar: const BarraNavegacao(indiceAtual: 0),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            Espacos.s4,
            Espacos.s6,
            Espacos.s4,
            Espacos.s4,
          ),
          children: [
            _Cabecalho(
              nome: primeiroNome(ref.watch(nomePerfilProvider).value),
              data: TextosHoje.data(
                agora,
                t == null ? null : semanaDoTratamento(t.inicio, agora),
              ),
            ),
            if (ref.watch(avisoSemConexaoProvider)) ...[
              const SizedBox(height: Espacos.s3),
              const AvisoSemConexao(),
            ],
            const SizedBox(height: Espacos.s3),
            if (!tratamento.hasValue || !aplicacoes.hasValue)
              const _Carregando()
            else if (t == null)
              CartaoCaneta(
                child: Text(
                  TextosCaneta.semTratamento,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
              )
            else
              _proxima(context, t, aplicacoes.value!, agora),
            const SizedBox(height: Espacos.s3),
            if (resumoAgua == null)
              const _Carregando()
            else
              ResumoHabitosHoje(
                hoje: agora,
                agua: CartaoAgua(
                  resumo: resumoAgua,
                  aoAdicionar: () => adicionarAgua(context, ref, 250),
                  aoAbrir: () => context.push('/agua'),
                ),
              ),
            const SizedBox(height: Espacos.s3),
            CartaoSintomas(aoTocar: () => context.push('/sintomas')),
            if (lembrarPeso) ...[
              const SizedBox(height: Espacos.s3),
              CartaoLembretePeso(aoTocar: () => context.push('/peso')),
            ],
          ],
        ),
      ),
    );
  }

  Widget _proxima(
    BuildContext context,
    Tratamento t,
    List<Aplicacao> aplicacoes,
    DateTime agora,
  ) {
    final prevista = proximaAplicacao(
      t,
      agora: agora,
      ultimaAplicacao: aplicacoes.firstOrNull?.aplicadaEm,
    );
    final sugerido = proximoLocal([for (final a in aplicacoes) a.local]);
    return CartaoProximaAplicacao(
      prevista: prevista,
      atrasada: prevista.isBefore(agora),
      sugerido: sugerido,
      aoRegistrar: () =>
          abrirRegistroAplicacao(context, tratamento: t, sugerido: sugerido),
    );
  }
}

class _Cabecalho extends StatelessWidget {
  const _Cabecalho({required this.nome, required this.data});

  final String? nome;
  final String data;

  @override
  Widget build(BuildContext context) {
    final texto = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(data, style: texto.bodySmall),
              const SizedBox(height: Espacos.s1),
              Semantics(
                header: true,
                child: Text(TextosHoje.ola(nome), style: texto.headlineSmall),
              ),
            ],
          ),
        ),
        const SizedBox(width: Espacos.s2),
        const LogoCaneta(),
      ],
    );
  }
}

class _Carregando extends StatelessWidget {
  const _Carregando();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.all(Espacos.s4),
    child: Center(
      child: CircularProgressIndicator(semanticsLabel: 'Carregando'),
    ),
  );
}
