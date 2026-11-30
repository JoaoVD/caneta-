# Etapa 1 — Base no servidor (Supabase) — Plano de implementação

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Banco de dados do Caneta+ com papéis (paciente, médico, admin), vínculo médico↔paciente por código com consentimento, registros básicos do paciente e regras de privacidade (RLS) testadas.

**Architecture:** Migrações SQL puras em `supabase/migrations/`, aplicadas em ordem. As regras de acesso são RLS do Postgres; operações sensíveis (vincular, desvincular, verificar médico) são funções `security definer`. Os testes rodam num Postgres 16 local que imita o esquema `auth` do Supabase (`supabase/tests/harness/`), sem Docker nem Supabase CLI.

**Tech Stack:** PostgreSQL 15+ (Supabase), extensões `pgcrypto` e `unaccent`, psql, bash.

**Spec:** `docs/superpowers/specs/2026-11-30-app-acompanhamento-glp1-design.md` (seções 3, 6.1, 6.4, 7, 9, 10, 10.1)

## Global Constraints

- Nomes de tabelas, colunas, funções e mensagens de erro em português, `snake_case`, sem acento nos identificadores.
- Nenhuma migração cria ou altera o esquema `auth`; só os testes o simulam.
- Dose é sempre texto informado pelo paciente (`dose_texto`); nenhuma função calcula, sugere ou valida dose.
- Paciente: 18 anos ou mais na data do cadastro.
- Paciente pode ter **no máximo 3** vínculos ativos.
- Código do médico só funciona com `status = 'verificado'`.
- O médico vê o histórico completo do paciente enquanto o vínculo está ativo; revogar corta o acesso na hora.
- O médico **nunca** escreve dados do paciente; só lê (a data do retorno fica no vínculo).
- Vínculo com médico é gratuito; `e_premium()` só decide o que o médico vê além do básico (usado nas etapas 3–5).
- Teste grátis: 7 dias, uma única vez por conta.
- Papel `admin` nunca é atribuído pelo cadastro.
- Todo consentimento guarda finalidade, versão do texto e data.

## Review Focus

1. **Vínculo revogado** — médico que lia os dados para de ler imediatamente após `desvincular_medico`. Teste na Task 5.
2. **Revincular depois de revogar** — o mesmo par paciente/médico pode se vincular de novo. Teste na Task 5.
3. **Escalada de papel** — paciente que tenta `update perfis set papel='admin'` ou médico que tenta mudar o próprio `status`/`codigo` recebe erro. Testes nas Tasks 2 e 3.
4. **Médico escrevendo dados** — `insert`/`update`/`delete` de médico vinculado em `aplicacoes`, `pesos` etc. não afeta nenhuma linha ou dá erro. Teste na Task 6.
5. **Paciente lendo outro paciente** — com dois pacientes no banco, cada um vê só as próprias linhas em todas as tabelas. Teste na Task 6.

---

## Estrutura de arquivos

```
supabase/
  migrations/
    20261130000001_perfis.sql
    20261130000002_medicos.sql
    20261130000003_pacientes_tratamentos.sql
    20261130000004_vinculos_consentimentos.sql
    20261130000005_registros.sql
    20261130000006_assinaturas.sql
  tests/
    harness/supabase_stub.sql   # roles anon/authenticated/service_role, auth.users, auth.uid()
    harness/helpers.sql         # schema tests: criar_usuario, como, espera_erro
    run.sh                      # sobe Postgres temporário, aplica stub+migrações, roda testes
    00_smoke.sql
    01_perfis.sql … 06_assinaturas.sql
  README.md
```

---

### Task 1: Harness de testes

**Files:**
- Create: `supabase/tests/harness/supabase_stub.sql`, `supabase/tests/harness/helpers.sql`, `supabase/tests/run.sh`, `supabase/tests/00_smoke.sql`, `supabase/README.md`

