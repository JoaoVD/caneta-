import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../dominio/rotina.dart';
import '../../dominio/sugestao.dart';
import '../conexao.dart';
import '../local/banco.dart';
import '../providers.dart';
import 'conta_repositorio.dart';
import 'rotina_repositorio.dart';

/// `sugestao_do_momento(p_estado)` no servidor.
typedef LerSugestao = Future<JsonRotina> Function(String estado);

final lerSugestaoProvider = Provider<LerSugestao?>((ref) => null);

LerSugestao lerSugestaoSupabase(SupabaseClient cliente) => (estado) async {
  final resposta = await cliente.rpc(
    'sugestao_do_momento',
    params: {'p_estado': estado},
  );
  return Map<String, dynamic>.from(resposta as Map);
};

/// Cache da última resposta: `sugestao:<paciente>:<estado>`.
String chaveSugestao(String paciente, EstadoAgora estado) =>
    'sugestao:$paciente:${estado.codigo}';

/// Sem conexão e sem resposta guardada para esse estado.
class SemSugestaoOffline implements Exception {
  const SemSugestaoOffline();
}

/// Busca a sugestão do momento e guarda a última de cada estado, para
/// funcionar sem conexão.
class SugestaoRepositorio {
  SugestaoRepositorio(this._banco, this._ler, this._usuario, this._agora);

  final BancoLocal _banco;
  final LerSugestao _ler;
  final String? Function() _usuario;
  final DateTime Function() _agora;

  Future<SugestaoDoMomento?> ler(
    String paciente,
    EstadoAgora estado, {
    bool offline = false,
  }) async {
    final chave = chaveSugestao(paciente, estado);
    if (!offline) {
      try {
        final dados = await _ler(estado.codigo);
        if (_usuario() != paciente) return null;
        await _banco.gravarCache(chave, jsonEncode(dados));
        return SugestaoDoMomento(dados);
      } catch (_) {
        if (_usuario() != paciente) return null;
        if (await _banco.lerCache(chave) == null) rethrow;
      }
    }
    final texto = await _banco.lerCache(chave);
    if (texto == null) throw const SemSugestaoOffline();
    final dados = Map<String, dynamic>.from(jsonDecode(texto) as Map);
    final hoje = chaveDia(_agora());
    if (dados['dia'] != hoje) {
      // Ideias de outro dia ainda servem; o que foi comido, não.
      dados
        ..['dia'] = hoje
        ..['proteina_hoje'] = 0
        ..['registros_hoje'] = <JsonRotina>[];
    }
    return SugestaoDoMomento(dados);
  }
}

/// Como a pessoa disse que está agora (começa em "Bem").
class EstadoAgoraControlador extends Notifier<EstadoAgora> {
  @override
  EstadoAgora build() => EstadoAgora.bem;

  void escolher(EstadoAgora estado) => state = estado;
}

final estadoAgoraProvider =
    NotifierProvider<EstadoAgoraControlador, EstadoAgora>(
      EstadoAgoraControlador.new,
    );

/// Sugestão do momento para o estado; null sem conta ou sem servidor.
final sugestaoProvider = FutureProvider.autoDispose
    .family<SugestaoDoMomento?, EstadoAgora>((ref, estado) async {
      final ler = ref.watch(lerSugestaoProvider);
      final paciente = ref.watch(pacienteIdAtualProvider);
      if (ler == null || paciente == null) return null;
      // Só a mudança de online para offline (e de volta) refaz o pedido.
      final offline = ref.watch(
        semConexaoProvider.select((s) => s.value == true),
      );
      final repo = SugestaoRepositorio(
        ref.watch(bancoLocalProvider),
        ler,
        ref.watch(usuarioAtualProvider),
        ref.watch(relogioProvider),
      );
      return repo.ler(paciente, estado, offline: offline);
    });

/// Registros de refeição feitos no aparelho nesta semana (ainda não enviados
/// ou mais novos que os do servidor).
final registrosLocaisDaSemanaProvider = StreamProvider.autoDispose<JsonRotina>((
  ref,
) {
  final paciente = ref.watch(pacienteIdAtualProvider);
  if (paciente == null) return Stream.value({});
  final semana = chaveDia(inicioSemana(ref.watch(relogioProvider)()));
  return ref
      .watch(bancoLocalProvider)
      .observarCache(chaveRotinaLocal(paciente, semana))
      .map(
        (texto) => texto == null
            ? <String, dynamic>{}
            : Map<String, dynamic>.from(jsonDecode(texto) as Map),
      );
});
