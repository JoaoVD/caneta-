import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'rotas.dart';
import 'tema/tema.dart';

/// Idioma do app: português do Brasil (datas, seletores, textos do sistema).
const idiomaApp = Locale('pt', 'BR');

/// Traduções do Material, Cupertino e widgets. São as do `material_ui` (as de
/// `flutter_localizations` registram o `MaterialLocalizations` do
/// `package:flutter/material.dart`, que os widgets do `material_ui` não leem).
const traducoesApp = GlobalMaterialLocalizations.delegates;

/// Relógio de 24 h em todo o app, também nos seletores de hora.
Widget relogio24h(BuildContext context, Widget? child) => MediaQuery(
  data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
  child: child!,
);

class CanetaPlusApp extends ConsumerWidget {
  const CanetaPlusApp({super.key, this.usarGoogleFonts = true});

  /// Testes passam `false` (sem buscar a fonte pela rede).
  final bool usarGoogleFonts;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: 'Caneta+',
      theme: temaCanetaPlus(usarGoogleFonts: usarGoogleFonts),
      routerConfig: ref.watch(rotasProvider),
      debugShowCheckedModeBanner: false,
      locale: idiomaApp,
      supportedLocales: const [idiomaApp],
      localizationsDelegates: traducoesApp,
      builder: relogio24h,
    );
  }
}