**Interfaces:**
- Produces:
  - roles `anon`, `authenticated` (nologin), `service_role` (nologin, `bypassrls`); `grant usage on schema public` e `alter default privileges in schema public grant all on tables/sequences/functions` para os três (imita o Supabase).
  - `auth.users(id uuid primary key, email text, raw_user_meta_data jsonb default '{}', created_at timestamptz default now())`
  - `auth.uid() returns uuid` = `nullif(current_setting('request.jwt.claim.sub', true), '')::uuid`
  - `tests.criar_usuario(p_id uuid, p_email text, p_papel text default 'paciente', p_nome text default 'Teste') returns uuid` — insere em `auth.users` com `raw_user_meta_data = {papel, nome}`.
  - `tests.como(p_id uuid) returns void` — `set_config('request.jwt.claim.sub', p_id::text, true)`. O script de teste faz `set local role authenticated;` logo depois; `reset role;` volta a superusuário.
  - `tests.espera_erro(p_sql text, p_trecho text) returns void` — executa `p_sql`; falha com `raise exception` se não houver erro ou se a mensagem não contiver `p_trecho`.
  - `run.sh`: `initdb` num diretório temporário (como usuário sem privilégio quando rodando como root), sobe na porta 54329 via socket em `/tmp`, cria o banco `teste`, aplica `supabase_stub.sql`, `helpers.sql` e cada arquivo de `migrations/` em ordem de nome, depois cada `tests/[0-9]*.sql` com `psql -v ON_ERROR_STOP=1`; imprime `OK <arquivo>` ou para no primeiro erro; sempre derruba o servidor no fim (`trap`). Sai com código ≠ 0 se algum teste falhar.

- [ ] **Step 1: Escrever `00_smoke.sql`**

```sql
begin;
select tests.criar_usuario('00000000-0000-0000-0000-000000000001', 'a@a.com');
select tests.como('00000000-0000-0000-0000-000000000001');
set local role authenticated;
do $$ begin assert auth.uid() = '00000000-0000-0000-0000-000000000001', 'auth.uid() deve refletir tests.como'; end $$;
reset role;
select tests.espera_erro('select 1/0', 'division by zero');
rollback;
```

- [ ] **Step 2:** Rodar `bash supabase/tests/run.sh` → FAIL (harness não existe).
- [ ] **Step 3:** Implementar os arquivos do harness e `run.sh` com as interfaces acima. `supabase/README.md` explica como rodar os testes e que `tests/harness` nunca vai para produção.
- [ ] **Step 4:** Rodar `bash supabase/tests/run.sh` → `OK 00_smoke.sql`.
- [ ] **Step 5:** Commit `test: harness local que simula o auth do Supabase`.

---

### Task 2: Perfis e papéis

**Files:**
- Create: `supabase/migrations/20261130000001_perfis.sql`, `supabase/tests/01_perfis.sql`

**Interfaces:**
- Produces:
  - `create extension if not exists pgcrypto; create extension if not exists unaccent;`
  - `type public.papel as enum ('paciente','medico','admin')`
  - `public.perfis(id uuid pk references auth.users on delete cascade, papel public.papel not null, nome text not null, criado_em timestamptz not null default now())`
  - trigger `after insert on auth.users` → `public.ao_criar_usuario()` (`security definer`): papel = `raw_user_meta_data->>'papel'` se for `'paciente'` ou `'medico'`, senão `'paciente'`; nome = `raw_user_meta_data->>'nome'`, senão `''`.
  - `public.papel_atual() returns public.papel` (`stable`, `security definer`): papel de `auth.uid()`.
  - `public.e_admin() returns boolean`.
  - RLS: select do próprio perfil ou admin; update só de `nome` no próprio perfil (trigger `before update` levanta `'papel não pode ser alterado'` quando `papel` muda e o executor não é admin nem `service_role`).

- [ ] **Step 1: Escrever `01_perfis.sql`**

