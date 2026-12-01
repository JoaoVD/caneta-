import 'dart:async';

import 'package:caneta_plus/dados/conexao.dart';
import 'package:caneta_plus/dados/local/banco.dart';
import 'package:caneta_plus/dados/providers.dart';
import 'package:caneta_plus/dados/repositorios/conta_repositorio.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'repositorios/conta_falsa.dart';

Future<void> _fluxo() => Future<void>.delayed(const Duration(milliseconds: 20));

void main() {
  late BancoLocal banco;
  late StreamController<List<ConnectivityResult>> conexao;
  late Future<List<ConnectivityResult>> Function() verificar;
  late ProviderContainer c;

  setUp(() {
    banco = BancoLocal.emMemoria(pacienteAtual: () => 'u1');
    conexao = StreamController.broadcast();
    verificar = () async => [ConnectivityResult.none];
    c = ProviderContainer(
      overrides: [
        bancoLocalProvider.overrideWithValue(banco),
        usuarioAtualProvider.overrideWithValue(() => 'u1'),
        contaRepositorioProvider.overrideWithValue(
          ContaFalsa(EstadoConta.pronto),
        ),
        conectividadeProvider.overrideWithValue(conexao.stream),
        verificarConexaoProvider.overrideWithValue(() => verificar()),
      ],
    );
    c.listen(avisoSemConexaoProvider, (_, _) {});
  });
  tearDown(() async {
    c.dispose();
    await banco.close();
  });

  test('sem fila pendente: sem aviso, mesmo offline', () async {
    await _fluxo();
    expect(c.read(avisoSemConexaoProvider), isFalse);
  });

  test('fila pendente e sem conexão: aviso; a conexão volta: some', () async {
    await banco.salvarAgua(id: 'a1', registradoEm: DateTime(2026, 12), ml: 250);
    await _fluxo();
    expect(c.read(avisoSemConexaoProvider), isTrue);

    conexao.add([ConnectivityResult.wifi]);
    await _fluxo();
    expect(c.read(avisoSemConexaoProvider), isFalse);

    conexao.add([ConnectivityResult.none]);
    await _fluxo();
    expect(c.read(avisoSemConexaoProvider), isTrue);
  });

  test('fila pendente com conexão: sem aviso', () async {
    verificar = () async => [ConnectivityResult.mobile];
    c.invalidate(semConexaoProvider);
    await banco.salvarAgua(id: 'a1', registradoEm: DateTime(2026, 12), ml: 250);
    await _fluxo();
    expect(c.read(avisoSemConexaoProvider), isFalse);
  });

  test('a fila de outro paciente não conta', () async {
    expect(await banco.observarContagemFila(paciente: 'u2').first, 0);
    await banco.salvarAgua(id: 'a1', registradoEm: DateTime(2026, 12), ml: 250);
    expect(await banco.observarContagemFila(paciente: 'u2').first, 0);
    expect(await banco.observarContagemFila(paciente: 'u1').first, 1);
  });

  test('verificação que falha: segue pelas mudanças, sem erro', () async {
    verificar = () async => throw Exception('plugin');
    c.invalidate(semConexaoProvider);
    await banco.salvarAgua(id: 'a1', registradoEm: DateTime(2026, 12), ml: 250);
    await _fluxo();
    expect(c.read(semConexaoProvider).hasError, isFalse);
    expect(c.read(avisoSemConexaoProvider), isFalse);

    conexao.add([ConnectivityResult.none]);
    await _fluxo();
    expect(c.read(avisoSemConexaoProvider), isTrue);
  });

  test('mudança que chega antes da verificação não se perde', () async {
    final resposta = Completer<List<ConnectivityResult>>();
    verificar = () => resposta.future;
    c.invalidate(semConexaoProvider);
    await banco.salvarAgua(id: 'a1', registradoEm: DateTime(2026, 12), ml: 250);
    await _fluxo();
    conexao.add([ConnectivityResult.none]);
    await _fluxo();
    expect(c.read(avisoSemConexaoProvider), isTrue);

    // A verificação antiga (ainda com conexão) não desfaz a mudança.
    resposta.complete([ConnectivityResult.wifi]);
    await _fluxo();
    expect(c.read(avisoSemConexaoProvider), isTrue);
  });
}
