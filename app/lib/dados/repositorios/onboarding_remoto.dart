import 'package:caneta_plus/dados/repositorios/vinculos_repositorio.dart';
import 'package:caneta_plus/dados/sync/remoto.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Versão do texto de consentimento de uso do app (LGPD).
const versaoConsentimentoUsoApp = 'termos-2026-11-30';

/// Erro do onboarding com mensagem pronta para a tela.
class ErroOnboarding implements Exception {
  const ErroOnboarding(this.mensagem);

  const ErroOnboarding.semConexao()
    : mensagem = 'Sem conexão. Tente de novo quando estiver online.';

  const ErroOnboarding.generico()
    : mensagem = 'Não foi possível concluir. Tente de novo.';

  final String mensagem;

  @override
  String toString() => 'ErroOnboarding: $mensagem';
}

/// Mensagem para qualquer erro do onboarding (nunca texto técnico). Os
/// erros do vínculo (passo 5) já vêm prontos de `VinculosRepositorio`.
String mensagemErroOnboarding(Object erro) => switch (erro) {
  ErroOnboarding(:final mensagem) => mensagem,
  ErroVinculo(:final mensagem) => mensagem,
  _ => const ErroOnboarding.generico().mensagem,
};

/// O que o servidor já tem do onboarding (para retomar sem rascunho local).
class ResumoServidor {
  const ResumoServidor({
    this.consentimento = false,
    this.paciente = false,
    this.tratamentoAtivoId,
  });

  /// Consentimento `uso_app` aceito e não revogado.
  final bool consentimento;

  /// Linha em `pacientes`.
  final bool paciente;

  /// Id do tratamento ativo (sem `encerrado_em`), se houver.
  final String? tratamentoAtivoId;
}

/// O paciente já tem outro tratamento ativo (`tratamentos_um_ativo`, 23505).
class ConflitoTratamentoAtivo implements Exception {
  const ConflitoTratamentoAtivo();
}

/// Gravações do onboarding no servidor. Todas são upsert: repetir um passo não
/// duplica nada. Falhas viram [ErroOnboarding].
abstract class OnboardingRemoto {
  /// Lê o que já existe no servidor para o paciente logado.
  Future<ResumoServidor> lerSituacao();

  /// Id do tratamento ativo do paciente logado, ou null.
  Future<String?> tratamentoAtivoId();

  /// `registrar_consentimento('uso_app', versaoConsentimentoUsoApp)`.
  Future<void> registrarConsentimento();

  /// `pacientes`, por `id`.
  Future<void> upsertPaciente(Map<String, Object?> linha);

  /// `tratamentos`, pelo `id` gerado no aparelho. Lança
  /// [ConflitoTratamentoAtivo] se já há outro tratamento ativo.
  Future<void> upsertTratamento(Map<String, Object?> linha);

  /// `preferencias`, por `paciente_id`.
  Future<void> upsertPreferencias(Map<String, Object?> linha);
}

ErroOnboarding _converter(Object e) {
  if (e is ErroOnboarding) return e;
  if (e is PostgrestException && e.message.contains('maiores de 18')) {
    return const ErroOnboarding('O Caneta+ é para maiores de 18 anos.');
  }
  return classificarErro(e) is ErroRede
      ? const ErroOnboarding.semConexao()
      : const ErroOnboarding.generico();
}

class OnboardingRemotoSupabase implements OnboardingRemoto {
  OnboardingRemotoSupabase(this._cliente);

  final SupabaseClient _cliente;

  Future<void> _executar(Future<Object?> Function() acao) async {
    try {
      await acao();
    } catch (e) {
      throw _converter(e);
    }
  }

  @override
  Future<void> registrarConsentimento() => _executar(
    () => _cliente.rpc(
      'registrar_consentimento',
      params: {
        'p_finalidade': 'uso_app',
        'p_versao': versaoConsentimentoUsoApp,
      },
    ),
  );

  @override
  Future<void> upsertPaciente(Map<String, Object?> linha) => _executar(
    () => _cliente.from('pacientes').upsert(linha, onConflict: 'id'),
  );

  String get _uid {
    final id = _cliente.auth.currentUser?.id;
    if (id == null) throw const ErroOnboarding.generico();
    return id;
  }

  Future<T> _ler<T>(Future<T> Function() acao) async {
    try {
      return await acao();
    } catch (e) {
      throw _converter(e);
    }
  }

  Future<String?> _tratamentoAtivo(String uid) async {
    final linhas = await _cliente
        .from('tratamentos')
        .select('id')
        .eq('paciente_id', uid)
        .isFilter('encerrado_em', null)
        .limit(1);
    return linhas.isEmpty ? null : linhas.first['id'] as String;
  }

  @override
  Future<ResumoServidor> lerSituacao() => _ler(() async {
    final uid = _uid;
    final consentimentos = await _cliente
        .from('consentimentos')
        .select('id')
        .eq('usuario_id', uid)
        .eq('finalidade', 'uso_app')
        .isFilter('revogado_em', null)
        .limit(1);
    final pacientes = await _cliente
        .from('pacientes')
        .select('id')
        .eq('id', uid)
        .limit(1);
    return ResumoServidor(
      consentimento: consentimentos.isNotEmpty,
      paciente: pacientes.isNotEmpty,
      tratamentoAtivoId: await _tratamentoAtivo(uid),
    );
  });

  @override
  Future<String?> tratamentoAtivoId() => _ler(() => _tratamentoAtivo(_uid));

  @override
  Future<void> upsertTratamento(Map<String, Object?> linha) async {
    try {
      await _cliente.from('tratamentos').upsert(linha, onConflict: 'id');
    } on PostgrestException catch (e) {
      if (e.code == '23505') throw const ConflitoTratamentoAtivo();
      throw _converter(e);
    } catch (e) {
      throw _converter(e);
    }
  }

  @override
  Future<void> upsertPreferencias(Map<String, Object?> linha) => _executar(
    () =>
        _cliente.from('preferencias').upsert(linha, onConflict: 'paciente_id'),
  );
}

/// Preenchido em `main`; testes usam um falso.
final onboardingRemotoProvider = Provider<OnboardingRemoto>(
  (ref) => throw UnimplementedError('onboardingRemotoProvider não configurado'),
);
