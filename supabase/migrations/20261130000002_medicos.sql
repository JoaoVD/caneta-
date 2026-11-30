create type public.status_medico as enum ('pendente', 'verificado', 'recusado');

create table public.medicos (
  id uuid primary key references public.perfis (id) on delete cascade,
  crm text not null,
  uf char(2) not null,
  especialidade text not null,
  celular text,
  codigo text unique not null,
  status public.status_medico not null default 'pendente',
  verificado_em timestamptz,
  unique (crm, uf)
);

alter table public.medicos enable row level security;

create function public.gerar_codigo_medico(p_nome text) returns text
language plpgsql security definer
set search_path = public, extensions, pg_temp
as $$
declare
  v_nome text;
  v_codigo text;
begin
  v_nome := substr(
    regexp_replace(
      upper(extensions.unaccent(coalesce(split_part(btrim(p_nome), ' ', 1), ''))),
      '[^A-Z]', '', 'g'),
    1, 8);
  if v_nome = '' then v_nome := 'MED'; end if;
  loop
    v_codigo := 'DR-' || v_nome || '-' || lpad(floor(random() * 10000)::int::text, 4, '0');
    exit when not exists (select 1 from public.medicos where codigo = v_codigo);
  end loop;
  return v_codigo;
end $$;

revoke execute on function public.gerar_codigo_medico(text) from public, anon, authenticated;

create function public.preparar_medico() returns trigger
language plpgsql security definer
set search_path = public, extensions, pg_temp
as $$
declare
  v_perfil public.perfis;
begin
  select * into v_perfil from public.perfis where id = new.id;
  if v_perfil.id is null or v_perfil.papel <> 'medico' then
    raise exception 'perfil não é de médico';
  end if;
  -- security definer: current_user é o dono; o papel da sessão vem de current_setting('role')
  if current_setting('role') in ('authenticated', 'anon') then
    new.status := 'pendente';
    new.verificado_em := null;
    new.codigo := public.gerar_codigo_medico(v_perfil.nome);
  elsif new.codigo is null then
    new.codigo := public.gerar_codigo_medico(v_perfil.nome);
  end if;
  return new;
end $$;

create trigger preparar_medico
before insert on public.medicos
for each row execute function public.preparar_medico();

create function public.proteger_medico() returns trigger
language plpgsql
set search_path = public, extensions, pg_temp
as $$
begin
  if (new.status is distinct from old.status
      or new.codigo is distinct from old.codigo
      or new.verificado_em is distinct from old.verificado_em)
     and current_user in ('authenticated', 'anon')
     and not public.e_admin() then
    raise exception 'apenas o admin altera status e código';
  end if;
  if (new.crm is distinct from old.crm or new.uf is distinct from old.uf)
     and current_user in ('authenticated', 'anon') then
    new.status := 'pendente';
    new.verificado_em := null;
  end if;
  return new;
end $$;

create trigger proteger_medico
before update on public.medicos
for each row execute function public.proteger_medico();

create function public.admin_verificar_medico(p_medico uuid, p_aprovar boolean) returns void
language plpgsql security definer
set search_path = public, extensions, pg_temp
as $$
begin
  if not public.e_admin() then
    raise exception 'apenas admin';
  end if;
  update public.medicos
     set status = case when p_aprovar then 'verificado'::public.status_medico else 'recusado'::public.status_medico end,
         verificado_em = now()
   where id = p_medico;
  if not found then
    raise exception 'médico não encontrado';
  end if;
end $$;

create policy medicos_select on public.medicos
  for select using (id = auth.uid() or public.e_admin());

create policy medicos_insert on public.medicos
  for insert with check (id = auth.uid());

create policy medicos_update on public.medicos
  for update using (id = auth.uid()) with check (id = auth.uid());
