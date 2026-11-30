---
description: Cria uma migração do Supabase com teste, seguindo as regras de privacidade
argument-hint: "<assunto, ex.: refeicoes>"
---

Crie uma migração nova para "$ARGUMENTS".

1. Veja o número da última migração em `supabase/migrations/` e use o próximo (`AAAAMMDDNNNNNN_<assunto>.sql`). Nunca edite migração já publicada.
2. Escreva primeiro o teste `supabase/tests/NN_<assunto>.sql` seguindo `.claude/rules/testing.md` (dono, outro paciente, médico vinculado, médico desvinculado, médico não verificado, tentativas de escrita indevida).
3. Rode `bash supabase/tests/run.sh` e confirme que falha.
4. Escreva a migração seguindo `.claude/rules/api-conventions.md`.
5. Rode de novo e confirme que tudo passa. Mostre o resumo e proponha a mensagem de commit.
