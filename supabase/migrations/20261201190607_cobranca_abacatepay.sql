create table public.abacate_checkouts (
  id uuid primary key default gen_random_uuid(),
  paciente_id uuid not null references public.pacientes(id) on delete cascade,
  plano public.plano not null references public.precos(plano),
  produto text not null,
  valor_centavos integer not null check (valor_centavos > 0),
  checkout_externo text unique,
  assinatura_externa text unique,
  encerrado_em timestamptz,
  pago_ate timestamptz,
  estornado_em timestamptz,
  ultimo_evento_em timestamptz,
  criado_em timestamptz not null default now()
);

create unique index abacate_um_checkout_aberto on public.abacate_checkouts(paciente_id)
  where encerrado_em is null;

create table public.abacate_eventos (
  id text primary key,
  recebido_em timestamptz not null default now()
);

alter table public.abacate_checkouts enable row level security;
alter table public.abacate_eventos enable row level security;
revoke all on public.abacate_checkouts, public.abacate_eventos from public, anon, authenticated;
grant select, insert, update on public.abacate_checkouts to service_role;
grant select, insert on public.abacate_eventos to service_role;

create unique index assinaturas_gateway_externo on public.assinaturas(id_externo)
  where origem = 'gateway' and id_externo is not null;

create function public.reservar_checkout_abacate(
  p_paciente uuid, p_plano public.plano, p_produto text
) returns jsonb
language plpgsql
set search_path = public, extensions, pg_temp
as $$
declare
  v_checkout public.abacate_checkouts;
  v_novo boolean := false;
begin
  perform 1 from public.pacientes where id = p_paciente for update;
  if not found then raise exception 'paciente não encontrado'; end if;
  if exists (select 1 from public.assinaturas where paciente_id = p_paciente
              and status in ('ativa', 'tolerancia') and valida_ate > now()) then
    raise exception 'premium já ativo';
  end if;
  select * into v_checkout from public.abacate_checkouts
    where paciente_id = p_paciente and encerrado_em is null;
  if not found then
    insert into public.abacate_checkouts (paciente_id, plano, produto, valor_centavos)
      select p_paciente, plano, p_produto, valor_centavos from public.precos where plano = p_plano
      returning * into strict v_checkout;
    v_novo := true;
  end if;
  return to_jsonb(v_checkout) || jsonb_build_object('novo', v_novo);
end;
$$;

create function public.evento_abacate(
  p_evento text, p_referencia uuid, p_checkout text, p_assinatura text,
  p_tipo text, p_produto text, p_valor integer,
  p_ocorreu timestamptz, p_pago_ate timestamptz default null
) returns void
language plpgsql
set search_path = public, extensions, pg_temp
as $$
declare
  v_checkout public.abacate_checkouts;
  v_estado public.status_assinatura;
  v_validade timestamptz;
begin
  if p_tipo not in ('pago','falha','cancelado','estornado') or p_ocorreu is null
     or p_checkout is null then raise exception 'evento de cobrança inválido'; end if;
  select * into v_checkout from public.abacate_checkouts
   where id = p_referencia for update;
  if not found then return; end if;
  if (v_checkout.checkout_externo is not null and v_checkout.checkout_externo <> p_checkout)
     or (v_checkout.assinatura_externa is not null and p_assinatura is not null
         and v_checkout.assinatura_externa <> p_assinatura)
     or v_checkout.produto is distinct from p_produto
     or v_checkout.valor_centavos is distinct from p_valor then
    raise exception 'evento sem correspondência com a contratação';
  end if;
  insert into public.abacate_eventos(id) values(p_evento) on conflict do nothing;
  if not found then return; end if;
  if v_checkout.ultimo_evento_em > p_ocorreu and p_tipo = 'falha' then return; end if;
  if p_tipo = 'pago' and v_checkout.estornado_em >= p_ocorreu then return; end if;
  p_assinatura := coalesce(p_assinatura, v_checkout.assinatura_externa);
  if p_tipo = 'pago' then
    if p_assinatura is null or p_pago_ate is null or p_pago_ate <= p_ocorreu then
      raise exception 'período pago inválido';
    end if;
    v_checkout.pago_ate := greatest(v_checkout.pago_ate, p_pago_ate);
  elsif p_tipo = 'estornado' then
    if v_checkout.estornado_em >= p_ocorreu then return; end if;
    if v_checkout.ultimo_evento_em > p_ocorreu then return; end if;
    v_checkout.pago_ate := least(v_checkout.pago_ate, p_ocorreu);
  end if;
  update public.abacate_checkouts set
    checkout_externo = p_checkout,
    assinatura_externa = p_assinatura,
    pago_ate = v_checkout.pago_ate,
    ultimo_evento_em = greatest(ultimo_evento_em, p_ocorreu),
    estornado_em = case when p_tipo = 'estornado' then p_ocorreu else estornado_em end,
    encerrado_em = case when p_tipo = 'cancelado' then p_ocorreu else encerrado_em end
    where id = p_referencia;
  if v_checkout.pago_ate is null or p_assinatura is null then return; end if;

  v_validade := v_checkout.pago_ate;
  v_estado := case when v_validade > now() then 'ativa' else 'expirada' end;
  if p_tipo = 'falha' and v_checkout.encerrado_em is null then
    v_validade := v_validade + interval '3 days';
    v_estado := 'tolerancia';
  elsif p_tipo = 'estornado' then
    v_estado := 'expirada';
  end if;
  insert into public.assinaturas (paciente_id, plano, origem, status, valida_ate, id_externo)
  values (v_checkout.paciente_id, v_checkout.plano, 'gateway', v_estado, v_validade, p_assinatura)
  on conflict (id_externo) where origem = 'gateway' and id_externo is not null
    do update set status = excluded.status, valida_ate = excluded.valida_ate, atualizado_em = now();
