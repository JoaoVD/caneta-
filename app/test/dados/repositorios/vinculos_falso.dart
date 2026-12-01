import 'package:caneta_plus/dados/repositorios/vinculos_repositorio.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Erro do banco como o PostgREST entrega um `raise exception`.
PostgrestException erroDoBanco(String mensagem) =>
    PostgrestException(message: mensagem, code: 'P0001');

/// Remoto falso: médicos por código, vínculos ativos em memória e registro de
/// cada chamada. Pode falhar por método.
class VinculosRemotoFalso implements VinculosRemoto {
  /// Médicos verificados que o código encontra.
  final porCodigo = <String, MedicoVinculado>{};

  /// Vínculos ativos (o que `listar` devolve).
  final ativos = <MedicoVinculado>[];

  /// (código, versão do consentimento) de cada `vincular`.
  final vinculos = <(String, String)>[];
  final desvinculados = <String>[];
  var listagens = 0;

  Object? erroVincular;
  Object? erroDesvincular;
  Object? erroListar;

  @override
  Future<void> vincular(
    String codigo, {
    required String versaoConsentimento,
  }) async {
    if (erroVincular != null) throw erroVincular!;
    vinculos.add((codigo, versaoConsentimento));
    final m = porCodigo[codigo];
    if (m == null) {
      throw erroDoBanco('código inválido ou médico não verificado');
    }
    if (ativos.any((a) => a.medicoId == m.medicoId)) {
      throw erroDoBanco('médico já vinculado');
    }
    if (ativos.length >= 3) throw erroDoBanco('limite de 3 médicos');
    ativos.add(m);
  }

  @override
  Future<void> desvincular(String medicoId) async {
    if (erroDesvincular != null) throw erroDesvincular!;
    desvinculados.add(medicoId);
    final antes = ativos.length;
    ativos.removeWhere((a) => a.medicoId == medicoId);
    if (ativos.length == antes) throw erroDoBanco('vínculo não encontrado');
  }

  @override
  Future<List<MedicoVinculado>> listar() async {
    listagens++;
    if (erroListar != null) throw erroListar!;
    return List.of(ativos);
  }
}

MedicoVinculado medicoTeste(
  String id,
  String nome, {
  String especialidade = 'Endocrinologia',
  DateTime? retorno,
  DateTime? vinculadoEm,
  String status = 'verificado',
}) => MedicoVinculado(
  medicoId: id,
  nome: nome,
  especialidade: especialidade,
  status: status,
  proximoRetorno: retorno,
  vinculadoEm: vinculadoEm ?? DateTime.utc(2026, 11, 30, 12),
);
