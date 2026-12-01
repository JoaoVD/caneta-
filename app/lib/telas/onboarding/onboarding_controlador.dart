import 'dart:convert';
import 'dart:developer' as dev;

import 'package:caneta_plus/dados/local/banco.dart';
import 'package:caneta_plus/dados/providers.dart';
import 'package:caneta_plus/dados/repositorios/conta_repositorio.dart';
import 'package:caneta_plus/dados/repositorios/onboarding_remoto.dart';
import 'package:caneta_plus/dados/repositorios/tratamento_repositorio.dart';
import 'package:caneta_plus/dados/repositorios/vinculos_repositorio.dart';
import 'package:caneta_plus/dominio/modelos.dart';
import 'package:caneta_plus/dominio/onboarding.dart';
import 'package:caneta_plus/notificacoes/lembretes_providers.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';

const totalPassosOnboarding = 7;

/// Onde o paciente está no onboarding e o que já respondeu. Fica no `Cache`
/// local (chave `onboarding:<pacienteId>`) a cada mudança.
class EstadoOnboarding {
  const EstadoOnboarding({
    required this.passo,
    required this.respostas,
    required this.tratamentoId,
    required this.pesoId,
    this.concluido = false,
  });

  factory EstadoOnboarding.inicial({int passo = 1, String? tratamentoId}) =>
      EstadoOnboarding(
        passo: passo,
        respostas: const {},
        tratamentoId: tratamentoId ?? BancoLocal.novoId(),
        pesoId: BancoLocal.novoId(),
      );

  /// 1 a 7.
  final int passo;

  /// Respostas por passo: `dados`, `tratamento`, `alimentacao`, `treino`.
  final Map<String, Object?> respostas;

  /// UUID v4 gerado uma vez e reutilizado em cada upsert do tratamento.
  final String tratamentoId;

  /// Id do primeiro peso (refazer o passo 2 atualiza o mesmo registro).
  final String pesoId;

  /// Passo 7 confirmado, esperando a conta ficar `pronto` (o rascunho só é
  /// apagado quando ela fica).
  final bool concluido;

  DadosBasicos? get dados => DadosBasicos.fromJson(respostas['dados']);
  DadosTratamento? get tratamento =>
      DadosTratamento.fromJson(respostas['tratamento']);
  PreferenciasAlimentacao? get alimentacao =>
      PreferenciasAlimentacao.fromJson(respostas['alimentacao']);
  PreferenciasTreino? get treino =>
      PreferenciasTreino.fromJson(respostas['treino']);

  EstadoOnboarding copiar({
    int? passo,
    Map<String, Object?>? respostas,
    String? tratamentoId,
    bool? concluido,
  }) => EstadoOnboarding(
    passo: passo ?? this.passo,
    respostas: respostas ?? this.respostas,
    tratamentoId: tratamentoId ?? this.tratamentoId,
    pesoId: pesoId,
    concluido: concluido ?? this.concluido,
  );

  String paraJson() => jsonEncode({
    'passo': passo,
    'respostas': respostas,
    'tratamento_id': tratamentoId,
    'peso_id': pesoId,
    'concluido': concluido,
  });

  static EstadoOnboarding? deJson(String texto) {
    try {
      final j = jsonDecode(texto) as Map<String, Object?>;
      final passo = j['passo'] as int;
      if (passo < 1 || passo > totalPassosOnboarding) return null;
      return EstadoOnboarding(
        passo: passo,
        respostas: Map<String, Object?>.from(j['respostas'] as Map),
        tratamentoId: j['tratamento_id'] as String,
        pesoId: j['peso_id'] as String,
        concluido: j['concluido'] == true,
      );
    } catch (_) {
      return null;
    }
  }
}

/// Conduz os 7 passos. Cada passo de 2 a 5 grava as respostas no cache antes
/// do envio e só avança se o envio der certo; repetir um passo repete o mesmo
/// upsert (mesmos ids), sem duplicar nada.
class OnboardingControlador extends AsyncNotifier<EstadoOnboarding> {
  String? _pacienteId;

  BancoLocal get _banco => ref.read(bancoLocalProvider);
  OnboardingRemoto get _remoto => ref.read(onboardingRemotoProvider);

  static String chave(String pacienteId) => 'onboarding:$pacienteId';

