-- As restrições do cadastro incluem texto livre. Uma alergia que ainda não
-- tem correspondência revisada suspende sugestões em vez de liberar receitas.
create function public.alergeno_da_restricao(p_restricao text) returns text
language sql immutable strict
set search_path = public, extensions, pg_temp
as $$
  select case lower(btrim(translate(p_restricao, 'áàãâéêíóôõúçÁÀÃÂÉÊÍÓÔÕÚÇ', 'aaaaeeioooucAAAAEEIOOOUC')))
    when 'sem_lactose' then 'lactose'
    when 'sem_gluten' then 'gluten'
    when 'alergia:leite' then 'leite'
    when 'alergia:laticinios' then 'leite'
    when 'alergia:ovo' then 'ovo'
    when 'alergia:ovos' then 'ovo'
    when 'alergia:soja' then 'soja'
    when 'alergia:trigo' then 'trigo'
    when 'alergia:gluten' then 'gluten'
    when 'alergia:peixe' then 'peixe'
    when 'alergia:peixes' then 'peixe'
    when 'alergia:amendoim' then 'amendoim'
    when 'alergia:castanhas' then 'castanhas'
    when 'alergia:crustaceos' then 'crustaceos'
    else null
  end;
$$;

create function public.montar_cardapio(p_inicio date, p_preferencias public.preferencias, p_meta integer)
returns jsonb
language plpgsql stable
set search_path = public, extensions, pg_temp
as $$
declare
  v_dias jsonb := '[]';
  v_opcoes jsonb := '[]';
  v_usos text[] := '{}';
  v_restricoes text[];
  v_momentos public.momento_refeicao[] := array['cafe', 'almoco', 'jantar']::public.momento_refeicao[];
  v_dia date;
  v_momento public.momento_refeicao;
  v_receita public.receitas;
  v_leve public.receitas;
  v_refeicoes jsonb;
  v_falta integer;
  v_restantes integer;
  v_restricao_desconhecida boolean;
begin
  if p_preferencias.refeicoes_por_dia >= 4 then v_momentos := array_append(v_momentos, 'lanche'); end if;
  if p_preferencias.refeicoes_por_dia >= 5 then v_momentos := array_append(v_momentos, 'lanche_manha'); end if;
  if p_preferencias.refeicoes_por_dia >= 6 then v_momentos := array_append(v_momentos, 'ceia'); end if;
  select coalesce(array_agg(public.alergeno_da_restricao(r)), '{}')
    into v_restricoes from unnest(p_preferencias.restricoes) r;
  v_restricao_desconhecida := array_position(v_restricoes, null) is not null;

  if not v_restricao_desconhecida then
    select coalesce(jsonb_agg(to_jsonb(r) - 'status' order by r.nome), '[]')
      into v_opcoes
      from public.receitas r
     where p_preferencias.padrao_alimentar = any(r.padroes)
       and (p_preferencias.orcamento = 'livre' or r.economica)
       and not (r.alergenos && v_restricoes);
  end if;

  for i in 0..6 loop
    v_dia := p_inicio + i;
    v_refeicoes := '[]';
    v_falta := p_meta;
    v_restantes := cardinality(v_momentos);
    for v_momento in select m from unnest(v_momentos) m order by m loop
      select r.* into v_receita
        from jsonb_populate_recordset(null::public.receitas, v_opcoes) r
       where v_momento = any(r.momentos)
         and cardinality(array_positions(v_usos, r.codigo)) < 2
       order by case when v_falta is null then 0
                     else abs(r.proteina_g - greatest(v_falta, 0)::numeric / v_restantes) end,
                cardinality(array_positions(v_usos, r.codigo)), md5(r.codigo || v_dia::text)
       limit 1;

      select r.* into v_leve
        from jsonb_populate_recordset(null::public.receitas, v_opcoes) r
       where r.leve and v_momento = any(r.momentos)
       order by md5(r.codigo || v_dia::text || v_momento::text)
       limit 1;

      v_refeicoes := v_refeicoes || jsonb_build_array(jsonb_build_object(
        'momento', v_momento, 'receita', v_receita.codigo, 'leve', v_leve.codigo));
      if v_receita.codigo is not null then
        v_usos := array_append(v_usos, v_receita.codigo);
        v_falta := v_falta - v_receita.proteina_g;
      end if;
      v_restantes := v_restantes - 1;
    end loop;
    v_dias := v_dias || jsonb_build_array(jsonb_build_object('dia', v_dia, 'refeicoes', v_refeicoes));
  end loop;

  return jsonb_build_object('dias', v_dias, 'receitas', v_opcoes,
                            'restricao_desconhecida', v_restricao_desconhecida);
end;
$$;

