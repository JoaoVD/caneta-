---
paths:
  - "app/**"
  - "supabase/**"
---

# Testes

- **TDD sempre:** escreva o teste, veja falhar pelo motivo certo, implemente, veja passar.
- Teste comportamento real, incluindo os casos de erro e de acesso negado — não apenas o caminho feliz.

## Banco (`supabase/tests/`)
- Rodar: `bash supabase/tests/run.sh` (Postgres temporário que imita o `auth` do Supabase; nunca vai para produção).
- Um arquivo por migração: `NN_assunto.sql`, tudo dentro de `begin; … rollback;`.
- Helpers: `tests.criar_usuario(id, email, papel, nome)`, `tests.como(id)` seguido de `set local role authenticated;`, `reset role;` para voltar a superusuário, `tests.espera_erro(sql, trecho_da_mensagem)`.
- Para cada tabela com dado de paciente, prove: o dono vê/edita; outro paciente vê 0; médico vinculado e verificado só lê; médico desvinculado ou não verificado vê 0; ninguém escreve no dado de outro.

## App (`app/test/`)
- Espelha `lib/`. Regras de `lib/dominio/` com testes unitários de datas fixas (nunca dependa de "hoje" sem injetar o relógio).
- Telas com testes de widget usando repositórios falsos (mocktail); verifique os textos aprovados nas telas do design.
- Rodar: `cd app && flutter test` · análise: `flutter analyze`.
- Nada de teste que só passa em certo dia do calendário.
