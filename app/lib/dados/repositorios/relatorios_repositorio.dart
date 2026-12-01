import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../dominio/rotina.dart';
import 'conta_repositorio.dart';

typedef PedidoRelatorio = ({bool mensal, String periodo});

class RelatoriosRepositorio {
  RelatoriosRepositorio(this._cliente);

  final SupabaseClient _cliente;

  Future<JsonRotina?> ler(String paciente, PedidoRelatorio pedido) async {
    final premium = await _cliente.rpc(
      'e_premium',
      params: {'p_paciente': paciente},
    );
    if (premium != true) return null;
    final resposta = await _cliente.rpc(
      pedido.mensal ? 'relatorio_mensal' : 'relatorio_diario',
      params: {
        'p_paciente': paciente,
        pedido.mensal ? 'p_mes' : 'p_dia': pedido.periodo,
      },
    );
    return Map<String, dynamic>.from(resposta as Map);
  }

  Future<Set<String>> autorizados() async {
    final resposta = await _cliente.rpc('habitos_medicos_autorizados');
    return (resposta as List).cast<String>().toSet();
  }

  Future<void> autorizar(String medico, bool autorizar) async {
    await _cliente.rpc(
      'autorizar_habitos_medico',
      params: {'p_medico': medico, 'p_autorizar': autorizar},
    );
  }
}

final relatoriosRepositorioProvider = Provider<RelatoriosRepositorio?>(
  (ref) => null,
);

final relatorioProvider = FutureProvider.autoDispose
    .family<JsonRotina?, PedidoRelatorio>((ref, pedido) async {
      final repo = ref.watch(relatoriosRepositorioProvider);
      final paciente = ref.watch(pacienteIdAtualProvider);
      if (paciente == null || repo == null) return null;
      return repo.ler(paciente, pedido);
    });

final habitosAutorizadosProvider = FutureProvider.autoDispose<Set<String>>((
  ref,
) async {
  final paciente = ref.watch(pacienteIdAtualProvider);
  final repo = ref.watch(relatoriosRepositorioProvider);
  if (paciente == null || repo == null) return {};
  return repo.autorizados();
});
