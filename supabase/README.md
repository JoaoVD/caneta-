# Supabase (Caneta+)

Migrations em `migrations/` (ordem de nome) e testes SQL em `tests/NN_*.sql`.

## Rodar os testes

    bash supabase/tests/run.sh

Sobe um Postgres temporario (porta 54329, socket em `/tmp`), aplica o stub do
Supabase, os helpers, as migrations e cada `tests/[0-9]*.sql`, imprimindo
`OK <arquivo>` ou parando no primeiro erro. O servidor e sempre derrubado no fim.
Requer binarios do PostgreSQL (detecta `/usr/lib/postgresql/*/bin`; use `PG_BIN`
para sobrescrever). Como root, usa o usuario `nobody` para initdb/pg_ctl.

## Atencao

`tests/harness/` simula `auth` e as roles do Supabase e **nunca** vai para
producao: nao o aplique em nenhum banco real.
