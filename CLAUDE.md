# Caneta+

Acompanhante pessoal para quem usa canetas GLP-1 (semaglutida, tirzepatida, liraglutida): ajuda no dia a dia a comer bem ("O que eu como agora?", foto do prato com foco em proteína), passar pelos sintomas comuns e manter a constância das aplicações. O app é independente: não há painel nem acesso de médicos. Mercado: Brasil. Idioma do produto e do código: **português do Brasil**.

## Documentos que mandam no projeto

- Design do produto (autoridade máxima): `docs/superpowers/specs/2026-11-30-app-acompanhamento-glp1-design.md`
- Planos por etapa: `docs/superpowers/plans/` · decisões e pendências: `docs/superpowers/notes/`
- Marca (cores, tipografia, voz): `design/README.md` e `design/tokens.json`

Em conflito entre um plano e o design, vale o design. Decisões novas vão para `docs/superpowers/notes/`.

## Estrutura

| Pasta | O que é | Tecnologia |
|---|---|---|
| `supabase/` | Banco, regras de acesso (RLS), funções | PostgreSQL / Supabase (dados em `sa-east-1`) |
| `app/` | App do paciente (iOS e Android) | Flutter + Riverpod + go_router + drift |
| `painel/` | Painel web só do admin, checkout e webhooks de pagamento | Next.js |
| `design/` | Tokens e arquivos da marca | — |

## Comandos

- Testes do banco (sobe um Postgres temporário que imita o Supabase): `bash supabase/tests/run.sh`
- App: `cd app && flutter pub get && flutter analyze && flutter test`
- Gerar código do drift: `cd app && dart run build_runner build --delete-conflicting-outputs`
- Testes das Edge Functions: `cd supabase/functions && deno test --no-prompt`

## Regras inegociáveis

1. **Nunca** sugerir, calcular ou alterar dose de medicamento. Dose é texto copiado da receita (`dose_texto`).
2. Dados de saúde são sensíveis (LGPD): toda tabela com dado de paciente tem RLS e só a própria pessoa lê e escreve. Fotos do prato não são guardadas.
3. Sintomas em três níveis: orientação de conforto (sem remédio), "converse com seu médico" quando se repetem ou pioram, e "procure atendimento médico agora" nos sinais de alarme, que funcionam offline.
4. Só maiores de 18 anos.
5. Cores, fontes e espaços só de `design/tokens.json`. Tom: saúde, força e constância, nunca "secar".
6. Nada de nome comercial de remédio no nome, ícone ou anúncios do app.

Detalhes por tema em `.claude/rules/` (estilo de código, testes, banco e privacidade, conteúdo e tom).

## Como trabalhamos

- Toda funcionalidade nova: design → plano em `docs/superpowers/plans/` → execução tarefa a tarefa com TDD e revisão.
- Uma branch por etapa (`etapa-N-...`), Pull Request para `main`. Nunca force-push em `main`.
- Commits em português, no formato `tipo(escopo): descrição` (`feat(db): ...`, `fix(app): ...`, `docs: ...`).

## Ajustes pessoais

Preferências da sua máquina vão em `CLAUDE.local.md` (não versionado; modelo em `CLAUDE.local.md.example`).
