import 'package:caneta_plus/dados/repositorios/conta_repositorio.dart';
import 'package:caneta_plus/telas/conta/criar_conta_tela.dart';
import 'package:caneta_plus/telas/conta/entrar_tela.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../dados/repositorios/conta_falsa.dart';
import '../ajuda_app.dart';

Widget _criar(ContaFalsa c, {double escala = 1}) => appDeTeste(
  tela: const CriarContaTela(),
  rota: '/criar-conta',
  conta: c,
  escala: escala,
);

Widget _entrar(ContaFalsa c) =>
    appDeTeste(tela: const EntrarTela(), rota: '/entrar', conta: c);

Future<void> _digitar(WidgetTester t, String rotulo, String texto) async {
  await t.enterText(find.widgetWithText(TextFormField, rotulo), texto);
}

void main() {
  group('criar conta', () {
    testWidgets('senha com menos de 8 caracteres mostra o aviso e não envia', (
      tester,
    ) async {
      final conta = ContaFalsa();
      await tester.pumpWidget(_criar(conta));
      await _digitar(tester, 'Nome', 'Ana');
      await _digitar(tester, 'E-mail', 'ana@exemplo.com');
      await _digitar(tester, 'Senha', '1234567');
      await tester.tap(find.text('Criar conta').last);
      await tester.pump();
      expect(find.text('Use pelo menos 8 caracteres.'), findsOneWidget);
      expect(conta.chamadas, isEmpty);
    });

    testWidgets('nome vazio e e-mail inválido são recusados', (tester) async {
      final conta = ContaFalsa();
      await tester.pumpWidget(_criar(conta));
      await _digitar(tester, 'E-mail', 'sem-arroba');
      await _digitar(tester, 'Senha', '12345678');
      await tester.tap(find.text('Criar conta').last);
      await tester.pump();
      expect(find.text('Informe seu nome.'), findsOneWidget);
      expect(find.text('Informe um e-mail válido.'), findsOneWidget);
      expect(conta.chamadas, isEmpty);
    });

    testWidgets('dados válidos chamam criarConta (e-mail sem espaços)', (
      tester,
    ) async {
      final conta = ContaFalsa();
      await tester.pumpWidget(_criar(conta));
      await _digitar(tester, 'Nome', ' Ana ');
      await _digitar(tester, 'E-mail', ' ana@exemplo.com ');
      await _digitar(tester, 'Senha', '12345678');
      await tester.tap(find.text('Criar conta').last);
      await tester.pump();
      expect(conta.chamadas, ['criarConta:Ana:ana@exemplo.com:12345678']);
    });

    testWidgets('sem sessão: pede para confirmar o e-mail e leva a Entrar', (
      tester,
    ) async {
      final conta = ContaFalsa()..criacao = CriacaoConta.confirmarEmail;
      await tester.pumpWidget(_criar(conta));
      await _digitar(tester, 'Nome', 'Ana');
      await _digitar(tester, 'E-mail', 'ana@exemplo.com');
      await _digitar(tester, 'Senha', '12345678');
      await tester.tap(find.text('Criar conta').last);
      await tester.pumpAndSettle();
      expect(find.text('rota:/entrar'), findsOneWidget);
      expect(
        find.text(
          'Enviamos um link de confirmação para o seu e-mail. Abra o link e '
          'depois entre no app.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('com sessão: fica para o roteador levar ao onboarding', (
      tester,
    ) async {
      final conta = ContaFalsa();
      await tester.pumpWidget(_criar(conta));
      await _digitar(tester, 'Nome', 'Ana');
      await _digitar(tester, 'E-mail', 'ana@exemplo.com');
      await _digitar(tester, 'Senha', '12345678');
      await tester.tap(find.text('Criar conta').last);
      await tester.pumpAndSettle();
      expect(find.text('rota:/entrar'), findsNothing);
      expect(find.textContaining('link de confirmação'), findsNothing);
    });

    testWidgets('e-mail já usado mostra a mensagem traduzida', (tester) async {
      final conta = ContaFalsa()
        ..erro = const AuthException('User already registered');
      await tester.pumpWidget(_criar(conta));
      await _digitar(tester, 'Nome', 'Ana');
      await _digitar(tester, 'E-mail', 'ana@exemplo.com');
      await _digitar(tester, 'Senha', '12345678');
      await tester.tap(find.text('Criar conta').last);
      await tester.pumpAndSettle();
      expect(find.text('Já existe uma conta com este e-mail.'), findsOneWidget);
      // O botão volta a ficar habilitado para nova tentativa.
      final botao = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Criar conta'),
      );
      expect(botao.onPressed, isNotNull);
    });

    testWidgets('a 200% em 320 px não estoura', (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_criar(ContaFalsa(), escala: 2));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });

  group('entrar', () {
    testWidgets('credencial inválida mostra a mensagem traduzida', (
      tester,
    ) async {
      final conta = ContaFalsa()
        ..erro = const AuthException('Invalid login credentials');
      await tester.pumpWidget(_entrar(conta));
      await _digitar(tester, 'E-mail', 'ana@exemplo.com');
      await _digitar(tester, 'Senha', 'qualquer-coisa');
      await tester.tap(find.text('Entrar').last);
      await tester.pumpAndSettle();
      expect(find.text('E-mail ou senha incorretos.'), findsOneWidget);
    });

    testWidgets('sem internet mostra a mensagem de conexão', (tester) async {
      final conta = ContaFalsa()
        ..erro = AuthRetryableFetchException(message: 'x');
      await tester.pumpWidget(_entrar(conta));
      await _digitar(tester, 'E-mail', 'ana@exemplo.com');
      await _digitar(tester, 'Senha', 'qualquer-coisa');
      await tester.tap(find.text('Entrar').last);
      await tester.pumpAndSettle();
      expect(
        find.text('Sem conexão. Tente de novo quando estiver online.'),
        findsOneWidget,
      );
    });

    testWidgets('esqueci minha senha chama redefinirSenha e confirma', (
      tester,
    ) async {
      final conta = ContaFalsa();
      await tester.pumpWidget(_entrar(conta));
      await _digitar(tester, 'E-mail', 'ana@exemplo.com');
      await tester.tap(find.text('Esqueci minha senha'));
      await tester.pumpAndSettle();
      expect(conta.chamadas, ['redefinirSenha:ana@exemplo.com']);
      expect(find.text('Enviamos um link para o seu e-mail.'), findsOneWidget);
    });

    testWidgets('esqueci minha senha sem e-mail válido pede o e-mail', (
      tester,
    ) async {
      final conta = ContaFalsa();
      await tester.pumpWidget(_entrar(conta));
      await tester.tap(find.text('Esqueci minha senha'));
      await tester.pumpAndSettle();
      expect(conta.chamadas, isEmpty);
      expect(find.text('Informe um e-mail válido.'), findsOneWidget);
    });

    testWidgets('campos vazios não enviam', (tester) async {
      final conta = ContaFalsa();
      await tester.pumpWidget(_entrar(conta));
      await tester.tap(find.text('Entrar').last);
      await tester.pump();
      expect(conta.chamadas, isEmpty);
      expect(find.text('Informe sua senha.'), findsOneWidget);
    });
  });
}
