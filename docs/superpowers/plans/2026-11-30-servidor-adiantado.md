# Servidor adiantado (etapas 4, 5 e 7) — Plano de implementação

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Adiantar no banco o que as etapas 4 (painel do médico), 5 (relatórios) e 7 (LGPD) vão precisar: registro de acesso do médico, alertas, dados dos relatórios diário e mensal, exportação e exclusão de conta com retenção legal.

**Architecture:** Migrações SQL novas (0008–0012) com funções `security definer` e RLS, testadas no harness local (`bash supabase/tests/run.sh`). Telas, PDF, e-mails e o agendamento (cron) ficam para as etapas correspondentes; aqui só a lógica e os dados.

**Tech Stack:** PostgreSQL 15+ (Supabase), harness da etapa 1.

**Spec:** `docs/superpowers/specs/2026-11-30-app-acompanhamento-glp1-design.md` — seções 6.3 (relatórios), 7 (painel e alertas), 9 (premium), 10 e 10.1 (privacidade, exclusão).

## Global Constraints

- Tudo de `CLAUDE.md` e `.claude/rules/` (RLS, `security definer` com `search_path`, mensagens em português, nunca dose calculada).
- Médico só acessa dados com `public.medico_ve_paciente(paciente)` (vínculo ativo + CRM verificado).
- Paciente gratuito: o médico vê aplicações, peso, sintomas e **todos os alertas**; relatórios (diário e mensal) são **premium** (`public.e_premium`).
- Limites de alerta vêm de `public.parametros` (status `rascunho` até o médico consultor revisar), nunca fixos no código.
- Exclusão de conta apaga dados de saúde e vínculos; **consentimentos, logs de acesso e assinaturas são mantidos sem dados de saúde**, ligados ao titular só por um hash.
- O relógio é sempre um parâmetro (`p_agora timestamptz default now()`), para os testes usarem datas fixas.

## Review Focus

1. **Alerta de paciente desvinculado** — médico que perdeu o vínculo não vê alertas antigos nem novos. Teste na Task 2.
2. **Alerta duplicado** — rodar a geração de alertas duas vezes no mesmo dia não cria duplicatas. Teste na Task 2.
3. **Relatório de outro paciente** — paciente pedindo `resumo_mensal` de outro recebe erro, sem vazar se o paciente existe. Teste na Task 3.
4. **Exclusão parcial** — se algo falhar no meio da exclusão, nada é apagado (uma transação). Teste na Task 5.
5. **Dado de saúde sobrando** — depois da exclusão, nenhuma tabela com dado de saúde tem linha do titular. Teste na Task 5.

---

### Task 1: Registro de acesso do médico

**Files:** Create `supabase/migrations/20261130000008_acessos_medico.sql`, `supabase/tests/08_acessos_medico.sql`

**Interfaces:**
- Produces:
  - `type public.recurso_acesso as enum ('ficha','relatorio_mensal','relatorio_diario','exportacao')`
  - `public.acessos_medico(id bigint generated always as identity pk, medico_id uuid references medicos on delete set null, paciente_id uuid references pacientes on delete set null, titular_hash text not null, recurso public.recurso_acesso not null, acessado_em timestamptz not null default now())`
  - `public.hash_titular(p_id uuid) returns text` — `encode(extensions.digest(p_id::text, 'sha256'), 'hex')`, `immutable`.
  - `public.registrar_acesso(p_paciente uuid, p_recurso public.recurso_acesso) returns void` (`security definer`): exige `medico_ve_paciente(p_paciente)`, senão `'sem vínculo ativo com o paciente'`; grava `titular_hash = hash_titular(p_paciente)`.
  - RLS: paciente lê os acessos aos próprios dados (`paciente_id = auth.uid()`); médico lê os próprios (`medico_id = auth.uid()`); admin lê tudo; nenhuma escrita direta do cliente.
