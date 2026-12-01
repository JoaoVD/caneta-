import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

import 'tokens.dart';

TextStyle _estilo(
  double tamanho,
  double altura,
  FontWeight peso, {
  double espacamento = 0,
  Color cor = Cores.ink,
}) {
  return TextStyle(
    fontSize: tamanho,
    height: altura / tamanho,
    fontWeight: peso,
    letterSpacing: espacamento,
    color: cor,
  );
}

/// Os 7 estilos de texto de `design/tokens.json` mapeados no [TextTheme].
///
/// display=displaySmall, title-1=headlineSmall, title-2=titleMedium,
/// body=bodyLarge, body-strong=bodyMedium (w600), caption=bodySmall,
/// overline=labelSmall.
TextTheme textoCanetaPlus() {
  return TextTheme(
    displaySmall: _estilo(40, 44, FontWeight.w800, espacamento: -0.8),
    headlineSmall: _estilo(26, 32, FontWeight.w800, espacamento: -0.5),
    titleMedium: _estilo(19, 26, FontWeight.w700),
    bodyLarge: _estilo(16, 24, FontWeight.w400),
    bodyMedium: _estilo(15, 22, FontWeight.w600),
    bodySmall: _estilo(13, 18, FontWeight.w500, cor: Cores.inkMuted),
    labelSmall: _estilo(12, 16, FontWeight.w600, espacamento: 1),
  );
}

OutlineInputBorder _bordaCampo(Color cor, {double largura = 1}) =>
    OutlineInputBorder(
      borderRadius: BorderRadius.circular(Raios.sm),
      borderSide: BorderSide(color: cor, width: largura),
    );

/// Tema da marca.
///
/// [usarGoogleFonts] aplica Plus Jakarta Sans via `google_fonts` (busca a
/// fonte em tempo de execução e a guarda em cache). Os testes passam `false`
/// para não depender de rede nem de arquivos de fonte; os tamanhos, pesos e
/// alturas continuam idênticos, só muda a família.
ThemeData temaCanetaPlus({bool usarGoogleFonts = true}) {
  final base = textoCanetaPlus();
  final texto = usarGoogleFonts
      ? GoogleFonts.plusJakartaSansTextTheme(base)
      : base;

  const esquema = ColorScheme.light(
    primary: Cores.primary,
    onPrimary: Cores.card,
    primaryContainer: Cores.primaryTint,
    onPrimaryContainer: Cores.primaryStrong,
    secondary: Cores.accent,
    onSecondary: Cores.ink,
    surface: Cores.surface,
    onSurface: Cores.ink,
    onSurfaceVariant: Cores.inkMuted,
    outline: Cores.borderStrong,
    outlineVariant: Cores.border,
    error: Cores.danger,
    onError: Cores.card,
    errorContainer: Cores.dangerTint,
    onErrorContainer: Cores.danger,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: esquema,
    scaffoldBackgroundColor: Cores.surface,
    textTheme: texto,
    appBarTheme: AppBarTheme(
      backgroundColor: Cores.surface,
      foregroundColor: Cores.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: texto.headlineSmall,
    ),
    dividerColor: Cores.border,
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: Cores.card,
      labelStyle: texto.bodyLarge?.copyWith(color: Cores.inkMuted),
      errorStyle: texto.bodySmall?.copyWith(color: Cores.danger),
      border: _bordaCampo(Cores.borderStrong),
      enabledBorder: _bordaCampo(Cores.borderStrong),
      focusedBorder: _bordaCampo(Cores.primary, largura: 2),
      errorBorder: _bordaCampo(Cores.danger),
      focusedErrorBorder: _bordaCampo(Cores.danger, largura: 2),
    ),
  );
}