  @override
  Future<EstadoOnboarding> build() async {
    // Troca de conta (ou fim do onboarding) recarrega do cache do usuário.
    final conta = ref.watch(estadoContaProvider.select((e) => e.value));
    final id = ref.read(usuarioAtualProvider)();
    _pacienteId = id;
    if (id == null) return EstadoOnboarding.inicial();
    final banco = _banco;
    final linha = await (banco.select(
      banco.cache,
    )..where((c) => c.chave.equals(chave(id)))).getSingleOrNull();
    final salvo = linha == null ? null : EstadoOnboarding.deJson(linha.json);
    if (salvo != null && salvo.concluido && conta == EstadoConta.pronto) {
      await _apagarRascunho(id);
      return EstadoOnboarding.inicial();
    }
    if (salvo != null) return salvo;
    if (conta == EstadoConta.pronto || conta == EstadoConta.deslogado) {
      return EstadoOnboarding.inicial();
    }
    return _retomarDoServidor();
  }

  /// Sem rascunho local (reinstalação, outro aparelho): começa no primeiro
  /// passo que falta no servidor, reaproveitando o tratamento ativo.
  /// Sem conexão, começa do passo 1 (que também precisa de conexão).
  Future<EstadoOnboarding> _retomarDoServidor() async {
    final ResumoServidor r;
    try {
      r = await _remoto.lerSituacao();
    } catch (_) {
      return EstadoOnboarding.inicial();
    }
    final passo = !r.consentimento
        ? 1
        : !r.paciente
        ? 2
        : r.tratamentoAtivoId == null
        ? 3
        : 4;
    return EstadoOnboarding.inicial(
      passo: passo,
      tratamentoId: r.tratamentoAtivoId,
    );
  }

  Future<void> _apagarRascunho(String id) => (_banco.delete(
    _banco.cache,
  )..where((c) => c.chave.equals(chave(id)))).go();

  EstadoOnboarding get _atual {
    final e = state.value;
    if (e == null) throw StateError('onboarding ainda não carregado');
    return e;
  }

  String get _id {
    final id = _pacienteId;
    if (id == null) throw StateError('sem usuário logado');
    return id;
  }

  Future<void> _gravar(EstadoOnboarding novo) async {
    final id = _id;
    await _banco
        .into(_banco.cache)
        .insertOnConflictUpdate(
          CacheCompanion(
            chave: Value(chave(id)),
            json: Value(novo.paraJson()),
            atualizadoEm: Value(DateTime.now().toUtc()),
          ),
        );
    if (ref.mounted) state = AsyncData(novo);
  }

  void _exigirPasso(int passo) {
    if (_atual.passo != passo) {
      throw StateError('passo $passo fora de ordem (atual: ${_atual.passo})');
    }
  }

  /// Guarda a resposta (sem avançar), executa o envio e então avança.
  Future<void> _responder(
    int passo,
    String chaveResposta,
    Map<String, Object?> resposta,
    Future<void> Function(EstadoOnboarding) enviar,
  ) async {
    _exigirPasso(passo);
    final comResposta = _atual.copiar(
      respostas: {..._atual.respostas, chaveResposta: resposta},
    );
    await _gravar(comResposta);
    await enviar(comResposta);
    // `_atual`: o envio pode ter ajustado o estado (ex.: id do tratamento).
    await _gravar(_atual.copiar(passo: passo + 1));
  }

  /// Passo 1. Nada de saúde é enviado antes disto dar certo.
  Future<void> aceitarConsentimento() async {
    _exigirPasso(1);
    await _remoto.registrarConsentimento();
    await _gravar(_atual.copiar(passo: 2));
  }

  /// Passo 2: `pacientes` e o primeiro peso (fila local de sincronização).
  Future<void> salvarDados(DadosBasicos d) async {
    final erro = validarNascimento(d.nascimento, ref.read(relogioProvider)());
    if (erro != null) throw ErroOnboarding(erro);
    await _responder(2, 'dados', d.toJson(), (e) async {
      await _remoto.upsertPaciente(d.linhaPaciente(_id));
      await _banco.salvarPeso(
        id: e.pesoId,
        medidoEm: ref.read(relogioProvider)(),
        pesoKg: d.pesoAtualKg,
        cinturaCm: d.cinturaCm,
      );
      ref.read(aposRegistroProvider)();
    });
  }

