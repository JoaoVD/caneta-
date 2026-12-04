import 'package:caneta_plus/dados/providers.dart';
import 'package:caneta_plus/dados/repositorios/lembretes_habitos_repositorio.dart';
import 'package:caneta_plus/dominio/lembretes_habitos.dart';
import 'package:caneta_plus/notificacoes/lembretes_providers.dart';
import 'package:caneta_plus/tema/tokens.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class LembretesTela extends ConsumerStatefulWidget {
  const LembretesTela({super.key});

  @override
  ConsumerState<LembretesTela> createState() => _LembretesTelaState();
}

class _LembretesTelaState extends ConsumerState<LembretesTela> {
  bool _salvando = false;

  void _avisar(String mensagem) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(mensagem)));
  }

  Future<void> _salvar(
    TipoLembreteHabito tipo,
    HorariosLembrete horarios, {
    bool pedirPermissao = false,
  }) async {
    if (_salvando) return;
    final usuario = ref.read(usuarioAtualProvider);
    final id = usuario();
    if (id == null) return;
    if (tipo == TipoLembreteHabito.refeicoes && horarios.ativo) {
      final validoAte = ref.read(validadeLembretesRefeicoesProvider).value;
      if (validoAte == null ||
          !validoAte.isAfter(ref.read(relogioProvider)())) {
        _avisar('Os lembretes de refeições estão disponíveis no Premium.');
        return;
      }
    }
    final local = ref.read(lembretesHabitosLocalProvider);
    final reagendar = ref.read(reagendarLembretesProvider);
    setState(() => _salvando = true);
    try {
      if (pedirPermissao &&
          !await ref.read(lembretesProvider).pedirPermissao()) {
        _avisar(
          'Permita as notificações do Caneta+ nas configurações do celular.',
        );
        return;
      }
      if (!mounted || usuario() != id) return;
      await local.alterar(
        id,
        tipo,
        horarios,
        contaAtual: () => usuario() == id,
      );
      if (usuario() == id) await reagendar();
    } catch (_) {
      _avisar('Não foi possível ajustar os lembretes. Tente novamente.');
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  Future<void> _executarAcao(Future<void> Function() acao) async {
    if (_salvando) return;
    setState(() => _salvando = true);
    try {
      await acao();
    } catch (_) {
      _avisar(
        'Não foi possível testar ou ajustar os lembretes. Tente de novo.',
      );
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  Future<void> _testarNotificacao() => _executarAcao(() async {
    final lembretes = ref.read(lembretesProvider);
    if (!await lembretes.pedirPermissao()) {
      _avisar(
        'Permita as notificações do Caneta+ nas configurações do celular.',
      );
    } else if (mounted) {
      await lembretes.mostrarTeste();
    }
  });

  Future<void> _permitirHorarioExato() => _executarAcao(() async {
    final reagendar = ref.read(reagendarLembretesProvider);
    final permitido = await ref.read(lembretesProvider).pedirHorarioExato();
    if (!mounted) return;
    if (permitido == true) {
      await reagendar();
      _avisar('Horário exato permitido. Os lembretes foram atualizados.');
    } else if (permitido == false) {
      _avisar('Sem essa permissão, o Android pode atrasar os lembretes.');
    }
  });

  Future<void> _editar(
    TipoLembreteHabito tipo,
    HorariosLembrete horarios, [
    int? anterior,
  ]) async {
    final minuto = anterior ?? horarios.minutos.lastOrNull ?? 720;
    final escolhido = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: minuto ~/ 60, minute: minuto % 60),
    );
    if (escolhido == null || !mounted) return;
    final valor = escolhido.hour * 60 + escolhido.minute;
    if (valor == anterior) return;
    if (horarios.minutos.contains(valor)) {
      _avisar('Esse horário já está na lista.');
      return;
    }
    await _salvar(
      tipo,
      horarios.com(
        minutos: [...horarios.minutos.where((m) => m != anterior), valor],
      ),
    );
  }

  Widget _secao(
    String nome,
    TipoLembreteHabito tipo,
    HorariosLembrete horarios,
    HorariosLembrete padrao,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(nome),
          value: horarios.ativo,
          onChanged: _salvando
              ? null
              : (ativo) => _salvar(
                  tipo,
                  horarios.com(
                    ativo: ativo,
                    minutos: horarios.minutos.isEmpty ? padrao.minutos : null,
                  ),
                  pedirPermissao: ativo,
                ),
        ),
        if (horarios.ativo) ...[
          for (final minuto in horarios.minutos)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.schedule),
              title: Text(
                TimeOfDay(
                  hour: minuto ~/ 60,
                  minute: minuto % 60,
                ).format(context),
              ),
              subtitle: const Text('Toque para editar'),
              onTap: _salvando ? null : () => _editar(tipo, horarios, minuto),
              trailing: IconButton(
                tooltip: 'Remover horário',
                icon: const Icon(Icons.close),
                onPressed: _salvando
                    ? null
                    : () => _salvar(
                        tipo,
                        horarios.com(
                          minutos: horarios.minutos.where((m) => m != minuto),
                        ),
                      ),
              ),
            ),
          if (horarios.minutos.length < maxHorariosPorHabito)
            TextButton.icon(
              onPressed: _salvando ? null : () => _editar(tipo, horarios),
              icon: const Icon(Icons.add),
              label: const Text('Adicionar horário'),
            ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final preferencias = ref.watch(preferenciasLembretesProvider);
    final acesso = ref.watch(validadeLembretesRefeicoesProvider);
    final ate = acesso.value;
    final premium = ate != null && ate.isAfter(ref.watch(relogioProvider)());
    return Scaffold(
      appBar: AppBar(title: const Text('Lembretes')),
      body: SafeArea(
        child: preferencias.when(
          loading: () => const Center(
            child: CircularProgressIndicator(
              semanticsLabel: 'Carregando lembretes',
            ),
          ),
          error: (_, _) => const Center(
            child: Text('Não foi possível carregar os horários.'),
          ),
          data: (dados) => ListView(
            padding: const EdgeInsets.all(Espacos.s4),
            children: [
              OutlinedButton.icon(
                onPressed: _salvando ? null : _testarNotificacao,
                icon: const Icon(Icons.notifications_active_outlined),
                label: const Text('Enviar notificação de teste'),
              ),
              if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android)
                TextButton(
                  onPressed: _salvando ? null : _permitirHorarioExato,
                  child: const Text('Permitir lembretes no horário exato'),
                ),
              const SizedBox(height: Espacos.s3),
              _secao(
                'Água',
                TipoLembreteHabito.agua,
                dados.agua,
                PreferenciasLembretesHabitos.aguaPadrao,
              ),
              const Text(
                'Escolha seus horários para receber um lembrete de água todos os dias.',
              ),
              const Divider(height: Espacos.s8),
              if (premium) ...[
                _secao(
                  'Refeições',
                  TipoLembreteHabito.refeicoes,
                  dados.refeicoes,
                  PreferenciasLembretesHabitos.refeicoesPadrao,
                ),
                const Text(
                  'Os lembretes de refeições são renovados quando você abre o app.',
                ),
              ] else ...[
                Text(
                  'Refeições',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: Espacos.s2),
                Text(
                  acesso.isLoading ? 'Verificando seu plano…' : 'Os lembretes de refeições estão disponíveis no Caneta+ Premium.',
                ),
                if (!acesso.isLoading)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      onPressed: () => context.push('/assinatura'),
                      child: const Text('Ver planos'),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
