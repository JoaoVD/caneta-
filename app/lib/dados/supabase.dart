import 'package:supabase_flutter/supabase_flutter.dart';

// Vêm de `--dart-define-from-file=env/dev.json` (veja app/README.md).
const _url = String.fromEnvironment('SUPABASE_URL');
const _chaveAnonima = String.fromEnvironment('SUPABASE_ANON_KEY');

/// Inicializa o Supabase. Falha cedo, com mensagem clara, se faltar a
/// configuração.
Future<void> iniciarSupabase() {
  if (_url.isEmpty || _chaveAnonima.isEmpty) {
    throw StateError(
      'SUPABASE_URL e SUPABASE_ANON_KEY não configurados. Rode com '
      '--dart-define-from-file=env/dev.json (modelo em env/exemplo.json.txt).',
    );
  }
  return Supabase.initialize(url: _url, publishableKey: _chaveAnonima);
}
