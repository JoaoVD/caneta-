create type public.padrao_alimentar as enum ('onivoro','vegetariano','vegano','pescetariano');
create type public.orcamento as enum ('economico','livre');
create type public.local_treino as enum ('casa_sem_equipamento','casa_com_equipamento','academia');
create type public.nivel_treino as enum ('iniciante','intermediario','60_mais');
create type public.status_conteudo as enum ('rascunho','revisado');

create table public.preferencias (
  paciente_id uuid primary key references public.pacientes (id) on delete cascade,
  padrao_alimentar public.padrao_alimentar not null,
  restricoes text[] not null default '{}',
  orcamento public.orcamento not null,
  refeicoes_por_dia smallint not null check (refeicoes_por_dia between 3 and 6),
  local_treino public.local_treino not null,
  nivel_treino public.nivel_treino not null,
  dias_treino smallint not null check (dias_treino between 2 and 4),
  duracao_treino smallint not null check (duracao_treino in (20, 30, 45)),
  limitacoes text[] not null default '{}',
  atualizado_em timestamptz not null default now()
);

alter table public.preferencias enable row level security;
create policy preferencias_select on public.preferencias
  for select to authenticated
  using (paciente_id = auth.uid() or public.medico_ve_paciente(paciente_id));
create policy preferencias_insert_proprio on public.preferencias
  for insert to authenticated with check (paciente_id = auth.uid());
create policy preferencias_update_proprio on public.preferencias
  for update to authenticated using (paciente_id = auth.uid()) with check (paciente_id = auth.uid());
create policy preferencias_delete_proprio on public.preferencias
  for delete to authenticated using (paciente_id = auth.uid());
revoke all on public.preferencias from anon;

create table public.parametros (
  chave text primary key,
  valor numeric not null,
  unidade text not null,
  descricao text not null,
  status public.status_conteudo not null default 'rascunho'
);

create table public.sinais_alarme (
  codigo text primary key,
  texto text not null,
  ordem smallint not null,
  status public.status_conteudo not null default 'rascunho'
);

-- conteúdo de referência: leitura para logados; escrita só service_role (bypassrls)
alter table public.parametros enable row level security;
alter table public.sinais_alarme enable row level security;
create policy parametros_select on public.parametros for select to authenticated using (true);
create policy sinais_alarme_select on public.sinais_alarme for select to authenticated using (true);
revoke all on public.parametros, public.sinais_alarme from anon, authenticated;
grant select on public.parametros, public.sinais_alarme to authenticated;

insert into public.parametros (chave, valor, unidade, descricao, status) values
  ('agua_ml_por_kg', 35, 'ml/kg', 'Meta diária de água por kg de peso', 'rascunho'),
  ('agua_ml_min', 1500, 'ml', 'Meta mínima de água', 'rascunho'),
  ('agua_ml_max', 3500, 'ml', 'Meta máxima de água', 'rascunho');

insert into public.sinais_alarme (codigo, texto, ordem) values
  ('dor_abdominal_forte', 'Dor forte na barriga que não passa', 1),
  ('vomitos_sem_hidratar', 'Vômitos que impedem beber líquidos', 2),
  ('dor_febre_ictericia', 'Dor forte com febre ou pele amarelada', 3);

create function public.validar_alarmes_sintomas() returns trigger
language plpgsql
set search_path = public, extensions, pg_temp
as $$
begin
  if exists (
    select 1 from unnest(new.alarmes) c
     where c is null or c not in (select codigo from public.sinais_alarme)
  ) then
    raise exception 'sinal de alarme desconhecido';
  end if;
  return new;
end $$;

create trigger sintomas_validar_alarmes
  before insert or update on public.sintomas
  for each row execute function public.validar_alarmes_sintomas();