- [ ] Step 1: Testes — médico vinculado registra e o paciente vê o registro com o nome do recurso; médico sem vínculo → erro; médico recusado → erro; paciente não vê acessos de outro; `insert` direto → erro de RLS; `hash_titular` é estável e tem 64 caracteres.
- [ ] Step 2: `run.sh` → FAIL. Step 3: implementar. Step 4: `run.sh` → OK. Step 5: commit `feat(db): registro de acesso do médico`.

### Task 2: Alertas

**Files:** Create `supabase/migrations/20261130000009_alertas.sql`, `supabase/tests/09_alertas.sql`

**Interfaces:**
- Consumes: `tratamentos`, `aplicacoes`, `sintomas`, `pesos`, `agua`, `parametros`, `medico_ve_paciente`.
- Produces:
  - `type public.tipo_alerta as enum ('aplicacao_atrasada','sintoma_persistente','sinal_alarme','perda_peso_rapida','sem_registros','tratamento_encerrado')`
  - `public.alertas(id uuid pk default gen_random_uuid(), paciente_id uuid not null references pacientes on delete cascade, tipo public.tipo_alerta not null, referencia date not null, detalhe jsonb not null default '{}', criado_em timestamptz not null default now(), unique (paciente_id, tipo, referencia))` — `referencia` é o dia a que o alerta se refere (evita duplicata, Review Focus 2).
  - `public.alertas_vistos(alerta_id uuid references alertas on delete cascade, medico_id uuid references medicos on delete cascade, visto_em timestamptz not null default now(), primary key (alerta_id, medico_id))`
  - Seeds em `parametros` (status `rascunho`): `('alerta_atraso_dias', 2, 'dias', 'Dias de atraso da aplicação para alertar')`, `('alerta_sintoma_intensidade', 2, 'escala', 'Intensidade mínima de sintoma persistente')`, `('alerta_sintoma_dias', 3, 'dias', 'Dias seguidos de sintoma para alertar')`, `('alerta_perda_peso_pct_semana', 1.5, '%/semana', 'Perda de peso semanal acima da qual alertar')`, `('alerta_sem_registro_dias', 14, 'dias', 'Dias sem nenhum registro para alertar')`.
  - `public.ultima_aplicacao_prevista(p_tratamento public.tratamentos, p_agora timestamptz) returns timestamptz` — última data/hora prevista ≤ `p_agora` (semanal: último `dia_semana` no `horario`; diária: hoje no horário se já passou, senão ontem), no fuso `America/Sao_Paulo`; `null` se antes do `inicio`.
  - `public.gerar_alertas(p_agora timestamptz default now()) returns integer` (`security definer`, `execute` só para `service_role`): para cada paciente com tratamento ativo, insere com `on conflict do nothing`:
    - `aplicacao_atrasada` — passou `alerta_atraso_dias` da última prevista sem aplicação desde 1 dia antes dela; `referencia` = data da prevista.
    - `sintoma_persistente` — algum sintoma ≥ `alerta_sintoma_intensidade` em `alerta_sintoma_dias` dias seguidos terminando hoje; `detalhe` = `{"sintoma": "<coluna>"}`; `referencia` = hoje.
    - `perda_peso_rapida` — entre os dois últimos pesos com 5 a 10 dias de distância, perda semanal equivalente > `alerta_perda_peso_pct_semana`% do peso anterior; `referencia` = data do peso mais recente.
    - `sem_registros` — nenhum registro em aplicacoes, sintomas, pesos ou agua há `alerta_sem_registro_dias` dias; `referencia` = data do último registro (ou do início).
    - Retorna quantos alertas novos criou.
  - Gatilhos imediatos (não esperam o cron): `after insert or update of alarmes on sintomas` → `sinal_alarme` quando `alarmes` não vazio (`referencia` = `dia`, `detalhe` = `{"alarmes": [...]}`); `after update of encerrado_em on tratamentos` → `tratamento_encerrado` quando passa a não nulo (`referencia` = `encerrado_em`).
  - `public.marcar_alerta_visto(p_alerta uuid) returns void` (`security definer`): exige `medico_ve_paciente` do paciente do alerta, senão `'alerta não encontrado'`.
  - RLS: `alertas` — select para `medico_ve_paciente(paciente_id)` (o paciente **não** vê a lista de alertas: o app já orienta na hora); `alertas_vistos` — médico lê os próprios. Sem escrita direta.
