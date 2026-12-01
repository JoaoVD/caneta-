import 'package:caneta_plus/dados/local/banco.dart';
import 'package:caneta_plus/dominio/modelos.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'limparTudo esvazia todas as tabelas, inclusive fila, falhas e cache',
    () async {
      final banco = BancoLocal.emMemoria(pacienteAtual: () => 'p1');
      addTearDown(banco.close);
      final dia = DateTime(2026, 12, 1);
      await banco.salvarAplicacao(
        id: BancoLocal.novoId(),
        aplicadaEm: dia,
        doseTexto: '0,25 mg',
        local: LocalAplicacao.coxaEsq,
      );
      await banco.salvarSintoma(dia: dia, nausea: 2);
      await banco.salvarPeso(
        id: BancoLocal.novoId(),
        medidoEm: dia,
        pesoKg: 80,
      );
      await banco.salvarAgua(
        id: BancoLocal.novoId(),
        registradoEm: dia,
        ml: 250,
      );
      final item = (await banco.filaOrdenada()).first;
      await banco.moverParaFalhas(item, 'erro');
      await banco
          .into(banco.cache)
          .insert(
            CacheCompanion.insert(
              chave: 'k',
              json: '{}',
              atualizadoEm: DateTime.utc(2026, 12, 1),
            ),
          );
      expect(await banco.contarFila(), greaterThan(0));

      await banco.limparTudo();

      for (final t in banco.allTables) {
        final linhas = await banco.select(t).get();
        expect(linhas, isEmpty, reason: t.actualTableName);
      }
    },
  );
}
