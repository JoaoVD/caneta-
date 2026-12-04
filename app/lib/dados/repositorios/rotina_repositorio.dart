import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../dominio/rotina.dart';
import '../../dominio/series_treino.dart';
import '../conexao.dart';
import '../local/banco.dart';
import '../providers.dart';
import 'conta_repositorio.dart';

typedef LerRotina = Future<JsonRotina> Function(String dia);

final lerRotinaProvider = Provider<LerRotina?>((ref) => null);

LerRotina lerRotinaSupabase(SupabaseClient cliente) => (dia) async {
  final resposta = await cliente.rpc('rotina_semanal', params: {'p_dia': dia});
  return Map<String, dynamic>.from(resposta as Map);
};

String _chave(String paciente, String semana) => 'rotina:$paciente:$semana';
JsonRotina _decodificar(String? texto) => texto == null
    ? <String, dynamic>{}
    : Map<String, dynamic>.from(jsonDecode(texto) as Map);

final rotinaServidorProvider = FutureProvider.autoDispose
    .family<JsonRotina, String>((ref, semana) async {
      final ler = ref.watch(lerRotinaProvider);
      final paciente = ref.watch(pacienteIdAtualProvider);
      if (ler == null || paciente == null) return {'premium': false};
      final offline = ref.watch(semConexaoProvider).value == true;
      final banco = ref.watch(bancoLocalProvider);
      final usuario = ref.watch(usuarioAtualProvider);
      final agora = ref.watch(relogioProvider)();
      final chave = '${_chave(paciente, semana)}:servidor';
      try {
        if (!offline) {
          final dados = await ler(semana);
          if (usuario() != paciente) return {'premium': false};
          if (dados['premium'] == true) {
            await banco.gravarCache(chave, jsonEncode(dados));
          } else {
            await banco.apagarCache(chave);
          }
          return dados;
        }
      } catch (_) {
        final anterior = await banco.lerCache(chave);
        if (anterior == null) rethrow;
      }
      final dados = _decodificar(await banco.lerCache(chave));
      final validade = DateTime.tryParse('${dados['premium_ate']}');
      if (usuario() != paciente ||
          validade == null ||
          !validade.isAfter(agora)) {
        if (offline) throw StateError('Plano indisponível sem conexão');
        return {'premium': false};
      }
      return dados;
    });

final _rotinaLocalProvider = StreamProvider.autoDispose
    .family<JsonRotina, String>((ref, semana) {
      final paciente = ref.watch(pacienteIdAtualProvider);
      if (paciente == null || ref.watch(lerRotinaProvider) == null) {
        return Stream.value({});
      }
      return ref
          .watch(bancoLocalProvider)
          .observarCache('${_chave(paciente, semana)}:local')
          .map(_decodificar);
    });

final rotinaProvider = Provider.autoDispose
    .family<AsyncValue<RotinaSemanal>, String>((ref, semana) {
      final locais = ref.watch(_rotinaLocalProvider(semana)).value ?? {};
      return ref
          .watch(rotinaServidorProvider(semana))
          .whenData((dados) => RotinaSemanal(dados, locais));
    });

final registrosRotinaProvider = Provider<RegistrosRotina>(
  (ref) => RegistrosRotina(
    ref.watch(bancoLocalProvider),
    ref.watch(usuarioAtualProvider),
    ref.watch(relogioProvider),
    ref.watch(aposRegistroProvider),
  ),
);

class RegistrosRotina {
  RegistrosRotina(this._banco, this._usuario, this._agora, this._aposRegistro);

  final BancoLocal _banco;
  final String? Function() _usuario;
  final DateTime Function() _agora;
  final void Function() _aposRegistro;

  Future<void> modoNausea(DateTime dia, bool ativo) =>
      _preferencia(dia, 'nausea:${chaveDia(dia)}', ativo);

  Future<void> trocar(
    DateTime dia,
    MomentoRefeicao momento,
    Receita receita,
    bool leve,
  ) => _preferencia(
    dia,
    'troca:${chaveDia(dia)}:${momento.codigo}:$leve',
    receita.codigo,
  );

  Future<void> _preferencia(DateTime dia, String campo, Object valor) async {
    final paciente = _usuario();
    if (paciente == null) return;
    final chave = '${_chave(paciente, chaveDia(inicioSemana(dia)))}:local';
    await _banco.transaction(() async {
      if (_usuario() != paciente) return;
      final locais = _decodificar(await _banco.lerCache(chave));
      await _banco.gravarCache(chave, jsonEncode({...locais, campo: valor}));
    });
  }

  Future<void> refeicao(
    DateTime dia,
    MomentoRefeicao momento,
    String resultado, {
    Receita? receita,
    int proteina = 0,
    int? meta,
  }) => _registrar(
    dia,
    'refeicao:${chaveDia(dia)}:${momento.codigo}',
    NomeTabela.refeicoes,
    {
      'momento': momento.codigo,
      'resultado': resultado,
      'receita_codigo': receita?.codigo,
      'proteina_g': receita?.proteina ?? proteina,
      'meta_g': meta,
    },
  );

  Future<void> treino(
    DateTime dia,
    String resultado, {
    List<SerieRealizada>? series,
  }) => _registrar(dia, 'treino:${chaveDia(dia)}', NomeTabela.treinos, {
    'resultado': resultado,
    if (series != null)
      'series_realizadas': series.map((s) => s.toJson()).toList(),
  });

  Future<void> _registrar(
    DateTime dia,
    String campo,
    String tabela,
    JsonRotina dados,
  ) async {
    final paciente = _usuario();
    final agora = _agora();
    if (paciente == null || chaveDia(dia).compareTo(chaveDia(agora)) > 0) {
      throw StateError('Registro indisponível');
    }
    final chave = '${_chave(paciente, chaveDia(inicioSemana(dia)))}:local';
    final id = const Uuid().v5(
      Namespace.url.value,
      'https://canetaplus.com.br/$paciente/$campo',
    );
    await _banco.transaction(() async {
      if (_usuario() != paciente) throw StateError('Conta alterada');
      final locais = _decodificar(await _banco.lerCache(chave));
      final linha = {
        ...dados,
        'id': id,
        'paciente_id': paciente,
        'dia': chaveDia(dia),
        'atualizado_em': agora.toUtc().toIso8601String(),
      };
      await _banco.salvarRegistroRotina(tabela, id, paciente, linha);
      await _banco.gravarCache(chave, jsonEncode({...locais, campo: linha}));
    });
    _aposRegistro();
  }
}
