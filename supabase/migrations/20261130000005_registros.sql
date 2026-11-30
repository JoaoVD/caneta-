create type public.local_aplicacao as enum ('abdome_esq','abdome_dir','coxa_esq','coxa_dir','braco_esq','braco_dir');
create table public.aplicacoes (
  id uuid primary key default gen_random_uuid(),
  paciente_id uuid not null references public.pacientes (id) on delete cascade,
  aplicada_em timestamptz not null,
  dose_texto text not null,
  local public.local_aplicacao not null,
  criado_em timestamptz not null default now()
);
create index aplicacoes_paciente_aplicada on public.aplicacoes (paciente_id, aplicada_em);

create table public.sintomas (
  id uuid primary key default gen_random_uuid(),
  paciente_id uuid not null references public.pacientes (id) on delete cascade,
  dia date not null,
  nausea smallint check (nausea between 0 and 3),
  vomito smallint check (vomito between 0 and 3),
  intestino_preso smallint check (intestino_preso between 0 and 3),
  azia smallint check (azia between 0 and 3),
  cansaco smallint check (cansaco between 0 and 3),
  tontura smallint check (tontura between 0 and 3),
  falta_apetite smallint check (falta_apetite between 0 and 3),
  diarreia smallint check (diarreia between 0 and 3),
  alarmes text[] not null default '{}',
  nota text,
  criado_em timestamptz not null default now(),
  unique (paciente_id, dia)
);

create table public.pesos (
  id uuid primary key default gen_random_uuid(),
  paciente_id uuid not null references public.pacientes (id) on delete cascade,
  medido_em date not null,
  peso_kg numeric(5,1) not null check (peso_kg between 30 and 400),
  cintura_cm numeric(5,1)
);
create index pesos_paciente_medido on public.pesos (paciente_id, medido_em);

create table public.agua (
  id uuid primary key default gen_random_uuid(),
  paciente_id uuid not null references public.pacientes (id) on delete cascade,
  registrado_em timestamptz not null default now(),
  ml integer not null check (ml between 50 and 2000)
);
create index agua_paciente_registrado on public.agua (paciente_id, registrado_em);

alter table public.aplicacoes enable row level security;
create policy aplicacoes_select on public.aplicacoes
  for select to authenticated
  using (paciente_id = auth.uid() or public.medico_ve_paciente(paciente_id));
create policy aplicacoes_insert_proprio on public.aplicacoes
  for insert to authenticated with check (paciente_id = auth.uid());
create policy aplicacoes_update_proprio on public.aplicacoes
  for update to authenticated using (paciente_id = auth.uid()) with check (paciente_id = auth.uid());
create policy aplicacoes_delete_proprio on public.aplicacoes
  for delete to authenticated using (paciente_id = auth.uid());

alter table public.sintomas enable row level security;
create policy sintomas_select on public.sintomas
  for select to authenticated
  using (paciente_id = auth.uid() or public.medico_ve_paciente(paciente_id));
create policy sintomas_insert_proprio on public.sintomas
  for insert to authenticated with check (paciente_id = auth.uid());
create policy sintomas_update_proprio on public.sintomas
  for update to authenticated using (paciente_id = auth.uid()) with check (paciente_id = auth.uid());
create policy sintomas_delete_proprio on public.sintomas
  for delete to authenticated using (paciente_id = auth.uid());

alter table public.pesos enable row level security;
create policy pesos_select on public.pesos
  for select to authenticated
  using (paciente_id = auth.uid() or public.medico_ve_paciente(paciente_id));
create policy pesos_insert_proprio on public.pesos
  for insert to authenticated with check (paciente_id = auth.uid());
create policy pesos_update_proprio on public.pesos
  for update to authenticated using (paciente_id = auth.uid()) with check (paciente_id = auth.uid());
create policy pesos_delete_proprio on public.pesos
  for delete to authenticated using (paciente_id = auth.uid());

alter table public.agua enable row level security;
create policy agua_select on public.agua
  for select to authenticated
  using (paciente_id = auth.uid() or public.medico_ve_paciente(paciente_id));
create policy agua_insert_proprio on public.agua
  for insert to authenticated with check (paciente_id = auth.uid());
create policy agua_update_proprio on public.agua
  for update to authenticated using (paciente_id = auth.uid()) with check (paciente_id = auth.uid());
create policy agua_delete_proprio on public.agua
  for delete to authenticated using (paciente_id = auth.uid());
