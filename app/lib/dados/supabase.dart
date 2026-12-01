import 'package:caneta_plus/dados/sync/remoto.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const _url = String.fromEnvironment('SUPABASE_URL');
const _chaveAnonima = String.fromEnvironment('SUPABASE_ANON_KEY');

/// Inicializa o Supabase com as chaves vindas de `--dart-define`.
Future<void> iniciarSupabase() =>
    Supabase.initialize(url: _url, publishableKey: _chaveAnonima);

/// Id do paciente logado (usado como `paciente_id` nos envios).
String pacienteAtual() => Supabase.instance.client.auth.currentUser!.id;

Remoto criarRemoto() => RemotoSupabase(Supabase.instance.client);
