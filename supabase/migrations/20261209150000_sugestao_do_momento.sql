-- "O que eu como agora?": uma ideia de refeição para este momento, conforme
-- como a pessoa está (bem, enjoo, sem fome, com fome), a hora local e as
-- preferências dela. Serve também a quem não é Premium (as 3 melhores ideias),
-- por isso é security definer e só devolve receitas revisadas.

create function public.sugestao_do_momento(p_estado text, p_agora timestamptz default now())
returns jsonb
language plpgsql stable security definer
set search_path = public, extensions, pg_temp
as $$
declare
  v_uid uuid := auth.uid();
  v_local timestamp;
  v_hoje date;
  v_hora numeric;
  v_premium boolean;
  v_preferencias public.preferencias;
  v_restricoes text[];
  v_desconhecida boolean := false;
  v_momento public.momento_refeicao;
  v_alvo public.momento_refeicao;
  v_ordem public.momento_refeicao[] := enum_range(null::public.momento_refeicao);
  v_sugestoes jsonb := '[]';
  v_registros jsonb;
  v_proteina integer;
  v_peso numeric;
  v_por_kg numeric;
  v_min numeric;
  v_max numeric;
  v_meta integer;
begin
  if v_uid is null then
    raise exception 'faça login para continuar';
  end if;
  if p_estado is null or p_estado not in ('bem', 'enjoo', 'sem_fome', 'com_fome') then
    raise exception 'estado inválido';
  end if;
  if not exists (select 1 from public.pacientes where id = v_uid) then
    raise exception 'conclua seu cadastro para receber sugestões';
  end if;

  v_local := coalesce(p_agora, now()) at time zone 'America/Sao_Paulo';
  v_hoje := v_local::date;
  v_hora := extract(hour from v_local) + extract(minute from v_local) / 60;
  v_alvo := case
    when v_hora < 5 then 'ceia'
    when v_hora < 10 then 'cafe'
    when v_hora < 11 then 'lanche_manha'
    when v_hora < 15 then 'almoco'
    when v_hora < 18 then 'lanche'
    when v_hora < 22 then 'jantar'
    else 'ceia'
  end;
  v_premium := public.e_premium(v_uid);

  -- registros de refeição de hoje (para a proteína do dia)
  select coalesce(jsonb_agg(to_jsonb(r) - 'paciente_id' - 'id' order by r.momento), '[]'),
         coalesce(sum(r.proteina_g), 0)
    into v_registros, v_proteina
    from public.registros_refeicao r
   where r.paciente_id = v_uid and r.dia = v_hoje;

  -- meta de proteína, como na rotina semanal
  select peso_kg into v_peso from public.pesos
   where paciente_id = v_uid and medido_em <= v_hoje order by medido_em desc limit 1;
  select max(valor) filter (where chave = 'proteina_g_por_kg'),
         max(valor) filter (where chave = 'proteina_g_min'),
         max(valor) filter (where chave = 'proteina_g_max')
    into v_por_kg, v_min, v_max
    from public.parametros where status = 'revisado' and chave in
      ('proteina_g_por_kg', 'proteina_g_min', 'proteina_g_max');
  if v_peso is not null and v_por_kg > 0 and v_min between 1 and 500
     and v_max between v_min and 500 then
    v_meta := round(least(greatest(v_peso * v_por_kg, v_min), v_max));
  end if;

  select * into v_preferencias from public.preferencias where paciente_id = v_uid;
  if found then
    select coalesce(array_agg(public.alergeno_da_restricao(r)), '{}')
      into v_restricoes from unnest(v_preferencias.restricoes) r;
    v_desconhecida := array_position(v_restricoes, null) is not null;
  end if;

  if v_preferencias.paciente_id is not null and not v_desconhecida then
    -- o momento pedido ou, sem opção nele, o mais próximo que tenha
    select m into v_momento
      from unnest(v_ordem) with ordinality o(m, n)
     where exists (
       select 1 from public.receitas r
        where r.status = 'revisado'
          and o.m = any(r.momentos)
          and v_preferencias.padrao_alimentar = any(r.padroes)
          and (v_preferencias.orcamento = 'livre' or r.economica)
          and not (r.alergenos && v_restricoes)
          and (p_estado in ('bem', 'com_fome') or r.leve))
     order by abs(n - array_position(v_ordem, v_alvo)), n
     limit 1;

    select coalesce(jsonb_agg(item order by ordem), '[]') into v_sugestoes
      from (
        select to_jsonb(r) - 'status' as item,
               row_number() over (order by r.proteina_g desc, md5(r.codigo || v_hoje::text)) as ordem
          from public.receitas r
         where r.status = 'revisado'
           and v_momento = any(r.momentos)
           and v_preferencias.padrao_alimentar = any(r.padroes)
           and (v_preferencias.orcamento = 'livre' or r.economica)
           and not (r.alergenos && v_restricoes)
           and (p_estado in ('bem', 'com_fome') or r.leve)
           and not exists (
             select 1 from public.registros_refeicao g
              where g.paciente_id = v_uid and g.resultado = 'sugerida'
                and g.receita_codigo = r.codigo and g.dia between v_hoje - 1 and v_hoje)
         order by r.proteina_g desc, md5(r.codigo || v_hoje::text)
         limit case when v_premium then 10 else 3 end
      ) s;
  end if;

  return jsonb_build_object(
    'estado', p_estado,
    'dia', v_hoje,
    'momento', coalesce(v_momento, v_alvo),
    'premium', v_premium,
    'preferencias', v_preferencias.paciente_id is not null,
    'restricao_desconhecida', v_desconhecida,
    'meta_proteina', v_meta,
    'proteina_hoje', v_proteina,
    'registros_hoje', v_registros,
    'sugestoes', v_sugestoes
  );
end $$;

revoke execute on function public.sugestao_do_momento(text, timestamptz) from public, anon;
grant execute on function public.sugestao_do_momento(text, timestamptz) to authenticated;
