import 'package:caneta_plus/dados/local/banco.dart';

String _data(DateTime d) {
  final l = d.toLocal();
  return '${l.year.toString().padLeft(4, '0')}-'
      '${l.month.toString().padLeft(2, '0')}-'
      '${l.day.toString().padLeft(2, '0')}';
}

String _instante(DateTime d) => d.toUtc().toIso8601String();

/// Linha local -> JSON do servidor: snake_case, enum do banco, datas
/// `YYYY-MM-DD`, instantes UTC ISO-8601 e `paciente_id` com o dono guardado
/// na própria linha.
Map<String, dynamic> paraJson(Object linha) {
  switch (linha) {
    case Aplicacao a:
      return {
        'id': a.id,
        'paciente_id': BancoLocal.donoDe(linha),
        'aplicada_em': _instante(a.aplicadaEm),
        'dose_texto': a.doseTexto,
        'local': a.local.valorBanco,
      };
    case Sintoma s:
      return {
        'id': s.id,
        'paciente_id': BancoLocal.donoDe(linha),
        'dia': _data(s.dia),
        'nausea': s.nausea,
        'vomito': s.vomito,
        'intestino_preso': s.intestinoPreso,
        'azia': s.azia,
        'cansaco': s.cansaco,
        'tontura': s.tontura,
        'falta_apetite': s.faltaApetite,
        'diarreia': s.diarreia,
        'alarmes': s.alarmes,
        'nota': s.nota,
      };
    case Peso p:
      return {
        'id': p.id,
        'paciente_id': BancoLocal.donoDe(linha),
        'medido_em': _data(p.medidoEm),
        'peso_kg': p.pesoKg,
        'cintura_cm': p.cinturaCm,
      };
    case RegistroAgua g:
      return {
        'id': g.id,
        'paciente_id': BancoLocal.donoDe(linha),
        'registrado_em': _instante(g.registradoEm),
        'ml': g.ml,
      };
  }
  throw ArgumentError('Linha desconhecida: ${linha.runtimeType}');
}

/// Sintomas e pesos são um por paciente e dia no servidor (o mais novo
/// vale); os demais, pelo id.
String onConflictDe(String tabela) => switch (tabela) {
  NomeTabela.sintomas => 'paciente_id,dia',
  NomeTabela.pesos => 'paciente_id,medido_em',
  _ => 'id',
};
