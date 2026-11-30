---
description: Corrige uma issue do GitHub do Caneta+ com TDD
argument-hint: "<número da issue>"
---

Corrija a issue #$ARGUMENTS do repositório JoaoVD/caneta-.

1. Leia a issue: `gh api repos/JoaoVD/caneta-/issues/$ARGUMENTS`.
2. Reproduza o problema com um teste que falha (banco em `supabase/tests/`, app em `app/test/`). Rode e confirme que falha pelo motivo descrito.
3. Corrija com a menor mudança possível, seguindo `CLAUDE.md` e `.claude/rules/`.
4. Rode a bateria completa da parte afetada e confirme que tudo passa.
5. Crie uma branch `fix/issue-$ARGUMENTS`, faça o commit `fix(<escopo>): <descrição> (#$ARGUMENTS)` e mostre o resumo. Só envie ao GitHub ou abra PR se eu pedir.