create function public.montar_treinos(p_inicio date, p_preferencias public.preferencias) returns jsonb
language sql stable
set search_path = public, extensions, pg_temp
as $$
  with agenda as (
    select d - 1 as deslocamento, ord::int as ordem
    from unnest(case p_preferencias.dias_treino
      when 2 then array[1, 4]
      when 3 then array[1, 3, 5]
      when 4 then array[1, 2, 4, 6]
    end) with ordinality a(d, ord)
  ), elegiveis as (
    select e.* from public.exercicios e
     where p_preferencias.local_treino = any(e.locais)
       and p_preferencias.nivel_treino = any(e.niveis)
       and not (e.contraindicacoes && p_preferencias.limitacoes)
  )
  select coalesce(jsonb_agg(jsonb_build_object(
    'dia', p_inicio + a.deslocamento, 'titulo', 'Treino ' || chr(64 + a.ordem),
    'exercicios', (
      select coalesce(jsonb_agg(x.dados order by x.posicao, x.ordem), '[]')
      from (
        select (to_jsonb(e) - 'status') || jsonb_build_object('alternativa', alt.nome) as dados,
               row_number() over (partition by e.grupo order by md5(e.codigo || a.ordem::text)) as posicao,
               md5(e.codigo || a.ordem::text) as ordem
          from elegiveis e
          left join elegiveis alt on alt.codigo = e.alternativa_codigo
         order by posicao, ordem
         limit case p_preferencias.duracao_treino when 20 then 4 when 30 then 6 else 8 end
      ) x
    )) order by a.ordem), '[]') from agenda a
$$;

create function public.rotina_semanal(p_dia date) returns jsonb
language plpgsql stable
set search_path = public, extensions, pg_temp
as $$
declare
  v_uid uuid := auth.uid();
  v_inicio date := date_trunc('week', p_dia)::date;
  v_hoje date := (now() at time zone 'America/Sao_Paulo')::date;
  v_preferencias public.preferencias;
  v_peso numeric;
  v_por_kg numeric;
  v_min numeric;
  v_max numeric;
  v_meta integer;
  v_treinos jsonb;
  v_refeicoes jsonb;
  v_registros_treino jsonb;
  v_feitos integer;
  v_previstos integer;
  v_aderencia integer;
  v_primeiro_registro date;
begin
  if v_uid is null or not public.e_premium(v_uid) then
    return jsonb_build_object('premium', false);
  end if;
  if p_dia is null or not isfinite(p_dia) then
    raise exception 'informe uma data válida';
  end if;
  select * into v_preferencias from public.preferencias where paciente_id = v_uid;
  if not found then
    return jsonb_build_object('premium', true, 'preferencias', null);
  end if;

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

  select coalesce(jsonb_agg(to_jsonb(r) - 'paciente_id' order by dia, momento), '[]')
    into v_refeicoes from public.registros_refeicao r
   where r.paciente_id = v_uid and r.dia between v_inicio and v_inicio + 6;
  select coalesce(jsonb_agg(to_jsonb(r) - 'paciente_id' order by dia), '[]')
    into v_registros_treino from public.registros_treino r
   where r.paciente_id = v_uid and r.dia between v_inicio and v_inicio + 6;

  v_treinos := public.montar_treinos(v_inicio, v_preferencias);
  select min(dia) into v_primeiro_registro from public.registros_treino where paciente_id = v_uid;
  select count(*), count(*) filter (where r.resultado = 'feito')
    into v_previstos, v_feitos
    from generate_series(v_hoje - 28, v_hoje - 1, interval '1 day') as g(dia)
    left join public.registros_treino r on r.paciente_id = v_uid and r.dia = g.dia::date
   where extract(isodow from g.dia)::int = any(case v_preferencias.dias_treino
      when 2 then array[1, 4] when 3 then array[1, 3, 5] else array[1, 2, 4, 6] end)
     and g.dia::date >= v_primeiro_registro;
  v_aderencia := round(100.0 * v_feitos / nullif(v_previstos, 0));

  return jsonb_build_object(
    'premium', true, 'premium_ate', (select max(valida_ate) from public.assinaturas
      where paciente_id = v_uid and status in ('ativa', 'tolerancia') and valida_ate > now()),
    'preferencias', to_jsonb(v_preferencias) - 'paciente_id',
    'meta_proteina', v_meta, 'cardapio', public.montar_cardapio(v_inicio, v_preferencias, v_meta),
    'treinos', v_treinos, 'registros_refeicao', v_refeicoes, 'registros_treino', v_registros_treino,
    'aderencia_treino', v_aderencia,
    'sugerir_progressao', coalesce(v_primeiro_registro <= v_hoje - 28 and v_aderencia >= 70, false)
  );
end;
$$;

revoke execute on function public.alergeno_da_restricao(text),
  public.montar_cardapio(date, public.preferencias, integer),
  public.montar_treinos(date, public.preferencias), public.rotina_semanal(date)
  from public, anon;
grant execute on function public.alergeno_da_restricao(text),
  public.montar_cardapio(date, public.preferencias, integer),
  public.montar_treinos(date, public.preferencias), public.rotina_semanal(date) to authenticated;
