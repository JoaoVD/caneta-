create type public.plano as enum ('mensal', 'trimestral', 'anual');
create type public.origem_pagamento as enum ('gateway', 'app_store', 'google_play', 'teste_gratis');
create type public.status_assinatura as enum ('ativa', 'tolerancia', 'cancelada', 'expirada');

create table public.precos (
  plano public.plano primary key,
  valor_centavos integer not null,
  meses smallint not null
);

insert into public.precos (plano, valor_centavos, meses) values
  ('mensal', 2990, 1),
  ('trimestral', 7490, 3),
  ('anual', 23990, 12);

alter table public.precos enable row level security;

create policy precos_select_publico on public.precos
  for select to anon, authenticated using (true);

create table public.assinaturas (
  id uuid primary key default gen_random_uuid(),
  paciente_id uuid not null references public.pacientes (id) on delete cascade,
  plano public.plano,
  origem public.origem_pagamento not null,
  status public.status_assinatura not null,
  valida_ate timestamptz not null,
  id_externo text,
  atualizado_em timestamptz not null default now(),
  check (origem = 'teste_gratis' or plano is not null)
);

create index assinaturas_paciente on public.assinaturas (paciente_id, valida_ate);

alter table public.assinaturas enable row level security;

create policy assinaturas_select_proprio on public.assinaturas
  for select to authenticated using (paciente_id = auth.uid());

create function public.iniciar_teste_gratis() returns timestamptz
language plpgsql security definer
set search_path = public, extensions, pg_temp
as $$
declare
  v_usado boolean;
  v_ate timestamptz;
begin
  select teste_gratis_usado into v_usado
    from public.pacientes where id = auth.uid() for update;
  if not found then
    raise exception 'apenas pacientes iniciam o teste grátis';
  end if;
  if v_usado then
    raise exception 'teste grátis já utilizado';
  end if;
  v_ate := now() + interval '7 days';
  update public.pacientes set teste_gratis_usado = true where id = auth.uid();
  insert into public.assinaturas (paciente_id, plano, origem, status, valida_ate)
    values (auth.uid(), null, 'teste_gratis', 'ativa', v_ate);
  return v_ate;
end $$;

create function public.e_premium(p_paciente uuid) returns boolean
language sql stable security definer
set search_path = public, extensions, pg_temp
as $$
  select (coalesce(p_paciente = auth.uid(), false) or public.medico_ve_paciente(p_paciente))
     and exists (
       select 1 from public.assinaturas a
        where a.paciente_id = p_paciente
          and a.status in ('ativa', 'tolerancia')
          and a.valida_ate > now()
     )
$$;

revoke execute on function public.iniciar_teste_gratis() from public, anon;
grant execute on function public.iniciar_teste_gratis() to authenticated;
revoke execute on function public.e_premium(uuid) from public, anon;
grant execute on function public.e_premium(uuid) to authenticated;
