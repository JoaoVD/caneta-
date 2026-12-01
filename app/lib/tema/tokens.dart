import 'package:flutter/painting.dart';

/// Cores da marca. Espelham `design/tokens.json`; o teste `tokens_test.dart`
/// falha se o JSON mudar sem este arquivo.
class Cores {
  const Cores._();

  static const Color primary = Color(0xFF0F766E);
  static const Color primaryStrong = Color(0xFF0B5550);
  static const Color primarySoft = Color(0xFF99D3CB);
  static const Color primaryTint = Color(0xFFE3F2EF);
  static const Color accent = Color(0xFFFF5A47);
  static const Color accentStrong = Color(0xFFD93A28);
  static const Color surface = Color(0xFFF4F9F8);
  static const Color card = Color(0xFFFFFFFF);
  static const Color border = Color(0xFFE1ECEA);
  static const Color borderStrong = Color(0xFFC7DAD6);
  static const Color ink = Color(0xFF0F1F1D);
  static const Color inkMuted = Color(0xFF4B5F5C);
  static const Color danger = Color(0xFFB42318);
  static const Color dangerTint = Color(0xFFFDECEA);

  /// Nome do token (kebab-case, como no JSON) para a cor.
  static const Map<String, Color> porNome = {
    'primary': primary,
    'primary-strong': primaryStrong,
    'primary-soft': primarySoft,
    'primary-tint': primaryTint,
    'accent': accent,
    'accent-strong': accentStrong,
    'surface': surface,
    'card': card,
    'border': border,
    'border-strong': borderStrong,
    'ink': ink,
    'ink-muted': inkMuted,
    'danger': danger,
    'danger-tint': dangerTint,
  };
}

/// Grade de 4 px (`space-N`).
class Espacos {
  const Espacos._();

  static const double s1 = 4;
  static const double s2 = 8;
  static const double s3 = 12;
  static const double s4 = 16;
  static const double s6 = 24;
  static const double s8 = 32;
}

/// Raios de canto (`radius-*`).
class Raios {
  const Raios._();

  static const double sm = 9;
  static const double md = 18;
  static const double lg = 30;
  static const double pill = 999;
}
