import 'package:caneta_plus/dados/repositorios/conta_repositorio.dart';
import 'package:caneta_plus/telas/comum/botoes.dart';
import 'package:caneta_plus/telas/conta/campos_conta.dart';
import 'package:caneta_plus/telas/conta/entrar_social.dart';
import 'package:caneta_plus/tema/tokens.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class EntrarTela extends ConsumerStatefulWidget {
  const EntrarTela({super.key});

  @override
  ConsumerState<EntrarTela> createState() => _EntrarTelaState();
}

class _EntrarTelaState extends ConsumerState<EntrarTela> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _senha = TextEditingController();
  bool _enviando = false;
  String? _erro;
  String? _aviso;

  @override
  void dispose() {
    _email.dispose();
    _senha.dispose();
    super.dispose();
  }

  Future<void> _executar(Future<void> Function() acao, {String? aviso}) async {
    setState(() {
      _enviando = true;
      _erro = null;
      _aviso = null;
    });
    try {
      await acao();
      if (mounted && aviso != null) setState(() => _aviso = aviso);
      // Ao entrar, o roteador leva à tela certa quando o estado mudar.
    } catch (e) {
      if (mounted) setState(() => _erro = traduzirErroConta(e));
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  Future<void> _entrar() async {
    if (!_form.currentState!.validate()) return;
    await _executar(
      () => ref
          .read(contaRepositorioProvider)
          .entrar(_email.text.trim(), _senha.text),
    );
  }

  Future<void> _esqueciSenha() async {
    final problema = validarEmail(_email.text);
    if (problema != null) {
      // Mostra o aviso do campo de e-mail.
      _form.currentState!.validate();
      return;
    }
    await _executar(
      () =>
          ref.read(contaRepositorioProvider).redefinirSenha(_email.text.trim()),
      aviso: 'Enviamos um link para o seu e-mail.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final texto = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(Espacos.s6),
          child: AutofillGroup(
            child: Form(
              key: _form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Entrar', style: texto.headlineSmall),
                  const SizedBox(height: Espacos.s6),
                  CampoConta(
                    rotulo: 'E-mail',
                    controlador: _email,
                    validador: validarEmail,
                    teclado: TextInputType.emailAddress,
                    dicasAutopreenchimento: const [AutofillHints.email],
                  ),
                  const SizedBox(height: Espacos.s4),
                  CampoConta(
                    rotulo: 'Senha',
                    controlador: _senha,
                    validador: validarSenhaInformada,
                    senha: true,
                    dicasAutopreenchimento: const [AutofillHints.password],
                    acao: TextInputAction.done,
                    aoEnviar: _enviando ? null : _entrar,
                  ),
                  if (_erro != null) ...[
                    const SizedBox(height: Espacos.s4),
                    MensagemConta(_erro!),
                  ],
                  if (_aviso != null) ...[
                    const SizedBox(height: Espacos.s4),
                    MensagemConta(_aviso!, erro: false),
                  ],
                  const SizedBox(height: Espacos.s6),
                  BotaoPrincipal(
                    texto: 'Entrar',
                    onPressed: _enviando ? null : _entrar,
                  ),
                  const SizedBox(height: Espacos.s3),
                  SizedBox(
                    width: double.infinity,
                    child: TextButton(
                      style: TextButton.styleFrom(
                        minimumSize: const Size(44, 44),
                        foregroundColor: Cores.primary,
                      ),
                      onPressed: _enviando ? null : _esqueciSenha,
                      child: const Text(
                        'Esqueci minha senha',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: double.infinity,
                    child: TextButton(
                      style: TextButton.styleFrom(
                        minimumSize: const Size(44, 44),
                        foregroundColor: Cores.primary,
                      ),
                      onPressed: () => context.pushReplacement('/criar-conta'),
                      child: const Text(
                        'Criar conta',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                  const SizedBox(height: Espacos.s4),
                  const EntrarSocial(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