```sql
begin;
select tests.criar_usuario('00000000-0000-0000-0000-0000000000a1', 'p@x.com', 'paciente', 'Paula');
select tests.criar_usuario('00000000-0000-0000-0000-0000000000a2', 'm@x.com', 'medico', 'Ana');
select tests.criar_usuario('00000000-0000-0000-0000-0000000000a3', 'h@x.com', 'admin', 'Hacker');
do $$ begin
  assert (select papel from perfis where id='00000000-0000-0000-0000-0000000000a3') = 'paciente', 'cadastro nunca cria admin';
  assert (select papel from perfis where id='00000000-0000-0000-0000-0000000000a2') = 'medico';
end $$;
select tests.como('00000000-0000-0000-0000-0000000000a1');
set local role authenticated;
do $$ begin assert (select count(*) from perfis) = 1, 'paciente vê só o próprio perfil'; end $$;
select tests.espera_erro($q$update perfis set papel='admin' where id=auth.uid()$q$, 'papel não pode ser alterado');
update perfis set nome = 'Paula S.' where id = auth.uid();
reset role;
do $$ begin assert (select nome from perfis where id='00000000-0000-0000-0000-0000000000a1') = 'Paula S.'; end $$;
rollback;
```

- [ ] **Step 2:** Rodar `run.sh` → FAIL em `01_perfis.sql` (tabela `perfis` inexistente).
- [ ] **Step 3:** Implementar a migração.
- [ ] **Step 4:** Rodar `run.sh` → todos OK.
- [ ] **Step 5:** Commit `feat(db): perfis, papéis e criação automática no cadastro`.

---

### Task 3: Médicos, código e verificação

**Files:**
- Create: `supabase/migrations/20261130000002_medicos.sql`, `supabase/tests/02_medicos.sql`

**Interfaces:**
- Consumes: `perfis`, `papel_atual()`, `e_admin()`.
- Produces:
  - `type public.status_medico as enum ('pendente','verificado','recusado')`
  - `public.medicos(id uuid pk references perfis on delete cascade, crm text not null, uf char(2) not null, especialidade text not null, celular text, codigo text unique not null, status public.status_medico not null default 'pendente', verificado_em timestamptz, unique (crm, uf))`
  - `public.gerar_codigo_medico(p_nome text) returns text`: `'DR-' || upper(unaccent(primeiro nome, só letras, até 8)) || '-' || 4 dígitos aleatórios`; repete até ser único. Ex.: `DR-ANA-4821`.
  - trigger `before insert on medicos`: preenche `codigo`; exige que o perfil seja `medico` (`'perfil não é de médico'`).
  - trigger `before update on medicos`: se `status`, `codigo` ou `verificado_em` mudar e o executor não for admin/`service_role` → `'apenas o admin altera status e código'`.
  - `public.admin_verificar_medico(p_medico uuid, p_aprovar boolean) returns void` (`security definer`): só admin (`'apenas admin'`); define `status` e `verificado_em = now()`.
  - RLS: médico lê/atualiza a própria linha e insere a própria (`id = auth.uid()`); admin lê tudo; paciente lê médicos com quem tem vínculo ativo (policy adicionada na Task 5).

- [ ] **Step 1: Escrever `02_medicos.sql`**, cobrindo:
  - médico insere a própria linha; `codigo` casa com `^DR-[A-Z]{1,8}-[0-9]{4}$` e começa com `DR-ANA-` para o nome "Ana Ribeiro"; `status = 'pendente'`;
  - paciente tentando inserir em `medicos` → `espera_erro(..., 'perfil não é de médico')`;
  - médico tentando `update medicos set status='verificado'` → `'apenas o admin altera status e código'`;
  - `admin_verificar_medico` chamado por médico → `'apenas admin'`;
  - admin (perfil promovido via `update` como superusuário no setup do teste) aprova → `status='verificado'` e `verificado_em` não nulo.
- [ ] **Step 2:** Rodar `run.sh` → FAIL em `02_medicos.sql`.
- [ ] **Step 3:** Implementar a migração.
- [ ] **Step 4:** Rodar `run.sh` → todos OK.
- [ ] **Step 5:** Commit `feat(db): cadastro de médicos com código e verificação pelo admin`.

---

### Task 4: Pacientes e tratamento

**Files:**
- Create: `supabase/migrations/20261130000003_pacientes_tratamentos.sql`, `supabase/tests/03_pacientes.sql`

