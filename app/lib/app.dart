import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'rotas.dart';
import 'tema/tema.dart';

class CanetaPlusApp extends ConsumerWidget {
  const CanetaPlusApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: 'Caneta+',
      theme: temaCanetaPlus(),
      routerConfig: ref.watch(rotasProvider),
      debugShowCheckedModeBanner: false,
    );
  }
}
