---
paths:
  - "app/**/*.dart"
  - "supabase/**/*.sql"
  - "painel/**/*.{ts,tsx}"
---

# Estilo de código

## Geral
- Identificadores em português, sem acento: `proximaAplicacao`, `registros_repositorio.dart`, `registrar_consentimento`.
- Textos visíveis ao usuário em português do Brasil, com acentos, no tom de `design/README.md` (Voz e tom).
- Arquivos pequenos e com uma responsabilidade; se passar de ~300 linhas, divida.
- Nada de código morto, `print` de depuração ou TODO sem dono.

## Dart / Flutter (`app/`)
- Camadas: `lib/dominio/` (Dart puro, sem `import 'package:flutter/...'`), `lib/dados/` (Supabase, drift, sincronização), `lib/telas/` (widgets).
- Estado com Riverpod; navegação com go_router; banco local com drift.
- Cores, espaços e raios só via `lib/tema/tokens.dart` (`Cores`, `Espacos`, `Raios`) — nunca `Color(0xFF...)` solto em tela.
- Widgets comuns ficam em `lib/telas/comum/` (botões, cartões, barra de navegação).
- Alvos de toque ≥ 44 pt; toda tela funciona com fonte do sistema a 200% em 320 px de largura.
- `flutter analyze` sem avisos antes de commitar; formatação com `dart format`.

## SQL (`supabase/`)
- Uma migração por assunto, nome `AAAAMMDDNNNNNN_assunto.sql`; migração já publicada nunca é editada — crie outra.
- `snake_case`, tabelas no plural, enums com tipo próprio.
- Toda função define `set search_path = public, extensions, pg_temp`; `security definer` só quando necessário e sempre checando `auth.uid()`.
- Mensagens de erro em português, curtas, sem expor dados de outra pessoa.