**Interfaces:**
- Produces:
  - `type public.sexo as enum ('feminino','masculino','outro')`; `type public.frequencia as enum ('semanal','diaria')`
  - `public.pacientes(id uuid pk references perfis on delete cascade, data_nascimento date not null, sexo public.sexo not null, altura_cm numeric(5,1) not null check (altura_cm between 100 and 250), peso_inicial_kg numeric(5,1), cintura_cm numeric(5,1), teste_gratis_usado boolean not null default false, criado_em timestamptz not null default now())`
  - trigger `before insert on pacientes`: perfil precisa ser `paciente` (`'perfil não é de paciente'`); idade em `current_date` ≥ 18 (`'Caneta+ é para maiores de 18 anos'`).
  - `public.tratamentos(id uuid pk default gen_random_uuid(), paciente_id uuid not null references pacientes on delete cascade, medicamento text not null, dose_texto text not null, frequencia public.frequencia not null, dia_semana smallint check (dia_semana between 0 and 6), horario time not null, inicio date not null, encerrado_em date, criado_em timestamptz not null default now())` com `check (frequencia = 'diaria' or dia_semana is not null)` e índice único parcial `(paciente_id) where encerrado_em is null` (um tratamento ativo por vez).
  - RLS: paciente faz CRUD nas próprias linhas; `teste_gratis_usado` só muda por `service_role` (trigger, `'campo controlado pelo sistema'`).

- [ ] **Step 1: Escrever `03_pacientes.sql`**, cobrindo: cadastro com 30 anos funciona; com 17 anos → `'Caneta+ é para maiores de 18 anos'`; médico inserindo em `pacientes` → `'perfil não é de paciente'`; tratamento semanal sem `dia_semana` → erro de check; segundo tratamento ativo → erro de unicidade; após `encerrado_em` preenchido, novo tratamento ativo é aceito; paciente tentando `update pacientes set teste_gratis_usado = true` → `'campo controlado pelo sistema'`.
- [ ] **Step 2:** Rodar `run.sh` → FAIL em `03_pacientes.sql`.
- [ ] **Step 3:** Implementar a migração.
- [ ] **Step 4:** Rodar `run.sh` → todos OK.
- [ ] **Step 5:** Commit `feat(db): pacientes (18+) e tratamento ativo`.

---

### Task 5: Vínculos e consentimentos

**Files:**
- Create: `supabase/migrations/20261130000004_vinculos_consentimentos.sql`, `supabase/tests/04_vinculos.sql`

**Interfaces:**
- Consumes: `pacientes`, `medicos`.
- Produces:
  - `type public.finalidade_consentimento as enum ('uso_app','compartilhar_medico')`
  - `public.consentimentos(id uuid pk default gen_random_uuid(), usuario_id uuid not null references perfis on delete cascade, finalidade public.finalidade_consentimento not null, versao_texto text not null, medico_id uuid references medicos on delete set null, aceito_em timestamptz not null default now(), revogado_em timestamptz)`
  - `public.vinculos(id uuid pk default gen_random_uuid(), paciente_id uuid not null references pacientes on delete cascade, medico_id uuid not null references medicos on delete cascade, ativo boolean not null default true, criado_em timestamptz not null default now(), revogado_em timestamptz, proximo_retorno date)` com índice único parcial `(paciente_id, medico_id) where ativo`.
  - `public.registrar_consentimento(p_finalidade public.finalidade_consentimento, p_versao text) returns uuid` (`security definer`, para `uso_app`).
  - `public.vincular_medico(p_codigo text, p_versao_consentimento text) returns uuid` (`security definer`): executor precisa ser paciente (`'apenas pacientes vinculam médicos'`); código existente e `verificado` (`'código inválido ou médico não verificado'`, mesma mensagem para os dois casos); já vinculado → `'médico já vinculado'`; 3 ativos → `'limite de 3 médicos'`; grava consentimento `compartilhar_medico` com `medico_id` e retorna o id do vínculo. Comparação do código sem diferença de maiúsculas/minúsculas e sem espaços nas pontas.
  - `public.desvincular_medico(p_medico uuid) returns void` (`security definer`): marca `ativo=false`, `revogado_em=now()` e revoga o consentimento correspondente.
  - `public.medico_ve_paciente(p_paciente uuid) returns boolean` (`stable`, `security definer`): existe vínculo ativo entre `auth.uid()` e `p_paciente`.
  - `public.definir_retorno(p_paciente uuid, p_data date) returns void` (`security definer`): só o médico com vínculo ativo; atualiza `proximo_retorno`.
  - RLS: `vinculos` — paciente e médico leem as próprias linhas; escrita só pelas funções. `consentimentos` — o dono lê as próprias. `medicos` — nova policy: paciente lê médicos com vínculo ativo. `perfis` — nova policy: médico lê o perfil (nome) de pacientes que vê; paciente lê o perfil dos médicos vinculados.

