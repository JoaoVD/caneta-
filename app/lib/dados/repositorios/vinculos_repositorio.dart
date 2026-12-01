import 'dart:convert';
import 'dart:developer' as dev;

import 'package:caneta_plus/dados/local/banco.dart';
import 'package:caneta_plus/dados/providers.dart';
import 'package:caneta_plus/dados/repositorios/conta_repositorio.dart';
import 'package:caneta_plus/dados/repositorios/retorno_local.dart';
import 'package:caneta_plus/dados/sync/remoto.dart';
import 'package:caneta_plus/notificacoes/lembretes_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Versão do texto de consentimento de compartilhamento com o médico
/// (`textoConsentimentoMedico`), registrada a cada vínculo.
const versaoConsentimentoCompartilhar = 'compartilhar-2026-11-30';

/// Médico com vínculo ativo e CRM verificado.
class MedicoVinculado {
  const MedicoVinculado({
    required this.medicoId,
    required this.nome,
    required this.especialidade,
    required this.vinculadoEm,
    this.proximoRetorno,
  });

  final String medicoId;
  final String nome;
  final String especialidade;

  /// Data local (só o dia) marcada pelo médico; null se não há.
  final DateTime? proximoRetorno;
  final DateTime vinculadoEm;

  Map<String, Object?> toJson() => {
    'medico_id': medicoId,
    'nome': nome,
    'especialidade': especialidade,
    'proximo_retorno': proximoRetorno == null
        ? null
        : RetornoLocal.paraTexto(proximoRetorno!),
    'vinculado_em': vinculadoEm.toUtc().toIso8601String(),
  };

  static MedicoVinculado? fromJson(Object? j) {
    if (j is! Map) return null;
    final id = j['medico_id'];
    final nome = j['nome'];
    final especialidade = j['especialidade'];
    final em = DateTime.tryParse('${j['vinculado_em']}');
    if (id is! String || nome is! String || especialidade is! String) {
      return null;
    }
    if (em == null) return null;
    return MedicoVinculado(
      medicoId: id,
      nome: nome,
      especialidade: especialidade,
      proximoRetorno: RetornoLocal.deTexto(j['proximo_retorno'] as String?),
      vinculadoEm: em,
    );
  }
}

/// Erro do vínculo com mensagem pronta para a tela.
class ErroVinculo implements Exception {
  const ErroVinculo(this.mensagem);

  const ErroVinculo.semConexao()
    : mensagem = 'Sem conexão. Tente de novo quando estiver online.';

  const ErroVinculo.generico()
    : mensagem = 'Não foi possível concluir. Tente de novo.';

  final String mensagem;

  @override
  String toString() => 'ErroVinculo: $mensagem';
}

/// Mensagens do banco mostradas como estão, com a primeira letra maiúscula.
const _mensagensDoBanco = [
  'código inválido ou médico não verificado',
  'médico já vinculado',
  'limite de 3 médicos',
];

ErroVinculo _converter(Object e) {
  if (e is ErroVinculo) return e;
  if (e is PostgrestException) {
    for (final m in _mensagensDoBanco) {
      if (e.message.contains(m)) {
        return ErroVinculo(m[0].toUpperCase() + m.substring(1));
      }
    }
  }
  // Falha de programa (Error) nunca vira "sem conexão"; exceções de rede
  // (SocketException, ClientException, 5xx…) sim.
  return e is! Error && classificarErro(e) is ErroRede
      ? const ErroVinculo.semConexao()
      : const ErroVinculo.generico();
}

/// Chamadas ao servidor (erros chegam crus; o repositório converte).
abstract class VinculosRemoto {
  /// `vincular_medico(p_codigo, p_versao_consentimento)`.
  Future<void> vincular(String codigo, {required String versaoConsentimento});

  /// `desvincular_medico(p_medico)`.
  Future<void> desvincular(String medicoId);

  /// Vínculos ativos do paciente logado com médicos verificados.
  Future<List<MedicoVinculado>> listar();
}

class VinculosRemotoSupabase implements VinculosRemoto {
  VinculosRemotoSupabase(this._cliente);

  final SupabaseClient _cliente;

  @override
  Future<void> vincular(String codigo, {required String versaoConsentimento}) =>
      _cliente.rpc(
        'vincular_medico',
        params: {
          'p_codigo': codigo,
          'p_versao_consentimento': versaoConsentimento,
        },
      );

  @override
  Future<void> desvincular(String medicoId) =>
      _cliente.rpc('desvincular_medico', params: {'p_medico': medicoId});

  /// RLS: o paciente lê os próprios vínculos e, com vínculo ativo, a linha
  /// de `medicos` e o `perfis` do médico (`paciente_ve_medico`).
  @override
  Future<List<MedicoVinculado>> listar() async {
    final uid = _cliente.auth.currentUser?.id;
    if (uid == null) throw const ErroVinculo.generico();
    final linhas = await _cliente
        .from('vinculos')
        .select(
          'medico_id, proximo_retorno, criado_em, '
          'medicos!inner(especialidade, status, perfis!inner(nome))',
        )
        .eq('paciente_id', uid)
        .eq('ativo', true)
        .eq('medicos.status', 'verificado')
        .order('criado_em');
    return [
      for (final l in linhas)
        ?MedicoVinculado.fromJson({
          'medico_id': l['medico_id'],
          'nome': (l['medicos'] as Map?)?['perfis']?['nome'],
          'especialidade': (l['medicos'] as Map?)?['especialidade'],
          'proximo_retorno': l['proximo_retorno'],
          'vinculado_em': l['criado_em'],
        }),
    ];
  }
}

