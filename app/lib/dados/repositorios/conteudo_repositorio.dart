import 'dart:async';
import 'dart:convert';
import 'dart:developer' as dev;

import 'package:caneta_plus/dados/local/banco.dart';
import 'package:caneta_plus/dados/providers.dart';
import 'package:caneta_plus/dominio/alarmes.dart';
import 'package:caneta_plus/dominio/meta_agua.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Cópia embutida de `sinais_alarme`, idêntica ao seed do servidor
/// (`20261130000007_preferencias_conteudo.sql`): o alarme nunca falta, nem
/// no primeiro uso sem internet.
const sinaisAlarmeEmbutidos = [
  SinalAlarme(
    codigo: 'dor_abdominal_forte',
    texto: 'Dor forte na barriga que não passa',
    ordem: 1,
  ),
  SinalAlarme(
    codigo: 'vomitos_sem_hidratar',
    texto: 'Vômitos que impedem beber líquidos',
    ordem: 2,
  ),
  SinalAlarme(
    codigo: 'dor_febre_ictericia',
    texto: 'Dor forte com febre ou pele amarelada',
    ordem: 3,
  ),
];

/// Cópia embutida de `parametros`, idêntica ao seed do servidor.
const parametrosEmbutidos = <String, double>{...parametrosAguaPadrao};

/// Leitura do conteúdo de referência no servidor (só usuários logados).
abstract interface class ConteudoRemoto {
  /// Linhas com `codigo`, `texto`, `ordem`.
  Future<List<Map<String, Object?>>> sinaisAlarme();

  /// Linhas com `chave`, `valor`.
  Future<List<Map<String, Object?>>> parametros();
}

class ConteudoRemotoSupabase implements ConteudoRemoto {
  ConteudoRemotoSupabase(this._cliente);

  final SupabaseClient _cliente;

  @override
  Future<List<Map<String, Object?>>> sinaisAlarme() =>
      _cliente.from('sinais_alarme').select('codigo, texto, ordem');

  @override
  Future<List<Map<String, Object?>>> parametros() =>
      _cliente.from('parametros').select('chave, valor');
}

/// Sinais de alarme e parâmetros: do servidor, guardados no `Cache` (chaves
/// globais, não por paciente); sem internet, a última cópia; sem cópia, a
/// embutida. Nunca lança erro para a tela.
class ConteudoRepositorio {
  ConteudoRepositorio(
    this._banco,
    this._remoto, {
    this.limite = const Duration(seconds: 8),
  });

  final BancoLocal _banco;
  final ConteudoRemoto _remoto;

  /// Tempo máximo esperando o servidor antes de usar a cópia.
  final Duration limite;

  static const chaveSinais = 'conteudo:sinais_alarme';
  static const chaveParametros = 'conteudo:parametros';

  Future<List<SinalAlarme>> sinaisAlarme() async {
    await _atualizarSinais();
    return sinaisAlarmeSalvos();
  }

  Future<Map<String, double>> parametros() async {
    await _atualizarParametros();
    return parametrosSalvos();
  }

  /// Busca os dois no servidor e guarda; sem internet, mantém o que havia.
  Future<void> atualizar() async {
    await _atualizarSinais();
    await _atualizarParametros();
  }

  /// Sem rede: a cópia guardada, ou a embutida.
  Future<List<SinalAlarme>> sinaisAlarmeSalvos() async =>
      _sinaisDeJson(await _banco.lerCache(chaveSinais)) ??
      sinaisAlarmeEmbutidos;

  Future<Map<String, double>> parametrosSalvos() async =>
      _parametrosDeJson(await _banco.lerCache(chaveParametros)) ??
      parametrosEmbutidos;

  /// A lista guardada (ou a embutida), a cada mudança da cópia.
  Stream<List<SinalAlarme>> observarSinaisAlarme() => _banco
      .observarCache(chaveSinais)
      .map((j) => _sinaisDeJson(j) ?? sinaisAlarmeEmbutidos);

