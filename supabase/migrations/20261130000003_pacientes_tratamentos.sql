create type public.sexo as enum ('feminino', 'masculino', 'outro');
create type public.frequencia as enum ('semanal', 'diaria');

create table public.pacientes (
  id uuid primary key references public.perfis (id) on delete cascade,
  data_nascimento date not null,
  sexo public.sexo not null,
  altura_cm numeric(5,1) not null check (altura_cm between 100 and 250),
  peso_inicial_kg numeric(5,1),
  cintura_cm numeric(5,1),
  teste_gratis_usado boolean not null default false,
  criado_em timestamptz not null default now()
);

alter table public.pacientes enable row level security;

create policy pacientes_select_proprio on public.pacientes
  for select to authenticated using (id = auth.uid());
create policy pacientes_insert_proprio on public.pacientes
  for insert to authenticated with check (id = auth.uid());
create policy pacientes_update_proprio on public.pacientes
  for update to authenticated using (id = auth.uid()) with check (id = auth.uid());

-- Evita age()/interval: comparação de interval trata mês como 30 dias e erra no dia 31.
create function public.e_maior_de_idade(p_nascimento date, p_hoje date) returns boolean
language sql immutable
set search_path = public, extensions, pg_temp
as $$
  select p_nascimento <= (p_hoje - interval '18 years')::date
$$;

-- Não é security definer: current_user é o papel do cliente, que lê o próprio perfil via RLS.
create function public.validar_paciente() returns trigger
language plpgsql
set search_path = public, extensions, pg_temp
as $$
begin
  if not exists (select 1 from public.perfis where id = new.id and papel = 'paciente') then
    raise exception 'perfil não é de paciente';
  end if;
  if not public.e_maior_de_idade(new.data_nascimento, current_date) then
    raise exception 'Caneta+ é para maiores de 18 anos';
  end if;
  if current_user in ('authenticated', 'anon') then
    new.teste_gratis_usado := false;
  end if;
  return new;
end $$;

create trigger pacientes_validar before insert on public.pacientes
  for each row execute function public.validar_paciente();

create function public.proteger_campos_paciente() returns trigger
language plpgsql
set search_path = public, extensions, pg_temp
as $$
begin
  if new.teste_gratis_usado is distinct from old.teste_gratis_usado
     and current_user in ('authenticated', 'anon') then
    raise exception 'campo controlado pelo sistema';
  end if;
  return new;
end $$;

create trigger pacientes_proteger before update on public.pacientes
  for each row execute function public.proteger_campos_paciente();

create table public.tratamentos (
  id uuid primary key default gen_random_uuid(),
  paciente_id uuid not null references public.pacientes (id) on delete cascade,
  medicamento text not null,
  dose_texto text not null,
  frequencia public.frequencia not null,
  dia_semana smallint check (dia_semana between 0 and 6),
  horario time not null,
  inicio date not null,
  encerrado_em date,
  criado_em timestamptz not null default now(),
  check (frequencia = 'diaria' or dia_semana is not null)
);

create unique index tratamentos_um_ativo on public.tratamentos (paciente_id)
  where encerrado_em is null;

alter table public.tratamentos enable row level security;

create policy tratamentos_select_proprio on public.tratamentos
  for select to authenticated using (paciente_id = auth.uid());
create policy tratamentos_insert_proprio on public.tratamentos
  for insert to authenticated with check (paciente_id = auth.uid());
create policy tratamentos_update_proprio on public.tratamentos
  for update to authenticated using (paciente_id = auth.uid()) with check (paciente_id = auth.uid());
create policy tratamentos_delete_proprio on public.tratamentos
  for delete to authenticated using (paciente_id = auth.uid());