end;
$$;

revoke execute on function public.reservar_checkout_abacate(uuid, public.plano, text),
  public.evento_abacate(text, uuid, text, text, text, text, integer, timestamptz, timestamptz)
  from public, anon, authenticated;
grant execute on function public.reservar_checkout_abacate(uuid, public.plano, text),
  public.evento_abacate(text, uuid, text, text, text, text, integer, timestamptz, timestamptz)
  to service_role;

-- O teste grátis é opcional e não solicita meio de pagamento.
create or replace function public.iniciar_teste_gratis() returns timestamptz
language plpgsql security definer
set search_path = public, extensions, pg_temp
as $$
declare
  v_usado boolean;
  v_ate timestamptz;
begin
  select teste_gratis_usado into v_usado
    from public.pacientes where id = auth.uid() for update;
  if not found then raise exception 'apenas pacientes iniciam o teste grátis'; end if;
  if v_usado then raise exception 'teste grátis já utilizado'; end if;
  if exists (select 1 from public.assinaturas where paciente_id = auth.uid() and origem <> 'teste_gratis')
     or exists (select 1 from public.abacate_checkouts where paciente_id = auth.uid() and encerrado_em is null) then
    raise exception 'teste grátis disponível antes da compra';
  end if;
  v_ate := now() + interval '7 days';
  update public.pacientes set teste_gratis_usado = true where id = auth.uid();
  insert into public.assinaturas (paciente_id, plano, origem, status, valida_ate)
    values (auth.uid(), null, 'teste_gratis', 'ativa', v_ate);
  return v_ate;
end;
$$;

create function public.meu_status_assinatura() returns jsonb
language sql stable security definer
set search_path = public, extensions, pg_temp
as $$
  select jsonb_build_object(
    'pode_testar', not p.teste_gratis_usado
      and not exists (select 1 from public.assinaturas where paciente_id = p.id and origem <> 'teste_gratis')
      and c.id is null,
    'renovacao_abacate', c.assinatura_externa is not null,
    'pedido_abacate', c.plano,
    'valida_ate', (select max(valida_ate) from public.assinaturas
      where paciente_id = p.id and status in ('ativa','tolerancia') and valida_ate > now())
  )
  from public.pacientes p
  left join public.abacate_checkouts c on c.paciente_id = p.id and c.encerrado_em is null
  where p.id = (select auth.uid())
$$;
grant select on public.precos to anon, authenticated, service_role;
revoke execute on function public.meu_status_assinatura() from public, anon;
grant execute on function public.meu_status_assinatura() to authenticated;

-- A exclusão não pode desfazer a associação enquanto puder existir cobrança.
create function public.proteger_paciente_com_checkout() returns trigger
language plpgsql
set search_path = public, extensions, pg_temp
as $$
begin
  if exists (select 1 from public.abacate_checkouts
      where paciente_id = old.id and encerrado_em is null) then
    raise exception 'encerre o checkout ou a renovação antes de excluir a conta';
  end if;
  return old;
end;
$$;
create trigger pacientes_proteger_checkout before delete on public.pacientes
  for each row execute function public.proteger_paciente_com_checkout();
revoke execute on function public.proteger_paciente_com_checkout() from public, anon, authenticated;
