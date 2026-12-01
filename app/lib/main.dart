import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'dados/supabase.dart';
import 'inicializacao.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await iniciarSupabase();
  final container = criarContainerDoApp(Supabase.instance.client);
  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const CanetaPlusApp(),
    ),
  );
}
