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

## Regras para as próximas etapas

- Os guards de `perfis.papel`, `medicos.status/codigo/verificado_em/crm/uf` e
  `pacientes.teste_gratis_usado` confiam em `current_user` (`preparar_medico`,
  sendo SECURITY DEFINER, usa `current_setting('role')`). Qualquer futura funcao
  SECURITY DEFINER que escreva nessas tabelas em nome de um cliente contorna os
  guards e deve reconferir a autorizacao por conta propria.
- Pendencia para a etapa 7: `consentimentos` e `assinaturas` hoje sofrem
  cascade-delete com a conta, mas a spec 10.1 exige manter registros de
  consentimento e pagamento pelo prazo legal. Decidir as FKs (ex.: set null +
  anonimizacao) ao construir a exclusao de conta.
