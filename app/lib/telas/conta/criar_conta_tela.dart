import 'package:caneta_plus/dados/repositorios/conta_repositorio.dart';
import 'package:caneta_plus/telas/comum/botoes.dart';
import 'package:caneta_plus/telas/conta/campos_conta.dart';
import 'package:caneta_plus/tema/tokens.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Aviso quando o Supabase pede confirmação do e-mail antes de entrar.
const textoConfirmarEmail =
    'Enviamos um link de confirmação para o seu e-mail. Abra o link e depois '
    'entre no app.';

class CriarContaTela extends ConsumerStatefulWidget {
  const CriarContaTela({super.key});

  @override
  ConsumerState<CriarContaTela> createState() => _CriarContaTelaState();
}

class _CriarContaTelaState extends ConsumerState<CriarContaTela> {
  final _form = GlobalKey<FormState>();
  final _nome = TextEditingController();
  final _email = TextEditingController();
  final _senha = TextEditingController();
  bool _enviando = false;
  String? _erro;

  @override
  void dispose() {
    _nome.dispose();
    _email.dispose();
    _senha.dispose();
    super.dispose();
  }

  Future<void> _criar() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _enviando = true;
      _erro = null;
    });
    try {
      final criacao = await ref
          .read(contaRepositorioProvider)
          .criarConta(
            nome: _nome.text.trim(),
            email: _email.text.trim(),
            senha: _senha.text,
          );
      // Com sessão, o roteador leva ao onboarding quando o estado mudar.
      if (criacao == CriacaoConta.confirmarEmail && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(textoConfirmarEmail),
            duration: Duration(seconds: 10),
          ),
        );
        context.pushReplacement('/entrar');
      }
    } catch (e) {
      if (mounted) setState(() => _erro = traduzirErroConta(e));
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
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
                  Text('Criar conta', style: texto.headlineSmall),
                  const SizedBox(height: Espacos.s6),
                  CampoConta(
                    rotulo: 'Nome',
                    controlador: _nome,
                    validador: validarNome,
                    teclado: TextInputType.name,
                    dicasAutopreenchimento: const [AutofillHints.givenName],
                  ),
                  const SizedBox(height: Espacos.s4),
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
                    validador: validarSenhaNova,
                    senha: true,
                    dicasAutopreenchimento: const [AutofillHints.newPassword],
                    acao: TextInputAction.done,
                    aoEnviar: _enviando ? null : _criar,
                  ),
                  if (_erro != null) ...[
                    const SizedBox(height: Espacos.s4),
                    MensagemConta(_erro!),
                  ],
                  const SizedBox(height: Espacos.s6),
                  BotaoPrincipal(
                    texto: 'Criar conta',
                    onPressed: _enviando ? null : _criar,
                  ),
                  const SizedBox(height: Espacos.s3),
                  SizedBox(
                    width: double.infinity,
                    child: TextButton(
                      style: TextButton.styleFrom(
                        minimumSize: const Size(44, 44),
                        foregroundColor: Cores.primary,
                      ),
                      onPressed: () => context.pushReplacement('/entrar'),
                      child: const Text(
                        'Já tenho conta',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
