import 'rotina.dart';

const maxSeriesPorExercicio = 20;

final _formatoCarga = RegExp(r'^\d{1,4}(?:[,.]\d{1,2})?$');
final _formatoRepeticoes = RegExp(r'^\d{1,3}$');

double? lerCargaTreino(String texto) {
  final valor = texto.trim();
  if (!_formatoCarga.hasMatch(valor)) return null;
  return double.parse(valor.replaceAll(',', '.'));
}

int? lerRepeticoesTreino(String texto) {
  final valor = texto.trim();
  if (!_formatoRepeticoes.hasMatch(valor)) return null;
  final repeticoes = int.parse(valor);
  return repeticoes == 0 ? null : repeticoes;
}

class SerieRealizada {
  const SerieRealizada({
    required this.exercicio,
    required this.nome,
    required this.numero,
    required this.repeticoes,
    required this.cargaKg,
  });

  final String exercicio;
  final String nome;
  final int numero;
  final int repeticoes;
  final double? cargaKg;

  JsonRotina toJson() => {
    'exercicio': exercicio,
    'nome': nome,
    'serie': numero,
    'repeticoes': repeticoes,
    'carga_kg': cargaKg,
  };
}

List<SerieRealizada> seriesRealizadasDe(Object? dados) => [
  for (final serie in linhasRotina(dados))
    if (serie
        case {
          'exercicio': final String exercicio,
          'nome': final String nome,
          'serie': final num numero,
          'repeticoes': final num repeticoes,
        }
        when numero >= 1 &&
            numero <= maxSeriesPorExercicio &&
            numero == numero.truncate() &&
            repeticoes >= 1 &&
            repeticoes <= 999 &&
            repeticoes == repeticoes.truncate())
      SerieRealizada(
        exercicio: exercicio,
        nome: nome,
        numero: numero.toInt(),
        repeticoes: repeticoes.toInt(),
        cargaKg: (serie['carga_kg'] as num?)?.toDouble(),
      ),
];
