import 'package:caneta_plus/dados/local/banco.dart';
import 'package:caneta_plus/dados/providers.dart';
import 'package:caneta_plus/dados/repositorios/conta_repositorio.dart';
import 'package:caneta_plus/dados/repositorios/onboarding_remoto.dart';
import 'package:caneta_plus/dominio/modelos.dart';
import 'package:caneta_plus/dominio/onboarding.dart';
import 'package:caneta_plus/dados/repositorios/tratamento_repositorio.dart';
import 'package:caneta_plus/dados/repositorios/vinculos_repositorio.dart';
import 'package:caneta_plus/notificacoes/lembretes_providers.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:timezone/data/latest.dart' as tzdados;
import 'package:timezone/timezone.dart' as tz;

import '../../dados/repositorios/conta_falsa.dart';
import '../../dados/repositorios/vinculos_falso.dart';
import '../../notificacoes/plugin_falso.dart';

/// Remoto falso: guarda cada chamada (método e linha) e pode falhar por método.
class OnboardingRemotoFalso implements OnboardingRemoto {
  final chamadas = <(String, Map<String, Object?>)>[];
  final erros = <String, Object>{};

  /// Leituras feitas (não entram em [chamadas], que são só gravações).
  final leituras = <String>[];

  /// O que já existe no servidor (para retomar sem rascunho local).
  ResumoServidor situacao = const ResumoServidor();

  /// Tratamento ativo de outro aparelho: upsert com outro id viola
  /// `tratamentos_um_ativo` (23505).
  String? tratamentoAtivoNoServidor;

  @override
  Future<ResumoServidor> lerSituacao() async {
    final erro = erros['situacao'];
    if (erro != null) throw erro;
    leituras.add('situacao');
    return situacao;
  }

  @override
  Future<String?> tratamentoAtivoId() async {
    leituras.add('tratamentoAtivoId');
    return tratamentoAtivoNoServidor;
  }

  Future<void> _registrar(String metodo, Map<String, Object?> linha) async {
    final erro = erros[metodo];
    if (erro != null) throw erro;
    chamadas.add((metodo, linha));
  }

  List<Map<String, Object?>> de(String metodo) => [
    for (final (m, l) in chamadas)
      if (m == metodo) l,
  ];

  @override
  Future<void> registrarConsentimento() =>
      _registrar('consentimento', const {});

  @override
  Future<void> upsertPaciente(Map<String, Object?> linha) =>
      _registrar('paciente', linha);

  @override
  Future<void> upsertTratamento(Map<String, Object?> linha) async {
    final ativo = tratamentoAtivoNoServidor;
    if (ativo != null && linha['id'] != ativo) {
      throw const ConflitoTratamentoAtivo();
    }
    await _registrar('tratamento', linha);
  }

  @override
  Future<void> upsertPreferencias(Map<String, Object?> linha) =>
      _registrar('preferencias', linha);
}

/// Hoje fixo nos testes do onboarding.
final hojeTeste = DateTime(2026, 11, 30, 10);

class AmbienteOnboarding {
  AmbienteOnboarding({this.usuario = 'u1'})
    : banco = BancoLocal.emMemoria(pacienteAtual: () => 'u1') {
    tzdados.initializeTimeZones();
  }

  final BancoLocal banco;
  final remoto = OnboardingRemotoFalso();
  final conta = ContaFalsa(EstadoConta.onboardingPendente);

  /// Remoto dos vínculos: o passo 6 usa o mesmo `VinculosRepositorio` da
  /// tela Meus médicos. Códigos aceitos: `ABC123` e `abc123`.
  final vinculos = VinculosRemotoFalso()
    ..porCodigo['ABC123'] = medicoTeste('m1', 'Ana Ribeiro')
    ..porCodigo['abc123'] = medicoTeste('m1', 'Ana Ribeiro');

  /// Códigos enviados a `vincular_medico`.
  List<String> get codigos => [for (final (c, _) in vinculos.vinculos) c];
  var registrosAvisados = 0;
  String? usuario;
  final notificacoes = PluginFalso();

  /// Linha do tratamento ativo no servidor (`lerTratamentoAtivoProvider`).
  Map<String, Object?>? tratamentoNoServidor;
  Object? erroTratamentoServidor;

  /// Ids pedidos a `lerTratamentoAtivoProvider`; [aoLerTratamento] roda
  /// durante a leitura (ex.: trocar de conta no meio).
  final idsTratamentoLidos = <String>[];
  void Function()? aoLerTratamento;

  List<Override> get overrides => [
    pluginNotificacoesProvider.overrideWithValue(notificacoes),
    fusoHorarioProvider.overrideWithValue(
      () async => tz.getLocation('America/Sao_Paulo'),
    ),
    lerTratamentoAtivoProvider.overrideWithValue((id) async {
      idsTratamentoLidos.add(id);
      aoLerTratamento?.call();
      if (erroTratamentoServidor != null) throw erroTratamentoServidor!;
      return tratamentoNoServidor;
    }),
    bancoLocalProvider.overrideWithValue(banco),
    onboardingRemotoProvider.overrideWithValue(remoto),
    usuarioAtualProvider.overrideWithValue(() => usuario),
    relogioProvider.overrideWithValue(() => hojeTeste),
    contaRepositorioProvider.overrideWithValue(conta),
    aposRegistroProvider.overrideWithValue(() => registrosAvisados++),
    vinculosRemotoProvider.overrideWithValue(vinculos),
  ];
}

final dadosValidos = DadosBasicos(
  sexo: Sexo.feminino,
  nascimento: DateTime(1980, 5, 10),
  alturaCm: 165,
  pesoAtualKg: 82.5,
  cinturaCm: 95,
);

final tratamentoValido = DadosTratamento(
  medicamento: 'Tirzepatida',
  doseTexto: '2,5 mg',
  frequencia: Frequencia.semanal,
  diaSemana: 4,
  horario: const TimeOfDayLocal(20, 0),
  inicio: DateTime(2026, 10, 20),
);

const alimentacaoValida = PreferenciasAlimentacao(
  padrao: PadraoAlimentar.vegetariano,
  restricoes: ['sem_lactose', 'alergia:amendoim'],
  orcamento: Orcamento.economico,
  refeicoesPorDia: 4,
);

const treinoValido = PreferenciasTreino(
  local: LocalTreino.casaSemEquipamento,
  nivel: NivelTreino.iniciante,
  diasPorSemana: 3,
  duracaoMin: 30,
  limitacoes: ['joelho'],
);