- [ ] **Step 1: Escrever `04_vinculos.sql`**, cobrindo (Review Focus 1 e 2):
  - código de médico pendente → `'código inválido ou médico não verificado'`; após verificação, `vincular_medico(' dr-ana-xxxx ', 'v1')` com o código real em minúsculas e espaços funciona;
  - médico chamando `vincular_medico` → `'apenas pacientes vinculam médicos'`;
  - segunda chamada → `'médico já vinculado'`; com 3 médicos ativos, o quarto → `'limite de 3 médicos'`;
  - existe consentimento `compartilhar_medico` com o `medico_id` certo;
  - como médico: `medico_ve_paciente(paciente) = true`; `definir_retorno` grava a data; outro médico sem vínculo → erro;
  - paciente chama `desvincular_medico`; como médico: `medico_ve_paciente = false` e o consentimento tem `revogado_em`;
  - paciente vincula o mesmo médico de novo → funciona, e `medico_ve_paciente` volta a `true`.
- [ ] **Step 2:** Rodar `run.sh` → FAIL em `04_vinculos.sql`.
- [ ] **Step 3:** Implementar a migração.
- [ ] **Step 4:** Rodar `run.sh` → todos OK.
- [ ] **Step 5:** Commit `feat(db): vínculo médico-paciente por código com consentimento`.

---

### Task 6: Registros do paciente

**Files:**
- Create: `supabase/migrations/20261130000005_registros.sql`, `supabase/tests/05_registros.sql`

**Interfaces:**
- Consumes: `pacientes`, `medico_ve_paciente()`.
- Produces:
  - `type public.local_aplicacao as enum ('abdome_esq','abdome_dir','coxa_esq','coxa_dir','braco_esq','braco_dir')`
  - `public.aplicacoes(id uuid pk default gen_random_uuid(), paciente_id uuid not null references pacientes on delete cascade, aplicada_em timestamptz not null, dose_texto text not null, local public.local_aplicacao not null, criado_em timestamptz not null default now())`
  - `public.sintomas(id uuid pk default gen_random_uuid(), paciente_id uuid not null references pacientes on delete cascade, dia date not null, nausea smallint, vomito smallint, intestino_preso smallint, azia smallint, cansaco smallint, tontura smallint, falta_apetite smallint, diarreia smallint, alarmes text[] not null default '{}', nota text, criado_em timestamptz not null default now(), unique (paciente_id, dia))`; cada coluna de intensidade `check (x between 0 and 3)`.
  - `public.pesos(id uuid pk default gen_random_uuid(), paciente_id uuid not null references pacientes on delete cascade, medido_em date not null, peso_kg numeric(5,1) not null check (peso_kg between 30 and 400), cintura_cm numeric(5,1))`
  - `public.agua(id uuid pk default gen_random_uuid(), paciente_id uuid not null references pacientes on delete cascade, registrado_em timestamptz not null default now(), ml integer not null check (ml between 50 and 2000))`
  - RLS idêntica nas quatro tabelas: paciente faz CRUD onde `paciente_id = auth.uid()`; médico só `select` onde `medico_ve_paciente(paciente_id)`; nenhuma policy de escrita para médico.
  - Índices `(paciente_id, aplicada_em)`, `(paciente_id, medido_em)`, `(paciente_id, registrado_em)`.

