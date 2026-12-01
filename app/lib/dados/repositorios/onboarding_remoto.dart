import 'package:caneta_plus/dados/sync/remoto.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Versão do texto de consentimento de uso do app (LGPD).
const versaoConsentimentoUsoApp = 'termos-2026-11-30';

/// Versão do texto de compartilhamento com o médico mostrado no passo 6.
const versaoConsentimentoMedico = 'compartilhar-medico-2026-11-30';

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

/// Mensagem para qualquer erro do onboarding (nunca texto técnico).
String mensagemErroOnboarding(Object erro) => erro is ErroOnboarding
    ? erro.mensagem
    : const ErroOnboarding.generico().mensagem;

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

/// Vínculo com o médico pelo código (`vincular_medico`), registrando o
/// consentimento de compartilhamento mostrado no passo 6. Provisório até a
/// Task 11 (`VinculosRepositorio.vincular`).
Future<void> Function(String codigo) vincularMedicoSupabase(
  SupabaseClient cliente,
) => (codigo) async {
  try {
    await cliente.rpc(
      'vincular_medico',
      params: {
        'p_codigo': codigo,
        'p_versao_consentimento': versaoConsentimentoMedico,
      },
    );
  } on PostgrestException catch (e) {
    final m = e.message;
    if (m.contains('código inválido')) {
      throw const ErroOnboarding(
        'Código não encontrado. Confira com seu médico.',
      );
    }
    if (m.contains('já vinculado')) {
      throw const ErroOnboarding('Este médico já está vinculado.');
    }
    if (m.contains('limite de 3')) {
      throw const ErroOnboarding('Você já tem 3 médicos vinculados.');
    }
    throw _converter(e);
  } catch (e) {
    throw _converter(e);
  }
};

/// Preenchido em `main`; testes usam um falso.
final onboardingRemotoProvider = Provider<OnboardingRemoto>(
  (ref) => throw UnimplementedError('onboardingRemotoProvider não configurado'),
);

/// Vincula o médico pelo código. Preenchido em `main`.
final vincularMedicoProvider = Provider<Future<void> Function(String codigo)>(
  (ref) => throw UnimplementedError('vincularMedicoProvider não configurado'),
);
