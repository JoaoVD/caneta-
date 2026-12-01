create table public.resumos_alertas_enviados (
  medico_id uuid not null references public.medicos(id) on delete cascade,
  dia date not null,
  enviado_em timestamptz not null default now(),
  primary key (medico_id, dia)
);
alter table public.resumos_alertas_enviados enable row level security;
revoke all on public.resumos_alertas_enviados from public, anon, authenticated;
grant select, insert on public.resumos_alertas_enviados to service_role;

-- A API do agendador recebe apenas destinatários e a chave do resumo diário.
create function public.resumos_alertas_pendentes()
returns table (medico_id uuid, email text, dia date)
language sql stable security definer
set search_path = public, extensions, pg_temp
as $$
  with janela as (select (now() at time zone 'America/Sao_Paulo')::date - 1 as dia)
  select m.id, u.email, j.dia
  from public.medicos m
  join auth.users u on u.id = m.id
  cross join janela j
  where m.status = 'verificado' and nullif(btrim(u.email), '') is not null
    and not exists (select 1 from public.resumos_alertas_enviados e where e.medico_id = m.id and e.dia = j.dia)
    and exists (
      select 1 from public.vinculos v
      join public.alertas a on a.paciente_id = v.paciente_id
      where v.medico_id = m.id and v.ativo
        and a.criado_em >= j.dia::timestamp at time zone 'America/Sao_Paulo'
        and a.criado_em < (j.dia + 1)::timestamp at time zone 'America/Sao_Paulo'
        and not exists (select 1 from public.alertas_vistos av where av.alerta_id = a.id and av.medico_id = m.id)
    )
  order by m.id
$$;

create function public.registrar_resumo_alertas_enviado(p_medico uuid, p_dia date)
returns void
language sql
set search_path = public, extensions, pg_temp
as $$
  insert into public.resumos_alertas_enviados (medico_id, dia)
  values (p_medico, p_dia) on conflict do nothing
$$;

revoke execute on function public.resumos_alertas_pendentes(),
  public.registrar_resumo_alertas_enviado(uuid, date) from public, anon, authenticated;
grant execute on function public.resumos_alertas_pendentes(),
  public.registrar_resumo_alertas_enviado(uuid, date) to service_role;
