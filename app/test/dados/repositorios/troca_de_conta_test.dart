import 'package:caneta_plus/dados/local/banco.dart';
import 'package:caneta_plus/dados/providers.dart';
import 'package:caneta_plus/dados/repositorios/conta_repositorio.dart';
import 'package:caneta_plus/dados/repositorios/registros_repositorio.dart';
import 'package:caneta_plus/dados/repositorios/tratamento_repositorio.dart';
import 'package:caneta_plus/dominio/modelos.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'conta_falsa.dart';

Future<void> _fluxo() => Future<void>.delayed(const Duration(milliseconds: 20));

Map<String, Object?> _tratamento(String id, int dia) => {
  'id': id,
  'medicamento': 'Semaglutida',
  'dose_texto': '0,5 mg',
  'frequencia': 'semanal',
  'dia_semana': dia,
  'horario': '20:00:00',
  'inicio': '2026-10-01',
};

void main() {
  late String? usuario;
  late BancoLocal banco;
  late ContaFalsa conta;
  late ProviderContainer c;

  setUp(() async {
    usuario = 'A';
    banco = BancoLocal.emMemoria(pacienteAtual: () => usuario ?? '');
    conta = ContaFalsa();
    await banco.salvarAplicacao(
      id: 'a1',
      aplicadaEm: DateTime(2026, 11, 26, 20),
      doseTexto: '0,5 mg',
      local: LocalAplicacao.abdomeEsq,
    );
    await TratamentoLocal(banco).gravar('A', _tratamento('tA', 4));
    c = ProviderContainer(
      overrides: [
        bancoLocalProvider.overrideWithValue(banco),
        usuarioAtualProvider.overrideWithValue(() => usuario),
        contaRepositorioProvider.overrideWithValue(conta),
      ],
    );
    c.listen(aplicacoesProvider, (_, _) {});
    c.listen(tratamentoAtivoProvider, (_, _) {});
    await _fluxo();
    conta.emitir(EstadoConta.pronto);
    await _fluxo();
  });
  tearDown(() async {
    c.dispose();
    await banco.close();
  });

  Future<void> trocarPara(String? novo, {bool comTratamento = false}) async {
    usuario = null;
    conta.emitir(EstadoConta.deslogado);
    await _fluxo();
    usuario = novo;
    if (comTratamento && novo != null) {
      await TratamentoLocal(banco).gravar(novo, _tratamento('t$novo', 6));
    }
    conta.emitir(EstadoConta.pronto);
    await _fluxo();
  }

  test('ao trocar de conta, o histórico mostra só o novo paciente', () async {
    expect(c.read(aplicacoesProvider).value?.map((a) => a.id), ['a1']);
    expect(c.read(pacienteIdAtualProvider), 'A');

    await trocarPara('B');
    expect(c.read(pacienteIdAtualProvider), 'B');
    expect(c.read(aplicacoesProvider).value, isEmpty);

    await c
        .read(registrosRepositorioProvider)
        .registrarAplicacao(
          em: DateTime(2026, 11, 27, 9),
          doseTexto: '1 mg',
          local: LocalAplicacao.coxaDir,
        );
    await _fluxo();
    final lista = c.read(aplicacoesProvider).value!;
    expect(lista.single.pacienteId, 'B');
  });

  test(
    'ao trocar de conta, o tratamento é o do novo paciente (ou nenhum)',
    () async {
      expect(c.read(tratamentoAtivoProvider).value?.diaSemana, 4);
      await trocarPara('B');
      expect(c.read(tratamentoAtivoProvider).value, isNull);
      await trocarPara('C', comTratamento: true);
      expect(c.read(tratamentoAtivoProvider).value?.diaSemana, 6);
    },
  );

  test('deslogado: nenhum paciente e nada no histórico', () async {
    usuario = null;
    conta.emitir(EstadoConta.deslogado);
    await _fluxo();
    expect(c.read(pacienteIdAtualProvider), isNull);
    expect(c.read(aplicacoesProvider).value, isEmpty);
    expect(c.read(tratamentoAtivoProvider).value, isNull);
  });
}