- [ ] Step 1: Testes com datas fixas (`p_agora`), cobrindo cada tipo de alerta positivo e negativo (ex.: atraso de 1 dia não alerta, de 3 dias alerta; sintoma 2 por 2 dias não alerta, por 3 alerta; perda de 1% não alerta, 2% alerta), rodar `gerar_alertas` duas vezes cria uma vez só, gatilho de alarme imediato, gatilho de tratamento encerrado, médico vinculado vê, médico desvinculado ou recusado vê 0 (Review Focus 1), paciente vê 0, `marcar_alerta_visto` por médico sem vínculo → erro, `gerar_alertas` chamado por `authenticated` → `permission denied`.
- [ ] Step 2: `run.sh` → FAIL. Step 3: implementar. Step 4: `run.sh` → OK. Step 5: commit `feat(db): alertas para o médico`.

### Task 3: Dados dos relatórios

**Files:** Create `supabase/migrations/20261130000010_relatorios.sql`, `supabase/tests/10_relatorios.sql`

**Interfaces:**
- Consumes: registros, `parametros`, `e_premium`, `medico_ve_paciente`, `ultima_aplicacao_prevista` (Task 2).
- Produces:
  - `public.resumo_mensal(p_paciente uuid, p_mes date) returns jsonb` (`security definer`, `stable`): o chamador precisa ser o paciente ou `medico_ve_paciente`, senão `'relatório não encontrado'` (mesma mensagem se o paciente não existir — Review Focus 3); se `not e_premium(p_paciente)` → `'relatório disponível no plano premium'`. Mês = do dia 1 de `p_mes` ao último dia, fuso `America/Sao_Paulo`. JSON:
    `{"mes": "2026-11", "aplicacoes": {"previstas": n, "registradas": n, "adesao_pct": n}, "peso": {"inicio": n|null, "fim": n|null, "variacao": n|null}, "sintomas_por_semana": [{"semana_inicio": "AAAA-MM-DD", "nausea": n, ...}], "agua": {"media_ml": n, "dias_na_meta": n, "dias_no_mes": n}, "observacoes": ["nota", ...]}` — `adesao_pct` arredondado para inteiro (0 previstas → `null`); `dias_na_meta` usa `agua_ml_por_kg` × peso mais recente até o dia, limitado por `agua_ml_min`/`agua_ml_max`; sintomas: máximo da semana por coluna (segunda a domingo).
  - `public.resumo_diario(p_paciente uuid, p_dia date) returns jsonb` — mesmas regras de acesso e premium; `{"dia", "aplicacao": bool, "agua_ml": n, "sintomas": {...}|null, "peso": n|null}`.
  - Quando o chamador é médico, a função chama `registrar_acesso(p_paciente, 'relatorio_mensal' | 'relatorio_diario')`.
- [ ] Step 1: Testes com um mês fixo de dados conhecidos (ex.: novembro de 2026, tratamento semanal às quintas): adesão 4 de 4 = 100 e 3 de 4 = 75; variação de peso; máximos por semana; água média e dias na meta; paciente lendo o próprio; médico vinculado lendo e gerando registro de acesso; paciente sem premium → erro premium; outro paciente → `'relatório não encontrado'`; id inexistente → a mesma mensagem.
- [ ] Step 2: `run.sh` → FAIL. Step 3: implementar. Step 4: `run.sh` → OK. Step 5: commit `feat(db): dados dos relatórios diário e mensal`.

