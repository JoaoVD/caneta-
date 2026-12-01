import 'datas.dart';

typedef JsonRotina = Map<String, dynamic>;

enum MomentoRefeicao {
  cafe('Café da manhã'),
  lancheManha('Lanche da manhã', 'lanche_manha'),
  almoco('Almoço'),
  lanche('Lanche'),
  jantar('Jantar'),
  ceia('Ceia');

  const MomentoRefeicao(this.rotulo, [this._codigo]);
  final String rotulo;
  final String? _codigo;
  String get codigo => _codigo ?? name;
  static MomentoRefeicao doCodigo(String codigo) =>
      values.firstWhere((momento) => momento.codigo == codigo);
}

DateTime inicioSemana(DateTime dia) {
  final d = soData(dia);
  return DateTime(d.year, d.month, d.day + 1 - d.weekday);
}

String chaveDia(DateTime dia) => soData(dia).toIso8601String().split('T').first;

class Receita {
  Receita(this.dados);

  final JsonRotina dados;
  String get codigo => dados['codigo'] as String;
  String get nome => dados['nome'] as String;
  String get preparo => dados['preparo'] as String;
  String get porcao => dados['porcao'] as String;
  int get minutos => dados['minutos'] as int;
  int get proteina => dados['proteina_g'] as int;
  bool get leve => dados['leve'] as bool;
  List<String> get ingredientes =>
      (dados['ingredientes'] as List).cast<String>();
  bool servePara(MomentoRefeicao momento) =>
      (dados['momentos'] as List).contains(momento.codigo);
}

class RotinaSemanal {
  RotinaSemanal(this.dados, this.locais);

  final JsonRotina dados;
  final JsonRotina locais;

  bool get premium => dados['premium'] == true;
  JsonRotina? get preferencias => dados['preferencias'] as JsonRotina?;
  int? get meta => dados['meta_proteina'] as int?;
  int? get aderencia => dados['aderencia_treino'] as int?;
  bool get progressao => dados['sugerir_progressao'] == true;

  JsonRotina get _cardapio => dados['cardapio'] as JsonRotina? ?? {};
  bool get restricaoDesconhecida => _cardapio['restricao_desconhecida'] == true;
  List<Receita> get receitas =>
      linhasRotina(_cardapio['receitas']).map(Receita.new).toList();
  List<JsonRotina> get treinos => linhasRotina(dados['treinos']);

  List<JsonRotina> refeicoes(String dia) => linhasRotina(
    linhasRotina(_cardapio['dias'])
        .where((d) => d['dia'] == dia)
        .firstOrNull?['refeicoes'],
  );

  JsonRotina? treino(String dia) =>
      treinos.where((t) => t['dia'] == dia).firstOrNull;
  bool modoNausea(String dia) => locais['nausea:$dia'] == true;

  Receita? receita(String dia, JsonRotina refeicao) {
    final emModoNausea = modoNausea(dia);
    final momento = refeicao['momento'];
    final codigo =
        locais['troca:$dia:$momento:$emModoNausea'] ??
        refeicao[emModoNausea ? 'leve' : 'receita'];
    final opcoes = receitas.where((r) => r.codigo == codigo);
    return opcoes.firstOrNull;
  }

  JsonRotina? registroRefeicao(String dia, String momento) => _registro(
    'refeicao:$dia:$momento',
    linhasRotina(dados['registros_refeicao'])
        .where((r) => r['dia'] == dia && r['momento'] == momento)
        .firstOrNull,
  );

  JsonRotina? registroTreino(String dia) => _registro(
    'treino:$dia',
    linhasRotina(dados['registros_treino'])
        .where((r) => r['dia'] == dia)
        .firstOrNull,
  );

  JsonRotina? _registro(String chave, JsonRotina? remoto) {
    final local = locais[chave] as JsonRotina?;
    if (local == null) return remoto;
    if (remoto == null) return local;
    final alteradoLocal = DateTime.parse(local['atualizado_em'] as String);
    final alteradoRemoto = DateTime.parse(remoto['atualizado_em'] as String);
    return alteradoLocal.isAfter(alteradoRemoto) ? local : remoto;
  }

  int proteina(String dia) => refeicoes(dia).fold(
    0,
    (soma, r) =>
        soma +
        (registroRefeicao(dia, r['momento'] as String)?['proteina_g'] as int? ??
            0),
  );

  int get treinosFeitos => treinos
      .where((t) => registroTreino(t['dia'] as String)?['resultado'] == 'feito')
      .length;

  List<String> get listaDeCompras {
    final itens = <String>{};
    for (final d in linhasRotina(_cardapio['dias'])) {
      final dia = d['dia'] as String;
      for (final refeicao in refeicoes(dia)) {
        itens.addAll(receita(dia, refeicao)?.ingredientes ?? []);
      }
    }
    return itens.toList()..sort();
  }
}

List<JsonRotina> linhasRotina(Object? valor) =>
    (valor as List? ?? const []).cast<JsonRotina>();
