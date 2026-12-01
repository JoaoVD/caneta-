create unique index assinaturas_lojas_externo on public.assinaturas(origem, id_externo)
  where origem in ('app_store','google_play') and id_externo is not null;

create table public.sincronizacoes_lojas (
  paciente_id uuid primary key references public.pacientes(id) on delete cascade,
  consultado_em timestamptz not null
);
alter table public.sincronizacoes_lojas enable row level security;
revoke all on public.sincronizacoes_lojas from public, anon, authenticated;
grant select, insert, update on public.sincronizacoes_lojas to service_role;

create function public.atualizar_direito_loja(
  p_paciente uuid, p_origem public.origem_pagamento, p_plano public.plano,
  p_validade timestamptz, p_consultado_em timestamptz
) returns void
language plpgsql
set search_path = public, extensions, pg_temp
as $$
declare
  v_id_externo text := 'revenuecat:' || public.hash_titular(p_paciente);
begin
  if (p_origem is not null and p_origem not in ('app_store','google_play'))
     or ((p_origem is null) <> (p_plano is null))
     or ((p_origem is null) <> (p_validade is null)) then
    raise exception 'direito de assinatura inválido';
  end if;
  perform 1 from public.pacientes where id = p_paciente for update;
  if not found then return; end if;
  insert into public.sincronizacoes_lojas (paciente_id, consultado_em)
    values (p_paciente, p_consultado_em)
    on conflict (paciente_id) do update set consultado_em = excluded.consultado_em
    where sincronizacoes_lojas.consultado_em <= excluded.consultado_em;
  if not found then return; end if;
  update public.assinaturas set status = 'expirada', atualizado_em = now()
    where paciente_id = p_paciente and id_externo = v_id_externo
      and origem in ('app_store','google_play') and origem is distinct from p_origem
      and status <> 'expirada';
  if p_origem is null then return; end if;
  insert into public.assinaturas (paciente_id, origem, plano, status, valida_ate, id_externo)
    values (p_paciente, p_origem, p_plano,
      case when p_validade > now() then 'ativa'::public.status_assinatura
           else 'expirada'::public.status_assinatura end,
      p_validade, v_id_externo)
    on conflict (origem, id_externo) where origem in ('app_store','google_play') and id_externo is not null
    do update set plano = excluded.plano, status = excluded.status,
      valida_ate = excluded.valida_ate, atualizado_em = now();
end;
$$;
revoke execute on function public.atualizar_direito_loja(uuid, public.origem_pagamento, public.plano, timestamptz, timestamptz)
  from public, anon, authenticated;
grant execute on function public.atualizar_direito_loja(uuid, public.origem_pagamento, public.plano, timestamptz, timestamptz)
  to service_role;
