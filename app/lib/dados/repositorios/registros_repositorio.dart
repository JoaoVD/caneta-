import 'dart:developer' as dev;

import 'package:caneta_plus/dados/local/banco.dart';
import 'package:caneta_plus/dados/providers.dart';
import 'package:caneta_plus/dados/repositorios/conta_repositorio.dart';
import 'package:caneta_plus/dominio/datas.dart';
import 'package:caneta_plus/dominio/meta_agua.dart';
import 'package:caneta_plus/dominio/modelos.dart';
import 'package:caneta_plus/notificacoes/lembretes_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Registros rápidos do paciente. Cada gravação vai para o banco local e a
/// fila na mesma transação (via [BancoLocal]) e então dispara a
/// sincronização. As leituras são do paciente atual e atualizam sozinhas.
class RegistrosRepositorio {
  RegistrosRepositorio(
    this._banco, {
    required this._aposRegistro,
    this._aposAplicacao,
  });

  final BancoLocal _banco;
  final void Function() _aposRegistro;

  /// Depois de registrar uma aplicação (em `main`: reagendar os lembretes).
  final Future<void> Function()? _aposAplicacao;

  /// [doseTexto] é o texto da receita, como o paciente escreveu.
  Future<void> registrarAplicacao({
    required DateTime em,
    required String doseTexto,
    required LocalAplicacao local,
  }) async {
    final dose = doseTexto.trim();
    if (dose.isEmpty) throw ArgumentError.value(doseTexto, 'doseTexto');
    await _banco.salvarAplicacao(
      id: BancoLocal.novoId(),
      aplicadaEm: em,
      doseTexto: dose,
      local: local,
    );
    _aposRegistro();
    try {
      await _aposAplicacao?.call();
    } catch (e) {
      // Lembrete é ajuda; o registro já está salvo.
      dev.log('Lembretes não reagendados: ${e.runtimeType}', name: 'caneta');
    }
  }

  Future<void> registrarSintoma({
    required DateTime dia,
    int? nausea,
    int? vomito,
    int? intestinoPreso,
    int? azia,
    int? cansaco,
    int? tontura,
    int? faltaApetite,
    int? diarreia,
    List<String> alarmes = const [],
    String? nota,
  }) async {
    await _banco.salvarSintoma(
      dia: dia,
      nausea: nausea,
      vomito: vomito,
      intestinoPreso: intestinoPreso,
      azia: azia,
      cansaco: cansaco,
      tontura: tontura,
      faltaApetite: faltaApetite,
      diarreia: diarreia,
      alarmes: alarmes,
      nota: nota,
    );
    _aposRegistro();
  }

  Future<void> registrarPeso({
    required DateTime em,
    required double pesoKg,
    double? cinturaCm,
  }) async {
    await _banco.salvarPeso(
      id: BancoLocal.novoId(),
      medidoEm: em,
      pesoKg: pesoKg,
      cinturaCm: cinturaCm,
    );
    _aposRegistro();
  }

  /// Cada toque é uma linha nova. Devolve o id (para desfazer).
  Future<String> registrarAgua({required DateTime em, required int ml}) async {
    final id = BancoLocal.novoId();
    await _banco.salvarAgua(id: id, registradoEm: em, ml: ml);
    _aposRegistro();
    return id;
  }

  /// Remove o registro de água [id] (só ele). Se nunca foi enviado, some
  /// também da fila; senão a exclusão vai para o servidor.
  Future<void> desfazerAgua(String id) async {
    await _banco.excluir(NomeTabela.agua, id);
    _aposRegistro();
  }

  static String _chaveMeta(String paciente) => 'meta_agua:$paciente';

  /// Meta de água ajustada pelo [paciente] (null = usar a sugerida). Fica
  /// só neste aparelho.
  Stream<int?> metaAguaAjustada({required String paciente}) =>
      _banco.observarCache(_chaveMeta(paciente)).map((json) {
        final ml = int.tryParse(json ?? '');
        return ml != null && metaAjustadaValida(ml) ? ml : null;
      });

  /// [ml] entre 500 e 6000, em passos de 250.
  Future<void> ajustarMetaAgua(int ml, {required String paciente}) async {
    if (!metaAjustadaValida(ml)) throw ArgumentError.value(ml, 'ml');
    await _banco.gravarCache(_chaveMeta(paciente), '$ml');
  }

  /// Apaga a meta ajustada: volta a valer a calculada.
  Future<void> usarMetaSugerida({required String paciente}) =>
      _banco.apagarCache(_chaveMeta(paciente));

  /// Mais recente primeiro; do [paciente] dado ou do atual.
  Stream<List<Aplicacao>> aplicacoes({String? paciente}) =>
      _banco.observarAplicacoes(paciente: paciente);

  Stream<List<Sintoma>> sintomas({String? paciente}) =>
      _banco.observarSintomas(paciente: paciente);

  /// Registro de sintomas do dia de [dia] (null se ainda não há).
  Future<Sintoma?> sintomaDoDia(DateTime dia, {String? paciente}) =>
      _banco.sintomaDoDia(dia, paciente: paciente);

  Stream<List<Peso>> pesos({String? paciente}) =>
      _banco.observarPesos(paciente: paciente);

  Stream<List<RegistroAgua>> agua({String? paciente}) =>
      _banco.observarAgua(paciente: paciente);
}

final registrosRepositorioProvider = Provider<RegistrosRepositorio>(
  (ref) => RegistrosRepositorio(
    ref.watch(bancoLocalProvider),
    aposRegistro: () => ref.read(aposRegistroProvider)(),
    aposAplicacao: () => ref.read(reagendarLembretesProvider)(),
  ),
);

/// Histórico de aplicações do paciente logado, mais recente primeiro.
/// Refeito a cada troca de conta ([pacienteIdAtualProvider]).
final aplicacoesProvider = StreamProvider<List<Aplicacao>>((ref) {
  final id = ref.watch(pacienteIdAtualProvider);
  if (id == null) return Stream.value(const []);
  return ref.watch(registrosRepositorioProvider).aplicacoes(paciente: id);
});

/// Registro de sintomas de hoje do paciente logado (null se não há), lido ao
/// abrir a tela. Refeito a cada troca de conta ([pacienteIdAtualProvider]).
final sintomaDeHojeProvider = FutureProvider.autoDispose<Sintoma?>((ref) {
  final id = ref.watch(pacienteIdAtualProvider);
  if (id == null) return Future.value();
  final hoje = soData(ref.watch(relogioProvider)());
  return ref
      .watch(registrosRepositorioProvider)
      .sintomaDoDia(hoje, paciente: id);
});

/// Pesos do paciente logado, mais recente primeiro.
final pesosProvider = StreamProvider<List<Peso>>((ref) {
  final id = ref.watch(pacienteIdAtualProvider);
  if (id == null) return Stream.value(const []);
  return ref.watch(registrosRepositorioProvider).pesos(paciente: id);
});

/// Registros de água do paciente logado, mais recente primeiro.
final aguaProvider = StreamProvider<List<RegistroAgua>>((ref) {
  final id = ref.watch(pacienteIdAtualProvider);
  if (id == null) return Stream.value(const []);
  return ref.watch(registrosRepositorioProvider).agua(paciente: id);
});

/// Meta de água ajustada pelo paciente logado (null = a sugerida).
final metaAguaAjustadaProvider = StreamProvider<int?>((ref) {
  final id = ref.watch(pacienteIdAtualProvider);
  if (id == null) return Stream.value(null);
  return ref.watch(registrosRepositorioProvider).metaAguaAjustada(paciente: id);
});
