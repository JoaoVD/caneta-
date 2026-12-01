import 'package:caneta_plus/dados/local/banco.dart';
import 'package:caneta_plus/dados/repositorios/perfil_repositorio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late BancoLocal banco;
  late PerfilLocal perfil;

  setUp(() {
    banco = BancoLocal.emMemoria(pacienteAtual: () => 'u1');
    perfil = PerfilLocal(banco);
  });
  tearDown(() => banco.close());

  test('guarda o nome em perfil:<id>, só para esse paciente', () async {
    await perfil.atualizar('u1', (_) async => 'Marina Souza');
    final linha = await banco.select(banco.cache).getSingle();
    expect(linha.chave, 'perfil:u1');
    expect(await perfil.observarNome('u1').first, 'Marina Souza');
    expect(await perfil.observarNome('u2').first, isNull);
  });

  test('sem conexão ou sem linha no servidor: mantém o guardado', () async {
    await perfil.atualizar('u1', (_) async => 'Marina');
    await perfil.atualizar('u1', (_) async => throw Exception('offline'));
    expect(await perfil.observarNome('u1').first, 'Marina');
    await perfil.atualizar('u1', (_) async => null);
    expect(await perfil.observarNome('u1').first, 'Marina');
  });

  test(
    'lê o nome do paciente pedido; conta trocada no meio: não grava',
    () async {
      String? pedido;
      await perfil.atualizar('u7', (id) async {
        pedido = id;
        return 'Ana';
      });
      expect(pedido, 'u7');
      await perfil.atualizar('u1', (_) async => 'Bia', aindaAtual: () => false);
      expect(await perfil.observarNome('u1').first, isNull);
    },
  );

  test('cache corrompido: sem nome', () async {
    await banco.gravarCache('perfil:u1', 'não é json');
    expect(await perfil.observarNome('u1').first, isNull);
  });
}
