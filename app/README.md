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
- Os arquivos gerados do drift (`lib/dados/local/banco.g.dart`) são versionados para o app compilar sem etapa de geração. Ao mudar `lib/dados/local/tabelas.dart` ou `banco.dart`, rode `dart run build_runner build` e commite o resultado.
- Sincronização: `lib/dados/sync/`. A fila guarda um item por registro; o `Sincronizador` lê a linha atual ao enviar (upsert idempotente por `id`; sintomas por `paciente_id,dia`). O app usa o fuso do aparelho: instantes ficam em UTC no banco local e `soData`/`mesmoDia` convertem com `toLocal()`.
- Banco local ainda não publicado — a partir da primeira versão publicada, toda mudança de esquema sobe schemaVersion com migração.
