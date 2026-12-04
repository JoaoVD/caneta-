import 'dart:convert';

import 'package:caneta_plus/dados/local/banco.dart';
import 'package:caneta_plus/dados/repositorios/rotina_repositorio.dart';
import 'package:caneta_plus/dominio/series_treino.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'editar a sessão atualiza o cache local e o mesmo item na fila',
    () async {
      final banco = BancoLocal.emMemoria(pacienteAtual: () => 'u1');
      addTearDown(banco.close);
      final dia = DateTime(2026, 12, 4, 13);
      var agora = dia;
      final registros = RegistrosRotina(banco, () => 'u1', () => agora, () {});

      await registros.treino(
        dia,
        'parcial',
        series: const [
          SerieRealizada(
            exercicio: 'remada',
            nome: 'Remada',
            numero: 1,
            repeticoes: 10,
            cargaKg: 12.5,
          ),
        ],
      );
      agora = agora.add(const Duration(minutes: 1));
      await registros.treino(
        dia,
        'feito',
        series: const [
          SerieRealizada(
            exercicio: 'remada',
            nome: 'Remada',
            numero: 1,
            repeticoes: 12,
            cargaKg: 12.5,
          ),
        ],
      );

      final item = (await banco.filaOrdenada(paciente: 'u1')).single;
      final cache = jsonDecode(
        (await banco.lerCache('registro_rotina:${item.registroId}'))!,
      ) as Map<String, dynamic>;
      expect(cache['resultado'], 'feito');
      final serie = seriesRealizadasDe(cache['series_realizadas']).single;
      expect((serie.repeticoes, serie.cargaKg), (12, 12.5));
    },
  );
}