  /// Parâmetros guardados, completados pela cópia embutida (nunca falta
  /// uma chave), a cada mudança da cópia.
  Stream<Map<String, double>> observarParametros() => _banco
      .observarCache(chaveParametros)
      .map((j) => {...parametrosEmbutidos, ...?_parametrosDeJson(j)});

  Future<void> _atualizarSinais() => _seguro('sinais de alarme', () async {
    final linhas = await _remoto.sinaisAlarme().timeout(limite);
    final json = jsonEncode([
      for (final l in linhas)
        {'codigo': l['codigo'], 'texto': l['texto'], 'ordem': l['ordem']},
    ]);
    // Só guarda o que se lê de volta: uma resposta ruim não apaga a cópia.
    if (_sinaisDeJson(json) != null) {
      await _banco.gravarCache(chaveSinais, json);
    }
  });

  Future<void> _atualizarParametros() => _seguro('parâmetros', () async {
    final linhas = await _remoto.parametros().timeout(limite);
    final mapa = <String, double>{};
    for (final l in linhas) {
      final valor = _numero(l['valor']);
      final chave = l['chave'];
      if (chave is! String || valor == null) return;
      mapa[chave] = valor;
    }
    if (mapa.isEmpty) return;
    await _banco.gravarCache(chaveParametros, jsonEncode(mapa));
  });

  Future<void> _seguro(String o, Future<void> Function() acao) async {
    try {
      await acao();
    } catch (e) {
      dev.log('Conteúdo ($o) não atualizado: ${e.runtimeType}', name: 'caneta');
    }
  }

  static double? _numero(Object? v) => switch (v) {
    num n => n.toDouble(),
    String s => double.tryParse(s),
    _ => null,
  };

  static Object? _decodificar(String? texto) {
    if (texto == null) return null;
    try {
      return jsonDecode(texto);
    } on FormatException {
      return null;
    }
  }

  /// Lista válida e não vazia, em ordem; senão null.
  static List<SinalAlarme>? _sinaisDeJson(String? texto) {
    final j = _decodificar(texto);
    if (j is! List || j.isEmpty) return null;
    final sinais = <SinalAlarme>[];
    for (final item in j) {
      if (item is! Map) return null;
      final (codigo, texto, ordem) = (
        item['codigo'],
        item['texto'],
        item['ordem'],
      );
      if (codigo is! String || texto is! String || ordem is! num) return null;
      if (codigo.isEmpty || texto.isEmpty) return null;
      sinais.add(
        SinalAlarme(codigo: codigo, texto: texto, ordem: ordem.toInt()),
      );
    }
    return sinais..sort((a, b) => a.ordem.compareTo(b.ordem));
  }

  static Map<String, double>? _parametrosDeJson(String? texto) {
    final j = _decodificar(texto);
    if (j is! Map || j.isEmpty) return null;
    final mapa = <String, double>{};
    for (final MapEntry(:key, :value) in j.entries) {
      final v = _numero(value);
      if (key is! String || v == null) return null;
      mapa[key] = v;
    }
    return mapa;
  }
}

/// Leitura do servidor. Preenchido em `main`.
final conteudoRemotoProvider = Provider<ConteudoRemoto>(
  (ref) => throw UnimplementedError('conteudoRemotoProvider não configurado'),
);

final conteudoRepositorioProvider = Provider<ConteudoRepositorio>(
  (ref) => ConteudoRepositorio(
    ref.watch(bancoLocalProvider),
    ref.watch(conteudoRemotoProvider),
  ),
);

/// Sinais de alarme para a tela: a cópia local (ou a embutida), atualizada
/// sozinha quando chega uma nova do servidor. Conteúdo global.
final sinaisAlarmeProvider = StreamProvider<List<SinalAlarme>>(
  (ref) => ref.watch(conteudoRepositorioProvider).observarSinaisAlarme(),
);

/// Parâmetros (meta de água) para a tela: a cópia local completada pela
/// embutida, atualizada sozinha quando chega uma nova do servidor.
final parametrosProvider = StreamProvider<Map<String, double>>(
  (ref) => ref.watch(conteudoRepositorioProvider).observarParametros(),
);
