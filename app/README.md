# Caneta+ (app do paciente)

Flutter + Riverpod + go_router + drift. Marca em `../design/` (tokens em `lib/tema/tokens.dart`).

## Como rodar

```bash
flutter pub get
flutter analyze
flutter test
flutter run --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...
```

## Notas

- Testes leem `../design/tokens.json`; rode-os de dentro de `app/`.
- Fonte: `temaCanetaPlus({usarGoogleFonts = true})` usa Plus Jakarta Sans via `google_fonts` (baixada em tempo de execução). Os testes passam `false` para não depender de rede; só a família muda.
- O Flutter atual separa o Material no pacote `material_ui`; importe `package:material_ui/material_ui.dart` (o `package:flutter/material.dart` está obsoleto e é incompatível com o `google_fonts`).
