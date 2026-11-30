---
description: Revisa as mudanças da branch atual contra as regras do Caneta+
argument-hint: "[branch base, padrão main]"
---

Revise as mudanças desta branch em relação a `${ARGUMENTS:-main}`.

1. Liste os commits e arquivos alterados (`git log --oneline <base>..HEAD` e `git diff --stat <base>...HEAD`).
2. Rode os testes que se aplicam: `bash supabase/tests/run.sh` se mudou algo em `supabase/`; `cd app && flutter analyze && flutter test` se mudou algo em `app/`.
3. Leia o diff e confira contra `CLAUDE.md` e `.claude/rules/`, com atenção a:
   - RLS: toda tabela nova com dado de paciente tem política de leitura do dono e do médico vinculado, e nenhuma escrita do médico;
   - nenhuma sugestão ou cálculo de dose;
   - textos em português, no tom da marca, iguais às telas aprovadas;
   - cores e espaços só de `design/tokens.json`;
   - testes cobrindo casos de erro e de acesso negado.
4. Responda com: resultado dos testes, problemas em ordem de gravidade (Crítico / Importante / Menor) com `arquivo:linha`, e um veredito ("pronto para PR" ou "corrigir antes").
