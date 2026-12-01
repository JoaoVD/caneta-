import 'dart:convert';

import 'package:caneta_plus/dados/providers.dart';
import 'package:caneta_plus/dados/repositorios/conta_repositorio.dart';
import 'package:caneta_plus/dados/repositorios/onboarding_remoto.dart';
import 'package:caneta_plus/dados/repositorios/tratamento_repositorio.dart';
import 'package:caneta_plus/dominio/onboarding.dart';
import 'package:caneta_plus/notificacoes/lembretes_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Tratamento ativo guardado no aparelho, com o id da linha no servidor.
class TratamentoEditavel {
  const TratamentoEditavel(this.id, this.dados);

  final String id;
  final DadosTratamento dados;
}

/// O tratamento guardado do paciente logado, para editar (null se não há).
final tratamentoEditavelProvider =
    FutureProvider.autoDispose<TratamentoEditavel?>((ref) async {
      final paciente = ref.watch(pacienteIdAtualProvider);
      if (paciente == null) return null;
      final texto = await ref
          .watch(bancoLocalProvider)
          .lerCache(TratamentoLocal.chave(paciente));
      if (texto == null) return null;
      final Object? json;
      try {
        json = jsonDecode(texto);
      } on FormatException {
        return null;
      }
      final id = json is Map ? json['id'] : null;
      final dados = DadosTratamento.fromJson(json);
      if (id is! String || dados == null) return null;
      return TratamentoEditavel(id, dados);
    });

/// Grava a edição do tratamento [id] (o mesmo, nunca um novo) no servidor,
/// atualiza o guardado no aparelho e reagenda os lembretes (os antigos são
/// cancelados). Precisa de conexão: lança [ErroOnboarding] com a mensagem
/// pronta.
final salvarTratamentoEditadoProvider =
    Provider<Future<void> Function(String id, DadosTratamento t)>(
      (ref) => (id, t) async {
        final paciente = ref.read(pacienteIdAtualProvider);
        if (paciente == null) throw const ErroOnboarding.generico();
        final linha = t.linhaTratamento(id, paciente);
        try {
          await ref.read(onboardingRemotoProvider).upsertTratamento(linha);
        } on ConflitoTratamentoAtivo {
          // Outro aparelho trocou o tratamento ativo: a cópia daqui é velha.
          throw const ErroOnboarding.generico();
        }
        if (ref.read(pacienteIdAtualProvider) != paciente) return;
        await ref.read(tratamentoLocalProvider).gravar(paciente, linha);
        await ref.read(reagendarLembretesProvider)();
      },
    );

final encerrarTratamentoRemotoProvider =
    Provider<Future<void> Function(String)?>((ref) => null);
