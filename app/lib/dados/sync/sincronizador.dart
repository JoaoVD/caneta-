import 'dart:developer' as dev;

import 'package:caneta_plus/dados/local/banco.dart';
import 'package:caneta_plus/dados/sync/mapeamento.dart';
import 'package:caneta_plus/dados/sync/remoto.dart';

const maxTentativas = 5;

/// [enviados]: itens enviados com sucesso nesta rodada; [pendentes]: itens que
/// restam na fila; [falhas]: erros permanentes ocorridos nesta rodada.
class ResultadoSync {
  const ResultadoSync({
    required this.enviados,
    required this.pendentes,
    required this.falhas,
  });

  final int enviados;
  final int pendentes;
  final int falhas;
}

class Sincronizador {
  Sincronizador(this._banco, this._remoto, {required this._pacienteAtual});

  final BancoLocal _banco;
  final Remoto _remoto;
  final String Function() _pacienteAtual;
  bool _emAndamento = false;

  Future<ResultadoSync> sincronizar() async {
    if (_emAndamento) {
      return ResultadoSync(
        enviados: 0,
        pendentes: await _banco.contarFila(paciente: _pacienteAtual()),
        falhas: 0,
      );
    }
    _emAndamento = true;
    var enviados = 0;
    var falhas = 0;
    try {
      final paciente = _pacienteAtual();
      for (final item in await _banco.filaOrdenada(paciente: paciente)) {
        // Pode ter sido substituído/removido por uma edição durante a rodada.
        if (!await _banco.itemNaFila(item.id)) continue;
        try {
          if (await _enviar(item)) enviados++;
        } catch (e) {
          final erro = classificarErro(e);
          if (erro is ErroRede) break;
          falhas++;
          await _registrarFalha(item, erro as ErroPermanente);
        }
      }
    } finally {
      _emAndamento = false;
    }
    return ResultadoSync(
      enviados: enviados,
      pendentes: await _banco.contarFila(paciente: _pacienteAtual()),
      falhas: falhas,
    );
  }

  /// Devolve true se algo foi enviado ao servidor.
  Future<bool> _enviar(ItemFila item) async {
    if (item.operacao == 'delete') {
      await _remoto.excluir(item.tabela, item.registroId);
      await _banco.removerItem(item.id);
      return true;
    }
    final Map<String, dynamic> json;
    final String conflito;
    try {
      final linha = await _banco.linhaAtual(item.tabela, item.registroId);
      if (linha == null) {
        await _banco.removerItem(item.id);
        return false;
      }
      json = paraJson(linha);
      conflito = onConflictDe(item.tabela);
    } on ArgumentError catch (e) {
      throw _erroLocal(e);
    } on StateError catch (e) {
      throw _erroLocal(e);
    } on TypeError catch (e) {
      throw _erroLocal(e);
    }
    // Daqui em diante o servidor pode ter gravado mesmo sem resposta.
    await _banco.marcarTentativaDeEnvio(item.id);
    await _remoto.upsert(item.tabela, json, onConflict: conflito);
    await _banco.removerItem(item.id);
    // Se houve edição durante o envio, há novo item e a linha segue pendente.
    if (!await _banco.registroTemPendencia(item.tabela, item.registroId)) {
      await _banco.marcarSincronizado(item.tabela, item.registroId);
    }
    return true;
  }

  /// Falha de programação ao montar o envio (tabela desconhecida, dado fora
  /// do formato): repetir não adianta. Outros erros locais (ex.: disco ou
  /// banco ocupado) são transitórios e seguem o caminho de [classificarErro].
  ErroPermanente _erroLocal(Object e) =>
      ErroPermanente('local', e.runtimeType.toString());

  Future<void> _registrarFalha(ItemFila item, ErroPermanente erro) async {
    if (item.tentativas + 1 >= maxTentativas) {
      await _banco.moverParaFalhas(item, erro.toString());
      dev.log(
        'Sync descartou ${item.tabela}/${item.registroId}: $erro',
        name: 'caneta.sync',
        level: 1000,
      );
    } else {
      await _banco.somarTentativa(item.id);
    }
  }
}
