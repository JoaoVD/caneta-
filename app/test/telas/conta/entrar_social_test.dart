import 'package:caneta_plus/dados/repositorios/login_social.dart';
import 'package:caneta_plus/telas/boas_vindas/boas_vindas_tela.dart';
import 'package:caneta_plus/telas/conta/entrar_tela.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../dados/repositorios/conta_falsa.dart';
import '../ajuda_app.dart';

const _google = 'Continuar com o Google';
const _apple = 'Continuar com a Apple';
const _msgFalha = 'Não foi possível entrar. Tente de novo.';

final _soIos = TargetPlatformVariant.only(TargetPlatform.iOS);
final _soAndroid = TargetPlatformVariant.only(TargetPlatform.android);

/// As duas telas que oferecem o login social.
final _telas = <String, Widget Function(ContaFalsa, double, {bool google})>{
  'Entrar': (c, e, {google = true}) => appDeTeste(
    tela: const EntrarTela(),
    rota: '/entrar',
    conta: c,
    escala: e,
    googleConfigurado: google,
  ),
  'Boas-vindas': (c, e, {google = true}) => appDeTeste(
    tela: const BoasVindasTela(),
    rota: '/boas-vindas',
    conta: c,
    escala: e,
    googleConfigurado: google,
  ),
};

void _janela(WidgetTester tester, Size tamanho) {
  tester.view.physicalSize = tamanho;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<void> _tocar(WidgetTester tester, String texto) async {
  await tester.ensureVisible(find.text(texto));
  await tester.pumpAndSettle();
  await tester.tap(find.text(texto));
  await tester.pumpAndSettle();
}

Finder _alvo(String texto) => find.ancestor(
  of: find.text(texto),
  matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
);

void main() {
  for (final MapEntry(key: nome, value: montar) in _telas.entries) {
    group(nome, () {
      testWidgets('no iOS mostra Google e Apple', (tester) async {
        _janela(tester, const Size(390, 1400));
        await tester.pumpWidget(montar(ContaFalsa(), 1));
        expect(find.text(_google), findsOneWidget);
        expect(find.text(_apple), findsOneWidget);
      }, variant: _soIos);

      testWidgets('no Android mostra só o Google', (tester) async {
        _janela(tester, const Size(390, 1400));
        await tester.pumpWidget(montar(ContaFalsa(), 1));
        expect(find.text(_google), findsOneWidget);
        expect(find.text(_apple), findsNothing);
      }, variant: _soAndroid);

      testWidgets('sem configuração não mostra o Google (Apple fica)', (
        tester,
      ) async {
        _janela(tester, const Size(390, 1400));
        await tester.pumpWidget(montar(ContaFalsa(), 1, google: false));
        expect(find.text(_google), findsNothing);
        expect(find.text(_apple), findsOneWidget);
      }, variant: _soIos);

      testWidgets('cada botão chama o método certo', (tester) async {
        _janela(tester, const Size(390, 1400));
        final conta = ContaFalsa();
        await tester.pumpWidget(montar(conta, 1));
        await _tocar(tester, _google);
        await _tocar(tester, _apple);
        expect(conta.chamadas, ['entrarComGoogle', 'entrarComApple']);
      }, variant: _soIos);

      testWidgets('falha mostra a mensagem traduzida e libera os botões', (
        tester,
      ) async {
        _janela(tester, const Size(390, 1400));
        final conta = ContaFalsa()..erro = const FalhaLoginSocial();
        await tester.pumpWidget(montar(conta, 1));
        await _tocar(tester, _apple);
        expect(find.text(_msgFalha), findsOneWidget);
        final botao = tester.widget<ButtonStyleButton>(_alvo(_google));
        expect(botao.onPressed, isNotNull);
      }, variant: _soIos);

      testWidgets('cancelar a janela nativa não mostra mensagem', (
        tester,
      ) async {
        _janela(tester, const Size(390, 1400));
        final conta = ContaFalsa()..erro = const LoginCancelado();
        await tester.pumpWidget(montar(conta, 1));
        await _tocar(tester, _google);
        expect(conta.chamadas, ['entrarComGoogle']);
        expect(find.text(_msgFalha), findsNothing);
        expect(
          find.text('Não foi possível concluir. Tente de novo.'),
          findsNothing,
        );
      }, variant: _soIos);

      testWidgets('a 200% em 320 px não estoura e os alvos têm 44+', (
        tester,
      ) async {
        _janela(tester, const Size(320, 640));
        await tester.pumpWidget(montar(ContaFalsa(), 2));
        await tester.pumpAndSettle();
        for (final t in [_google, _apple]) {
          await tester.ensureVisible(find.text(t));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          final tamanho = tester.getSize(_alvo(t));
          expect(tamanho.height, greaterThanOrEqualTo(44), reason: t);
          expect(tamanho.width, lessThanOrEqualTo(320), reason: t);
        }
      }, variant: _soIos);
    });
  }
}