/// Médicos do paciente: vincular, desvincular e a lista guardada no aparelho
/// (`Cache`, chave `medicos:<pacienteId>`), que funciona offline. A cada
/// lista nova, guarda o retorno mais próximo ([RetornoLocal]) e, se mudou,
/// reagenda os lembretes.
class VinculosRepositorio {
  VinculosRepositorio({
    required this._banco,
    required this._remoto,
    required this._pacienteId,
    required this._reagendar,
    this._agora = DateTime.now,
  });

  final BancoLocal _banco;
  final VinculosRemoto _remoto;
  final String? _pacienteId;
  final Future<void> Function() _reagendar;
  final DateTime Function() _agora;

  static String chave(String pacienteId) => 'medicos:$pacienteId';

  static List<MedicoVinculado> _deJson(String? texto) {
    if (texto == null) return const [];
    try {
      final j = jsonDecode(texto);
      if (j is! List) return const [];
      return [for (final item in j) ?MedicoVinculado.fromJson(item)];
    } on FormatException {
      return const [];
    }
  }

  /// Lista guardada, a cada mudança (vazia sem paciente).
  Stream<List<MedicoVinculado>> medicos() {
    final id = _pacienteId;
    if (id == null) return Stream.value(const []);
    return _banco.observarCache(chave(id)).map(_deJson);
  }

  /// Vincula pelo código, com o consentimento de compartilhamento.
  /// Lança [ErroVinculo].
  Future<void> vincular(String codigo) async {
    if (_pacienteId == null) throw const ErroVinculo.generico();
    try {
      await _remoto.vincular(
        codigo.trim(),
        versaoConsentimento: versaoConsentimentoCompartilhar,
      );
    } catch (e) {
      throw _converter(e);
    }
    await atualizar();
  }

  /// Desfaz o vínculo (já desfeito conta como feito). Lança [ErroVinculo].
  Future<void> desvincular(String medicoId) async {
    final id = _pacienteId;
    if (id == null) throw const ErroVinculo.generico();
    try {
      await _remoto.desvincular(medicoId);
    } on PostgrestException catch (e) {
      if (!e.message.contains('vínculo não encontrado')) throw _converter(e);
    } catch (e) {
      throw _converter(e);
    }
    // Tira já da lista guardada: vale mesmo se a atualização falhar.
    final restantes = _deJson(await _banco.lerCache(chave(id)))
        .where((m) => m.medicoId != medicoId)
        .toList();
    await _guardar(id, restantes);
    await atualizar();
  }

  /// Busca a lista no servidor e guarda. Sem conexão (ou qualquer erro),
  /// mantém a guardada e devolve false.
  Future<bool> atualizar() async {
    final id = _pacienteId;
    if (id == null) return false;
    final List<MedicoVinculado> lista;
    try {
      lista = await _remoto.listar();
    } catch (e) {
      dev.log('Médicos não atualizados: ${e.runtimeType}', name: 'caneta');
      return false;
    }
    await _guardar(id, lista);
    return true;
  }

  Future<void> _guardar(String id, List<MedicoVinculado> lista) async {
    await _banco.gravarCache(
      chave(id),
      jsonEncode([for (final m in lista) m.toJson()]),
    );
    final agora = _agora();
    final hoje = DateTime(agora.year, agora.month, agora.day);
    final proximas =
        lista
            .map((m) => m.proximoRetorno)
            .whereType<DateTime>()
            .where((d) => !d.isBefore(hoje))
            .toList()
          ..sort();
    final nova = proximas.isEmpty ? null : proximas.first;
    final retornos = RetornoLocal(_banco);
    if (nova == await retornos.ler(id)) return;
    await retornos.gravar(id, nova);
    try {
      await _reagendar();
    } catch (e) {
      dev.log('Falha ao reagendar: ${e.runtimeType}', name: 'caneta');
    }
  }
}

/// Chamadas ao servidor. Preenchido em `main`; testes usam um falso.
final vinculosRemotoProvider = Provider<VinculosRemoto>(
  (ref) => throw UnimplementedError('vinculosRemotoProvider não configurado'),
);

/// Repositório do paciente logado. Refeito a cada troca de conta
/// ([pacienteIdAtualProvider]).
final vinculosRepositorioProvider = Provider<VinculosRepositorio>(
  (ref) => VinculosRepositorio(
    banco: ref.watch(bancoLocalProvider),
    remoto: ref.watch(vinculosRemotoProvider),
    pacienteId: ref.watch(pacienteIdAtualProvider),
    reagendar: ref.watch(reagendarLembretesProvider),
    agora: ref.watch(relogioProvider),
  ),
);

/// Médicos vinculados do paciente logado, da lista guardada.
final medicosVinculadosProvider = StreamProvider<List<MedicoVinculado>>(
  (ref) => ref.watch(vinculosRepositorioProvider).medicos(),
);
