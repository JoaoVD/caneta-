---
name: deploy
description: Publica o Caneta+ — aplica migrações no Supabase e gera builds do app para as lojas. Use quando pedirem para "subir", "publicar", "fazer deploy", "gerar build" ou "mandar para a loja".
---

# Deploy do Caneta+

Leia `deploy-config.md` (nesta pasta) para os ambientes, projetos e pré-requisitos antes de começar.

## Regras
- Deploy só a partir da `main` atualizada, com a bateria de testes passando.
- **Produção sempre pede confirmação explícita da pessoa** antes de cada passo que muda algo fora desta máquina (aplicar migração, enviar build). Mostre o que vai acontecer e espere o "sim".
- Nunca rode `supabase db reset` contra um projeto remoto.

## Banco (Supabase)
1. `git checkout main && git pull`.
2. `bash supabase/tests/run.sh` — tudo OK.
3. Ambiente de desenvolvimento: `supabase link --project-ref <ref-dev>` e `supabase db push --dry-run`; mostre as migrações pendentes; depois `supabase db push`.
4. Produção: repita com `<ref-prod>` **somente após confirmação**.
5. Confira no painel do Supabase que RLS está ligada em todas as tabelas de `public`.

## Edge Functions
1. `cd supabase/functions && deno test --no-prompt` — tudo OK.
2. Secrets (uma vez por ambiente): `supabase secrets set GOOGLE_SERVICE_ACCOUNT="$(cat conta.json)" GOOGLE_PROJECT_ID=<projeto> GEMINI_MODELO=<modelo>`. A região é fixa no código (`southamerica-east1`).
   Antes da primeira publicação em produção, confirmar no projeto do Google Cloud: cache de dados da Vertex AI desligado e retenção zero solicitada.
3. `supabase functions deploy analisar-prato` (desenvolvimento primeiro; produção **somente após confirmação**).

## App (Flutter)
1. `cd app && flutter pub get && flutter analyze && flutter test`.
2. Aumente `version:` no `pubspec.yaml` (ex.: `1.2.0+14`).
3. Android: `flutter build appbundle --release --dart-define-from-file=env/<ambiente>.json`.
4. iOS: `flutter build ipa --release --dart-define-from-file=env/<ambiente>.json`.
5. Envio às lojas (TestFlight / Play Console teste interno) **somente após confirmação**.
6. Registre a versão publicada em `docs/superpowers/notes/versoes.md`.
