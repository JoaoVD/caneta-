import 'package:caneta_plus/dados/sync/historico.dart';

/// Remoto falso: guarda os pedidos e devolve as linhas de cada tabela.
class HistoricoRemotoFalso implements HistoricoRemoto {
  final linhas = <String, List<Map<String, dynamic>>>{};
  final pedidos = <PedidoHistorico>[];
  Object? erro;

  @override
  Future<List<Map<String, dynamic>>> buscar(PedidoHistorico pedido) async {
    pedidos.add(pedido);
    if (erro != null) throw erro!;
    return linhas[pedido.tabela] ?? const [];
  }
}
