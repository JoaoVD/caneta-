# Caneta+

App para quem usa canetas GLP-1 (semaglutida, tirzepatida, liraglutida) acompanhar aplicações, sintomas, água, alimentação e treino entre as consultas, com um painel web para o médico que prescreveu. Mercado: Brasil. Idioma do produto e do código: **português do Brasil**.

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
| `painel/` | Painel web do médico e admin (etapa 4) | Next.js |
| `design/` | Tokens e arquivos da marca | — |

## Comandos

- Testes do banco (sobe um Postgres temporário que imita o Supabase): `bash supabase/tests/run.sh`
- App: `cd app && flutter pub get && flutter analyze && flutter test`
- Gerar código do drift: `cd app && dart run build_runner build --delete-conflicting-outputs`

## Regras inegociáveis

1. **Nunca** sugerir, calcular ou alterar dose de medicamento. Dose é texto copiado da receita (`dose_texto`).
2. Dados de saúde são sensíveis (LGPD): toda tabela com dado de paciente tem RLS; médico só lê, e só com vínculo ativo e CRM verificado (`medico_ve_paciente`).
3. Sinais de alarme sempre orientam "procure atendimento médico" e funcionam offline.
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
