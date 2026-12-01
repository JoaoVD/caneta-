import 'dart:developer' as dev;

import 'package:caneta_plus/dados/local/banco.dart';
import 'package:caneta_plus/dados/local/mescla_servidor.dart';
import 'package:caneta_plus/dados/sync/mapeamento.dart';
import 'package:caneta_plus/dados/sync/remoto.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Linhas de [tabela] do [paciente] com [coluna] >= [desde] (e < [antes],
/// se dado). Datas "AAAA-MM-DD"; instantes UTC ISO-8601.
class PedidoHistorico {
  const PedidoHistorico({
    required this.tabela,
    required this.paciente,
    required this.coluna,
    required this.desde,
    this.antes,
  });

  final String tabela;
  final String paciente;
  final String coluna;
  final String desde;
  final String? antes;
}

abstract class HistoricoRemoto {
  Future<List<Map<String, dynamic>>> buscar(PedidoHistorico pedido);
}

class HistoricoRemotoSupabase implements HistoricoRemoto {
  HistoricoRemotoSupabase(this._cliente);

  final SupabaseClient _cliente;

  @override
  Future<List<Map<String, dynamic>>> buscar(PedidoHistorico p) async {
    try {
      var consulta = _cliente
          .from(p.tabela)
          .select()
          .eq('paciente_id', p.paciente)
          .gte(p.coluna, p.desde);
      final antes = p.antes;
      if (antes != null) consulta = consulta.lt(p.coluna, antes);
      return await consulta;
    } catch (e) {
      throw classificarErro(e);
    }
  }
}

/// Quanto do histórico vem do servidor: o que as telas usam (adesão e
/// rodízio em 6 semanas, gráfico de peso em 12, água e sintomas de hoje).
const semanasAplicacoes = 6;
const semanasPesos = 12;

/// Baixa o histórico recente do paciente para o aparelho (reinstalação,
/// outro aparelho) e o mescla sem enfileirar nada.
class BaixarHistorico {
  BaixarHistorico(this._banco, this._remoto, {this._agora = DateTime.now});

  final BancoLocal _banco;
  final HistoricoRemoto _remoto;
  final DateTime Function() _agora;

  /// Devolve true se mesclou. Sem conexão (ou qualquer erro), ou se
  /// [aindaAtual] diz que a conta mudou durante a busca, não grava nada.
  Future<bool> call(String paciente, {bool Function()? aindaAtual}) async {
    final agora = _agora().toLocal();
    final hoje = DateTime(agora.year, agora.month, agora.day);
    final amanha = DateTime(hoje.year, hoje.month, hoje.day + 1);
    final pesosDesde = DateTime(
      hoje.year,
      hoje.month,
      hoje.day - semanasPesos * 7,
    );
    PedidoHistorico pedido(
      String tabela,
      String coluna,
      String desde, [
      String? antes,
    ]) => PedidoHistorico(
      tabela: tabela,
      paciente: paciente,
      coluna: coluna,
      desde: desde,
      antes: antes,
    );
    final List<List<Map<String, dynamic>>> linhas;
    try {
      linhas = await Future.wait([
        _remoto.buscar(
          pedido(
            NomeTabela.aplicacoes,
            'aplicada_em',
            instanteServidor(
              agora.subtract(const Duration(days: semanasAplicacoes * 7)),
            ),
          ),
        ),
        _remoto.buscar(
          pedido(NomeTabela.pesos, 'medido_em', dataServidor(pesosDesde)),
        ),
        _remoto.buscar(
          pedido(
            NomeTabela.agua,
            'registrado_em',
            instanteServidor(hoje),
            instanteServidor(amanha),
          ),
        ),
        _remoto.buscar(
          pedido(
            NomeTabela.sintomas,
            'dia',
            dataServidor(hoje),
            dataServidor(amanha),
          ),
        ),
      ]);
    } catch (e) {
      dev.log('Histórico não baixado: ${e.runtimeType}', name: 'caneta.sync');
      return false;
    }
    if (aindaAtual != null && !aindaAtual()) return false;
    final [aplicacoes, pesos, agua, sintomas] = linhas;
    try {
      await _banco.transaction(() async {
        for (final l in aplicacoes) {
          await _banco.mesclarAplicacao(aplicacaoDoServidor(l, paciente));
        }
        for (final l in pesos) {
          await _banco.mesclarPeso(pesoDoServidor(l, paciente));
        }
        for (final l in agua) {
          await _banco.mesclarAgua(aguaDoServidor(l, paciente));
        }
        for (final l in sintomas) {
          await _banco.mesclarSintoma(sintomaDoServidor(l, paciente));
        }
      });
    } catch (e) {
      dev.log('Histórico não mesclado: ${e.runtimeType}', name: 'caneta.sync');
      return false;
    }
    return true;
  }
}
