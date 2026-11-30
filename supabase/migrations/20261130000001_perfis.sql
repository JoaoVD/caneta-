create schema if not exists extensions;
create extension if not exists pgcrypto with schema extensions;
create extension if not exists unaccent with schema extensions;

create type public.papel as enum ('paciente', 'medico', 'admin');

create table public.perfis (
  id uuid primary key references auth.users (id) on delete cascade,
  papel public.papel not null,
  nome text not null,
  criado_em timestamptz not null default now()
);

alter table public.perfis enable row level security;

create function public.papel_atual() returns public.papel
language sql stable security definer
set search_path = public, extensions, pg_temp
as $$ select papel from public.perfis where id = auth.uid() $$;

create function public.e_admin() returns boolean
language sql stable security definer
set search_path = public, extensions, pg_temp
as $$ select coalesce(public.papel_atual() = 'admin', false) $$;

create function public.ao_criar_usuario() returns trigger
language plpgsql security definer
set search_path = public, extensions, pg_temp
as $$
declare
  v_papel text := new.raw_user_meta_data ->> 'papel';
begin
  insert into public.perfis (id, papel, nome)
  values (
    new.id,
    case when v_papel in ('paciente', 'medico') then v_papel::public.papel else 'paciente'::public.papel end,
    coalesce(
      new.raw_user_meta_data ->> 'nome',
      new.raw_user_meta_data ->> 'full_name',
      new.raw_user_meta_data ->> 'name',
      ''
    )
  );
  return new;
end $$;

create trigger ao_criar_usuario
after insert on auth.users
for each row execute function public.ao_criar_usuario();

create function public.proteger_papel() returns trigger
language plpgsql
set search_path = public, extensions, pg_temp
as $$
begin
  if new.papel is distinct from old.papel
     and current_user in ('authenticated', 'anon')
     and not public.e_admin() then
    raise exception 'papel não pode ser alterado';
  end if;
  return new;
end $$;

create trigger proteger_papel
before update on public.perfis
for each row execute function public.proteger_papel();

create policy perfis_select on public.perfis
  for select using (id = auth.uid() or public.e_admin());

create policy perfis_update on public.perfis
  for update using (id = auth.uid()) with check (id = auth.uid());
