import 'package:caneta_plus/dominio/rotina.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('troca para receita leve e preserva o registro mais recente', () {
    const dia = '2026-12-01';
    const refeicao = {'momento': 'almoco', 'receita': 'padrao', 'leve': 'leve'};
    final rotina = RotinaSemanal(
      {
        'cardapio': {
          'dias': [
            {
              'dia': dia,
              'refeicoes': [refeicao],
            },
          ],
          'receitas': [
            {'codigo': 'leve'},
            {'codigo': 'padrao'},
          ],
        },
        'registros_refeicao': [
          {
            'dia': dia,
            'momento': 'almoco',
            'proteina_g': 20,
            'atualizado_em': '2026-12-01T15:45:00Z',
          },
        ],
      },
      {
        'nausea:$dia': true,
        'refeicao:$dia:almoco': {
          'proteina_g': 6,
          'atualizado_em': '2026-12-01T15:30:00Z',
        },
      },
    );
    expect(rotina.receita(dia, refeicao)?.codigo, 'leve');
    expect(rotina.proteina(dia), 20);
    expect(
      MomentoRefeicao.doCodigo('lanche_manha'),
      MomentoRefeicao.lancheManha,
    );
  });
}