### Task 4: Exportar meus dados

**Files:** Create `supabase/migrations/20261130000011_exportacao.sql`, `supabase/tests/11_exportacao.sql`

**Interfaces:**
- Produces: `public.exportar_meus_dados() returns jsonb` (`security definer`): para paciente, um objeto com `perfil`, `paciente`, `tratamentos`, `preferencias`, `aplicacoes`, `sintomas`, `pesos`, `agua`, `vinculos` (com nome do médico), `consentimentos`, `assinaturas`, `acessos_medico` (quem acessou e quando); para médico, `perfil`, `medico`, `vinculos` (sem dados de saúde dos pacientes). Anônimo → `'faça login para exportar seus dados'`. Inclui `"gerado_em"`.
- [ ] Step 1: Testes — paciente recebe todas as chaves com o número certo de itens; nada de outro paciente aparece; médico recebe só as chaves de médico e nenhum dado de saúde; anônimo → erro.
- [ ] Step 2: `run.sh` → FAIL. Step 3: implementar. Step 4: `run.sh` → OK. Step 5: commit `feat(db): exportação de dados do titular (LGPD)`.

### Task 5: Excluir minha conta com retenção legal

**Files:** Create `supabase/migrations/20261130000012_exclusao.sql`, `supabase/tests/12_exclusao.sql`; Modify `supabase/README.md` (remove o item em aberto da etapa 7 sobre cascata e descreve a nova regra)

**Interfaces:**
- Consumes: `hash_titular` (Task 1).
- Produces:
  - Colunas `titular_hash text` em `consentimentos` e `assinaturas`, preenchidas por gatilho `before insert` com `hash_titular(usuario_id | paciente_id)` e atualizadas para as linhas existentes.
  - FKs trocadas para retenção: `consentimentos.usuario_id` e `assinaturas.paciente_id` passam a `on delete set null` (colunas aceitam `null`); `consentimentos.medico_id` continua `set null`. RLS e funções existentes continuam funcionando (linhas com `null` simplesmente não pertencem a ninguém).
  - `public.excluir_minha_conta(p_confirmacao text) returns void` (`security definer`): exige `p_confirmacao = 'EXCLUIR'` (`'digite EXCLUIR para confirmar'`); para paciente: revoga consentimentos abertos (`revogado_em = now()`), apaga `pacientes` (cascata leva tratamentos, preferências, registros, vínculos, alertas) e o `perfis`; deixa consentimentos, assinaturas e `acessos_medico` com `null` no titular e o `titular_hash`; marca o usuário para remoção do login gravando em `public.exclusoes_pendentes(usuario_id uuid pk, solicitado_em timestamptz)` (a remoção em `auth.users` é feita por uma Edge Function com `service_role` na etapa 7, que lê essa tabela). Para médico: desativa vínculos, apaga `medicos` e `perfis`. Tudo numa transação.
  - `exclusoes_pendentes`: só `service_role`.
- [ ] Step 1: Testes — confirmação errada → erro e nada muda; após excluir: zero linhas do titular em `pacientes`, `tratamentos`, `preferencias`, `aplicacoes`, `sintomas`, `pesos`, `agua`, `vinculos`, `alertas`, `perfis` (Review Focus 5); consentimentos e assinaturas continuam existindo com `usuario_id/paciente_id` nulo, `revogado_em` preenchido e `titular_hash = hash_titular(id)`; `acessos_medico` preservados; médico antes vinculado vê 0; `exclusoes_pendentes` tem o usuário; apagar `auth.users` depois (como superusuário) não falha nem apaga consentimentos; uma falha forçada no meio (gatilho de teste que levanta erro) não apaga nada (Review Focus 4).
- [ ] Step 2: `run.sh` → FAIL. Step 3: implementar. Step 4: `run.sh` → OK. Step 5: commit `feat(db): exclusão de conta com retenção legal (LGPD)`.