- [ ] **Step 1: Escrever `05_registros.sql`**, cobrindo (Review Focus 4 e 5): dois pacientes com registros em todas as tabelas, cada um enxerga só os seus (`count(*)` por tabela); intensidade 4 → erro de check; médico vinculado ao paciente A vê os registros de A e zero de B; `insert` do médico em `aplicacoes` para A → erro de RLS (`espera_erro(..., 'row-level security')`); `update pesos set peso_kg = 1` e `delete from agua` feitos pelo médico afetam 0 linhas (verificado depois como superusuário).
- [ ] **Step 2:** Rodar `run.sh` → FAIL em `05_registros.sql`.
- [ ] **Step 3:** Implementar a migração.
- [ ] **Step 4:** Rodar `run.sh` → todos OK.
- [ ] **Step 5:** Commit `feat(db): registros de aplicação, sintomas, peso e água com RLS`.

---

### Task 7: Assinatura e teste grátis

**Files:**
- Create: `supabase/migrations/20261130000006_assinaturas.sql`, `supabase/tests/06_assinaturas.sql`

**Interfaces:**
- Produces:
  - `type public.plano as enum ('mensal','trimestral','anual')`; `type public.origem_pagamento as enum ('gateway','app_store','google_play','teste_gratis')`; `type public.status_assinatura as enum ('ativa','tolerancia','cancelada','expirada')`
  - `public.precos(plano public.plano pk, valor_centavos integer not null, meses smallint not null)` com seed `('mensal',2990,1),('trimestral',7490,3),('anual',23990,12)`; leitura pública (`anon` e `authenticated`), escrita só `service_role`.
  - `public.assinaturas(id uuid pk default gen_random_uuid(), paciente_id uuid not null references pacientes on delete cascade, plano public.plano, origem public.origem_pagamento not null, status public.status_assinatura not null, valida_ate timestamptz not null, id_externo text, atualizado_em timestamptz not null default now())`
  - `public.iniciar_teste_gratis() returns timestamptz` (`security definer`): só paciente; se `teste_gratis_usado` → `'teste grátis já utilizado'`; senão marca o campo, cria assinatura `origem='teste_gratis'`, `status='ativa'`, `valida_ate = now() + interval '7 days'` e retorna `valida_ate`.
  - `public.e_premium(p_paciente uuid) returns boolean` (`stable`, `security definer`): existe assinatura com `status in ('ativa','tolerancia')` e `valida_ate > now()`. Pode ser chamada pelo próprio paciente ou por médico com vínculo ativo; para qualquer outro executor retorna `false`.
  - RLS: paciente lê as próprias assinaturas; escrita só `service_role` (webhooks das etapas futuras).

- [ ] **Step 1: Escrever `06_assinaturas.sql`**, cobrindo: `precos` legível como `anon`; paciente sem assinatura → `e_premium = false`; `iniciar_teste_gratis()` → `e_premium = true` e `valida_ate` ≈ 7 dias; segunda chamada → `'teste grátis já utilizado'`; assinatura com `valida_ate` no passado (inserida como superusuário) → `false`; status `tolerancia` válido → `true`; médico vinculado vê `e_premium(paciente)` corretamente, médico sem vínculo recebe `false`; paciente tentando `insert into assinaturas` → erro de RLS.
- [ ] **Step 2:** Rodar `run.sh` → FAIL em `06_assinaturas.sql`.
- [ ] **Step 3:** Implementar a migração.
- [ ] **Step 4:** Rodar `run.sh` → todos OK.
- [ ] **Step 5:** Commit `feat(db): assinaturas, preços e teste grátis de 7 dias`.

---

## Fora desta etapa (vem depois)

Exclusão de conta e exportação LGPD (etapa 7), log de acesso do médico e alertas (etapa 4), refeições e treinos (etapa 3), relatórios (etapa 5), webhooks de pagamento (etapa 6), deploy no projeto Supabase real em `sa-east-1` (feito quando houver conta, com `supabase db push`).