  /// Passo 3: `tratamentos`, sempre com o mesmo id.
  Future<void> salvarTratamento(DadosTratamento t) async {
    if (t.frequencia == Frequencia.semanal && t.diaSemana == null) {
      throw const ErroOnboarding(MsgOnboarding.dia);
    }
    if (t.doseTexto.trim().isEmpty) {
      throw const ErroOnboarding(MsgOnboarding.dose);
    }
    await _responder(3, 'tratamento', t.toJson(), (e) async {
      try {
        await _remoto.upsertTratamento(t.linhaTratamento(e.tratamentoId, _id));
      } on ConflitoTratamentoAtivo {
        // Já há um tratamento ativo (outro aparelho, reinstalação): adota o
        // id dele e repete uma vez.
        final ativo = await _remoto.tratamentoAtivoId();
        if (ativo == null) throw const ErroOnboarding.generico();
        await _gravar(_atual.copiar(tratamentoId: ativo));
        await _remoto.upsertTratamento(t.linhaTratamento(ativo, _id));
      }
      // Cópia local para a tela Caneta e os lembretes funcionarem offline.
      await ref
          .read(tratamentoLocalProvider)
          .gravar(_id, t.linhaTratamento(_atual.tratamentoId, _id));
    });
  }

  /// Passo 4: só local (`preferencias` exige também os campos do treino).
  Future<void> salvarAlimentacao(PreferenciasAlimentacao a) =>
      _responder(4, 'alimentacao', a.toJson(), (_) async {});

  /// Passo 5: `preferencias` completas, por `paciente_id`.
  Future<void> salvarTreino(PreferenciasTreino t) => _responder(
    5,
    'treino',
    t.toJson(),
    (e) async {
      final alimentacao = e.alimentacao;
      if (alimentacao == null) throw StateError('alimentação ausente');
      await _remoto.upsertPreferencias(linhaPreferencias(_id, alimentacao, t));
    },
  );

  /// Passo 6 com código do médico: o mesmo vínculo da tela Meus médicos
  /// (lança `ErroVinculo`).
  Future<void> vincularMedico(String codigo) async {
    _exigirPasso(6);
    await ref.read(vinculosRepositorioProvider).vincular(codigo);
    await _gravar(_atual.copiar(passo: 7));
  }

  Future<void> pularMedico() async {
    _exigirPasso(6);
    await _gravar(_atual.copiar(passo: 7));
  }

  /// Volta um passo para revisar (nunca ao consentimento, já registrado).
  Future<void> voltar() async {
    final passo = _atual.passo;
    if (passo <= 2 || passo >= totalPassosOnboarding) return;
    await _gravar(_atual.copiar(passo: passo - 1));
  }

  /// Passo 7: conclui, pede para recalcular a conta, pede permissão de
  /// notificação (uma vez; negar não impede nada) e agenda os lembretes.
  ///
  /// Com a conta já `pronto`, o rascunho é apagado na hora. Senão fica marcado
  /// como concluído e só é apagado quando a conta for vista `pronto` (no
  /// `build`); assim, reabrir offline não volta ao passo 1 nem repete o
  /// consentimento. O roteador leva a `/hoje` quando a conta fica `pronto`.
  Future<void> concluir() async {
    _exigirPasso(totalPassosOnboarding);
    // Lidos antes: reavaliar a conta pode reconstruir este controlador.
    final container = ref.container;
    final concluido = _atual.copiar(concluido: true);
    if (ref.read(estadoContaProvider).value == EstadoConta.pronto) {
      await _apagarRascunho(_id);
      state = AsyncData(concluido);
    } else {
      await _gravar(concluido);
    }
    ref.read(contaRepositorioProvider).reavaliar();
    await _semFalhar(
      'permissão de notificação',
      () => container.read(lembretesProvider).pedirPermissao(),
    );
    await _semFalhar(
      'lembretes',
      () => container.read(reagendarLembretesProvider)(),
    );
  }

  /// Lembrete é ajuda: uma falha no plugin nunca impede concluir.
  static Future<void> _semFalhar(
    String o,
    Future<Object?> Function() acao,
  ) async {
    try {
      await acao();
    } catch (e) {
      dev.log('Falha em $o: ${e.runtimeType}', name: 'caneta');
    }
  }
}

final onboardingProvider =
    AsyncNotifierProvider<OnboardingControlador, EstadoOnboarding>(
      OnboardingControlador.new,
    );

/// Passo salvo do onboarding (1 se não há nada salvo).
final passoOnboardingProvider = Provider<int>(
  (ref) => ref.watch(onboardingProvider).value?.passo ?? 1,
);

/// Onboarding começado e não concluído neste aparelho: mesmo com a conta
/// `pronto` (após o passo 5), o paciente termina os passos 6 e 7.
final onboardingEmAndamentoProvider = Provider<bool>((ref) {
  final e = ref.watch(onboardingProvider).value;
  return e != null && e.passo > 1 && !e.concluido;
});
