import 'dart:async';
import 'dart:ui';

import 'package:caneta_plus/dados/sync/gatilhos.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late StreamController<List<ConnectivityResult>> conexao;
  late StreamController<AppLifecycleState> ciclo;
  late int chamadas;
  late GatilhosSync gatilhos;

  setUp(() {
    conexao = StreamController<List<ConnectivityResult>>();
    ciclo = StreamController<AppLifecycleState>();
    chamadas = 0;
    gatilhos = GatilhosSync(
      conectividade: conexao.stream,
      ciclo: ciclo.stream,
      sincronizar: () async {
        chamadas++;
      },
    );
  });

  tearDown(() async {
    await gatilhos.parar();
    await conexao.close();
    await ciclo.close();
  });

  Future<void> deixaRodar() => Future<void>.delayed(Duration.zero);

  test('iniciar sincroniza ao abrir o app', () async {
    gatilhos.iniciar();
    await deixaRodar();
    expect(chamadas, 1);
  });

  test('conexão voltando dispara; sem conexão não', () async {
    gatilhos.iniciar();
    await deixaRodar();
    conexao.add([ConnectivityResult.none]);
    await deixaRodar();
    expect(chamadas, 1);
    conexao.add([ConnectivityResult.wifi]);
    await deixaRodar();
    expect(chamadas, 2);
    conexao.add([ConnectivityResult.mobile, ConnectivityResult.wifi]);
    await deixaRodar();
    expect(chamadas, 3);
  });

  test('voltar do segundo plano dispara; outros estados não', () async {
    gatilhos.iniciar();
    await deixaRodar();
    ciclo.add(AppLifecycleState.paused);
    ciclo.add(AppLifecycleState.inactive);
    await deixaRodar();
    expect(chamadas, 1);
    ciclo.add(AppLifecycleState.resumed);
    await deixaRodar();
    expect(chamadas, 2);
  });

  test('após cada novo registro dispara; parar desliga os ouvintes', () async {
    gatilhos.iniciar();
    await deixaRodar();
    gatilhos.aposRegistro();
    await deixaRodar();
    expect(chamadas, 2);
    await gatilhos.parar();
    expect(conexao.hasListener, isFalse);
    expect(ciclo.hasListener, isFalse);
  });

  test('erro no sincronizar não derruba o ouvinte', () async {
    var n = 0;
    final g = GatilhosSync(
      conectividade: conexao.stream,
      ciclo: ciclo.stream,
      sincronizar: () async {
        n++;
        throw StateError('falhou');
      },
    )..iniciar();
    await deixaRodar();
    ciclo.add(AppLifecycleState.resumed);
    await deixaRodar();
    expect(n, 2);
    await g.parar();
  });
}
