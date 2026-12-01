import 'dart:developer' as dev;

import 'package:caneta_plus/dados/providers.dart';
import 'package:caneta_plus/dados/repositorios/conta_repositorio.dart';
import 'package:caneta_plus/dados/repositorios/conteudo_repositorio.dart';
import 'package:caneta_plus/dados/repositorios/registros_repositorio.dart';
import 'package:caneta_plus/dominio/meta_agua.dart';
import 'package:caneta_plus/telas/agua/textos_agua.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Total de hoje e meta do paciente logado (as telas Água e Hoje usam o
/// mesmo cálculo).
typedef ResumoAgua = ({int total, MetaAgua meta});

/// [ResumoAgua] de agora; null enquanto pesos, água ou meta carregam.
ResumoAgua? resumoAguaDeHoje(WidgetRef ref) {
  final pesos = ref.watch(pesosProvider);
  final agua = ref.watch(aguaProvider);
  final ajustada = ref.watch(metaAguaAjustadaProvider);
  final parametros = ref.watch(parametrosProvider).value ?? parametrosEmbutidos;
  if (!pesos.hasValue || !agua.hasValue || !ajustada.hasValue) return null;
  return (
    total: totalAguaDoDia([
      for (final a in agua.value!) (em: a.registradoEm, ml: a.ml),
    ], ref.watch(relogioProvider)()),
    meta: calcularMetaAgua(
      pesoKg: pesos.value!.firstOrNull?.pesoKg,
      parametros: parametros,
      ajustadaMl: ajustada.value,
    ),
  );
}

/// Por quanto tempo o último toque pode ser desfeito (sem leitor de tela).
const _prazoDesfazer = Duration(seconds: 5);

/// Último toque (em qualquer tela), o único que pode ser desfeito: a barra
/// de desfazer é do app, não da tela.
_Desfazer? _ultimo;

/// Esquece o desfazer pendente e fecha a barra dele: depois de sair da conta
/// ou trocar de paciente, ninguém desfaz o registro de outra pessoa.
void esquecerDesfazerAgua() {
  final ultimo = _ultimo;
  _ultimo = null;
  if (ultimo == null) return;
  ultimo.valido = false;
  if (ultimo._mensageiro.mounted) ultimo._mensageiro.clearSnackBars();
}

/// Ativo desde o primeiro registro de água: a cada troca de paciente (sair,
/// entrar em outra conta), chama [esquecerDesfazerAgua].
final desfazerAguaDaContaProvider = Provider<void>((ref) {
  ref.listen<String?>(pacienteIdAtualProvider, (antes, agora) {
    if (antes != agora) esquecerDesfazerAgua();
  });
});

/// Registra [ml] de água agora (linha, fila e sincronização) e mostra
/// "250 ml registrados." com "Desfazer".
Future<void> adicionarAgua(BuildContext context, WidgetRef ref, int ml) async {
  // Tudo o que o desfazer usa é capturado antes da espera: ele continua
  // funcionando depois de sair da tela (a barra fica no app).
  ref.read(desfazerAguaDaContaProvider);
  final repo = ref.read(registrosRepositorioProvider);
  final mensageiro = ScaffoldMessenger.of(context);
  final leitorDeTela = MediaQuery.accessibleNavigationOf(context);
  final String id;
  try {
    id = await repo.registrarAgua(em: ref.read(relogioProvider)(), ml: ml);
  } catch (e) {
    dev.log('Água não registrada: ${e.runtimeType}', name: 'caneta');
    mensageiro
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text(TextosAgua.erroRegistrar)));
    return;
  }
  _ultimo?.valido = false;
  final desfazer = _Desfazer(id, repo, mensageiro);
  _ultimo = desfazer;
  mensageiro.hideCurrentSnackBar();
  mensageiro
      .showSnackBar(
        SnackBar(
          content: Text(TextosAgua.registrado(ml)),
          duration: _prazoDesfazer,
          // Com leitor de tela a barra não some por tempo: só com o
          // próximo toque, ao ser dispensada ou com o desfazer.
          persist: leitorDeTela,
          action: SnackBarAction(
            label: TextosAgua.desfazer,
            onPressed: desfazer.executar,
          ),
        ),
      )
      .closed
      .then((motivo) {
        // A ação também fecha a barra; ela já foi tratada em executar.
        if (motivo != SnackBarClosedReason.action) desfazer.valido = false;
      });
}

/// Desfazer de um toque: vale enquanto a barra dele estiver na tela e ele
/// for o último. Não depende da tela (que pode já ter sido fechada).
class _Desfazer {
  _Desfazer(this.id, this._repo, this._mensageiro);

  final String id;
  final RegistrosRepositorio _repo;
  final ScaffoldMessengerState _mensageiro;
  var valido = true;

  Future<void> executar() async {
    if (!valido) return;
    valido = false;
    var texto = TextosAgua.desfeito;
    try {
      await _repo.desfazerAgua(id);
    } catch (e) {
      dev.log('Água não desfeita: ${e.runtimeType}', name: 'caneta');
      texto = TextosAgua.erroRegistrar;
    }
    if (!_mensageiro.mounted) return;
    _mensageiro
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(texto)));
  }
}
