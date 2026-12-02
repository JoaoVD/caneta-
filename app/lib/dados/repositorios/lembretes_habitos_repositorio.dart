import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../dominio/lembretes_habitos.dart';
import '../conexao.dart';
import '../local/banco.dart';
import '../providers.dart';
import 'assinatura_repositorio.dart';
import 'conta_repositorio.dart';

class LembretesHabitosLocal {
  LembretesHabitosLocal(this._banco);

  final BancoLocal _banco;

  String _chave(String id) => 'lembretes_habitos:$id';
  String _chavePremium(String id) => 'lembretes_habitos_premium:$id';

  static PreferenciasLembretesHabitos _preferencias(String? json) {
    try {
      return PreferenciasLembretesHabitos.deJson(
        json == null ? null : jsonDecode(json),
      );
    } on FormatException {
      return const PreferenciasLembretesHabitos();
    }
  }

  Future<PreferenciasLembretesHabitos> ler(String id) async =>
      _preferencias(await _banco.lerCache(_chave(id)));

  Stream<PreferenciasLembretesHabitos> observar(String id) =>
      _banco.observarCache(_chave(id)).map(_preferencias);

  Future<void> alterar(
    String id,
    TipoLembreteHabito tipo,
    HorariosLembrete horarios, {
    required bool Function() contaAtual,
  }) => _banco.transaction(() async {
    final anterior = await ler(id);
    if (!contaAtual()) return;
    final atual = anterior.alterar(tipo, horarios);
    await _banco.gravarCache(_chave(id), jsonEncode(atual.paraJson()));
  });

  Future<DateTime?> lerPremiumAte(String id) async =>
      DateTime.tryParse(await _banco.lerCache(_chavePremium(id)) ?? '');

  Future<void> gravarPremiumAte(String id, DateTime? ate) => ate == null
      ? _banco.apagarCache(_chavePremium(id))
      : _banco.gravarCache(_chavePremium(id), ate.toUtc().toIso8601String());
}

final lembretesHabitosLocalProvider = Provider<LembretesHabitosLocal>(
  (ref) => LembretesHabitosLocal(ref.watch(bancoLocalProvider)),
);

final preferenciasLembretesProvider =
    StreamProvider.autoDispose<PreferenciasLembretesHabitos>((ref) {
      final id = ref.watch(pacienteIdAtualProvider);
      return id == null
          ? Stream.value(const PreferenciasLembretesHabitos())
          : ref.watch(lembretesHabitosLocalProvider).observar(id);
    });

/// Usa a validade confirmada pelo servidor. Offline, mantém apenas o acesso
/// salvo até a data de expiração. Uma resposta sem Premium limpa o acesso.
final validadeLembretesRefeicoesProvider = FutureProvider<DateTime?>((
  ref,
) async {
  if (ref.watch(estadoContaProvider).value != EstadoConta.pronto) return null;
  final repo = ref.watch(assinaturaRepositorioProvider);
  final usuario = ref.watch(usuarioAtualProvider);
  final id = usuario();
  if (repo == null || id == null) return null;
  final local = ref.watch(lembretesHabitosLocalProvider);
  final relogio = ref.watch(relogioProvider);
  final offline = ref.watch(
    semConexaoProvider.select((estado) => estado.value == true),
  );
  final anterior = await local.lerPremiumAte(id);
  DateTime? vigente(DateTime? ate) {
    if (!ref.mounted || usuario() != id) return null;
    return ate != null && ate.isAfter(relogio()) ? ate : null;
  }

  if (offline || !ref.mounted || usuario() != id) return vigente(anterior);

  final DateTime? validade;
  try {
    validade = await repo.validadePremium().timeout(const Duration(seconds: 6));
  } catch (_) {
    return vigente(anterior);
  }
  if (!ref.mounted || usuario() != id) return null;
  await local.gravarPremiumAte(id, validade);
  return vigente(validade);
});
