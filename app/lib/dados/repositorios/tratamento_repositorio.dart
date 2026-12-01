import 'dart:async';
import 'dart:convert';
import 'dart:developer' as dev;

import 'package:caneta_plus/dados/local/banco.dart';
import 'package:caneta_plus/dados/providers.dart';
import 'package:caneta_plus/dados/repositorios/conta_repositorio.dart';
import 'package:caneta_plus/dominio/modelos.dart';
import 'package:caneta_plus/dominio/onboarding.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Lê a linha do tratamento ativo de [pacienteId] no servidor (null se não
/// há).
typedef LerTratamentoAtivo = Future<Map<String, Object?>?> Function(
  String pacienteId,
);

/// Tratamento ativo guardado no aparelho (`Cache`, chave
/// `tratamento_ativo:<pacienteId>`), para a tela Caneta e os lembretes
/// funcionarem offline. JSON: id, medicamento, dose_texto, frequencia,
/// dia_semana, horario ("HH:MM"), inicio ("AAAA-MM-DD").
class TratamentoLocal {
  TratamentoLocal(this._banco);

  final BancoLocal _banco;

  static String chave(String pacienteId) => 'tratamento_ativo:$pacienteId';

  /// Normaliza uma linha de `tratamentos` (ou do onboarding) para o cache.
  static Map<String, Object?> paraCache(Map<String, Object?> linha) {
    final horario = '${linha['horario']}';
    return {
      'id': linha['id'],
      'medicamento': linha['medicamento'],
      'dose_texto': linha['dose_texto'],
      'frequencia': linha['frequencia'],
      'dia_semana': linha['dia_semana'],
      'horario': horario.length > 5 ? horario.substring(0, 5) : horario,
      'inicio': linha['inicio'],
    };
  }

  static Tratamento? deJson(String? texto) {
    if (texto == null) return null;
    final Object? j;
    try {
      j = jsonDecode(texto);
    } on FormatException {
      return null;
    }
    final d = DadosTratamento.fromJson(j);
    if (d == null) return null;
    if (d.frequencia == Frequencia.semanal && d.diaSemana == null) return null;
    return Tratamento(
      medicamento: d.medicamento,
      doseTexto: d.doseTexto,
      frequencia: d.frequencia,
      diaSemana: d.diaSemana,
      horario: d.horario,
      inicio: d.inicio,
    );
  }

  Future<void> gravar(String pacienteId, Map<String, Object?> linha) =>
      _banco.gravarCache(chave(pacienteId), jsonEncode(paraCache(linha)));

  Future<void> limpar(String pacienteId) =>
      _banco.apagarCache(chave(pacienteId));

  Future<Tratamento?> ler(String pacienteId) async =>
      deJson(await _banco.lerCache(chave(pacienteId)));

  Stream<Tratamento?> observar(String pacienteId) =>
      _banco.observarCache(chave(pacienteId)).map(deJson);

  /// Troca o cache pelo que está no servidor. Sem conexão (ou qualquer
  /// erro), mantém o que havia; sem tratamento ativo no servidor, apaga. Se
  /// [aindaAtual] diz que a conta mudou durante a leitura, não mexe em nada.
  Future<void> atualizar(
    String pacienteId,
    LerTratamentoAtivo ler, {
    bool Function()? aindaAtual,
  }) async {
    final Map<String, Object?>? linha;
    try {
      linha = await ler(pacienteId);
    } catch (e) {
      dev.log('Tratamento não atualizado: ${e.runtimeType}', name: 'caneta');
      return;
    }
    if (aindaAtual != null && !aindaAtual()) return;
    if (linha == null) {
      await limpar(pacienteId);
    } else {
      await gravar(pacienteId, linha);
    }
  }
}

/// Linha do tratamento ativo (sem `encerrado_em`) do paciente pedido.
LerTratamentoAtivo lerTratamentoAtivoSupabase(SupabaseClient cliente) =>
    (uid) async {
      final linhas = await cliente
          .from('tratamentos')
          .select(
            'id, medicamento, dose_texto, frequencia, dia_semana, horario, '
            'inicio',
          )
          .eq('paciente_id', uid)
          .isFilter('encerrado_em', null)
          .limit(1);
      return linhas.isEmpty ? null : linhas.first;
    };

final tratamentoLocalProvider = Provider<TratamentoLocal>(
  (ref) => TratamentoLocal(ref.watch(bancoLocalProvider)),
);

/// Lê o tratamento ativo no servidor. Preenchido em `main`.
final lerTratamentoAtivoProvider = Provider<LerTratamentoAtivo>(
  (ref) =>
      throw UnimplementedError('lerTratamentoAtivoProvider não configurado'),
);

/// Tratamento ativo do paciente logado, do cache local (null se não há).
/// Refeito a cada troca de conta ([pacienteIdAtualProvider]).
final tratamentoAtivoProvider = StreamProvider<Tratamento?>((ref) {
  final id = ref.watch(pacienteIdAtualProvider);
  if (id == null) return Stream.value(null);
  return ref.watch(tratamentoLocalProvider).observar(id);
});
