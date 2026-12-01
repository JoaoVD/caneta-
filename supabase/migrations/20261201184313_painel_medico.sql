-- A ficha e a lista passam por funções que registram quem consultou cada paciente.
drop policy pacientes_select_medico on public.pacientes;
drop policy tratamentos_select_medico on public.tratamentos;
drop policy perfis_select_vinculados on public.perfis;
drop policy medicos_select_paciente on public.medicos;
drop policy vinculos_select on public.vinculos;
create policy vinculos_select_proprio on public.vinculos
  for select to authenticated using (paciente_id = (select auth.uid()));
drop policy alertas_select_medico on public.alertas;

alter policy aplicacoes_select on public.aplicacoes using (paciente_id = (select auth.uid()));
alter policy sintomas_select on public.sintomas using (paciente_id = (select auth.uid()));
alter policy pesos_select on public.pesos using (paciente_id = (select auth.uid()));
alter policy agua_select on public.agua using (paciente_id = (select auth.uid()));
alter policy preferencias_select on public.preferencias using (paciente_id = (select auth.uid()));

revoke execute on function public.registrar_acesso(uuid, public.recurso_acesso) from authenticated;

create function public.painel_adesao(p_paciente uuid, p_ini date, p_fim date) returns integer
language sql stable
set search_path = public, extensions, pg_temp
as $$
  with previstas as (
    select count(*) as quantidade
      from public.tratamentos t
      cross join lateral generate_series(
        greatest(t.inicio, p_ini), least(coalesce(t.encerrado_em, p_fim), p_fim),
        interval '1 day'
      ) d
     where t.paciente_id = p_paciente
       and (t.frequencia = 'diaria' or extract(dow from d)::int = t.dia_semana)
  ), feitas as (
    select count(distinct (a.aplicada_em at time zone 'America/Sao_Paulo')::date) as quantidade
      from public.aplicacoes a where a.paciente_id = p_paciente
       and a.aplicada_em >= p_ini::timestamp at time zone 'America/Sao_Paulo'
       and a.aplicada_em < (p_fim + 1)::timestamp at time zone 'America/Sao_Paulo'
  )
  select round(least(f.quantidade, p.quantidade) * 100.0 / nullif(p.quantidade, 0))::int
    from previstas p cross join feitas f
$$;
revoke execute on function public.painel_adesao(uuid, date, date) from public, anon, authenticated;

create function public.painel_pacientes(p_pagina integer default 1) returns jsonb
language plpgsql security definer
set search_path = public, extensions, pg_temp
as $$
declare
  v_medico uuid := auth.uid();
  v_hoje date := (now() at time zone 'America/Sao_Paulo')::date;
  v_inicio date := date_trunc('month', v_hoje)::date;
  v_paciente record;
  v_lista jsonb := '[]';
begin
  if not exists (select 1 from public.medicos where id = v_medico and status = 'verificado') then
    raise exception 'médico ainda não verificado';
  end if;
  if p_pagina is null or p_pagina not between 1 and 10000 then
    raise exception 'página inválida';
  end if;
  for v_paciente in
    select p.id, u.nome, extract(year from age(v_hoje, p.data_nascimento))::integer as idade,
      v.proximo_retorno,
      (select t.medicamento from public.tratamentos t
        where t.paciente_id = p.id and t.encerrado_em is null limit 1) as medicamento,
      (select count(*) from public.alertas a
        where a.paciente_id = p.id and not exists (
          select 1 from public.alertas_vistos av where av.alerta_id = a.id and av.medico_id = v_medico
        )) as alertas,
      (select (array_agg(x.peso_kg order by x.medido_em desc))[1]
            - (array_agg(x.peso_kg order by x.medido_em))[1]
        from public.pesos x where x.paciente_id = p.id and x.medido_em between v_inicio and v_hoje
        having count(*) >= 2) as variacao_peso_kg,
      public.painel_adesao(p.id, v_inicio, v_hoje) as adesao_pct,
      public.e_premium(p.id) as premium
    from public.vinculos v
    join public.pacientes p on p.id = v.paciente_id
    join public.perfis u on u.id = p.id
    where v.medico_id = v_medico and v.ativo
    order by alertas desc, u.nome, p.id
    limit 30 offset (p_pagina - 1) * 30
  loop
    perform public.registrar_acesso(v_paciente.id, 'ficha');
    v_lista := v_lista || jsonb_build_array(to_jsonb(v_paciente));
  end loop;
  return v_lista;
end;
$$;

create function public.painel_ficha(p_paciente uuid) returns jsonb
language plpgsql security definer
set search_path = public, extensions, pg_temp
as $$
declare
  v_hoje date := (now() at time zone 'America/Sao_Paulo')::date;
  v_premium boolean;
  v_retorno date;
begin
  perform public.registrar_acesso(p_paciente, 'ficha');
  v_premium := public.e_premium(p_paciente);
  select proximo_retorno into v_retorno from public.vinculos
   where medico_id = auth.uid() and paciente_id = p_paciente and ativo;
  return jsonb_build_object(
    'nome', (select nome from public.perfis where id = p_paciente),
    'premium', v_premium, 'proximo_retorno', v_retorno,
    'adesao_pct', public.painel_adesao(p_paciente, date_trunc('month', v_hoje)::date, v_hoje),
    'tratamento', (select to_jsonb(t) - 'id' - 'paciente_id' from public.tratamentos t
      where t.paciente_id = p_paciente and t.encerrado_em is null limit 1),
    'pesos', (select coalesce(jsonb_agg(to_jsonb(x) - 'id' - 'paciente_id'), '[]')
      from (select * from public.pesos where paciente_id = p_paciente order by medido_em desc limit 100) x),
    'sintomas', (select coalesce(jsonb_agg(to_jsonb(x) - 'id' - 'paciente_id'), '[]')
      from (select * from public.sintomas where paciente_id = p_paciente order by dia desc limit 100) x),
    'aplicacoes', (select coalesce(jsonb_agg(to_jsonb(x) - 'id' - 'paciente_id'), '[]')
      from (select * from public.aplicacoes where paciente_id = p_paciente order by aplicada_em desc limit 100) x),
    'agua', case when v_premium then (
      select coalesce(jsonb_agg(to_jsonb(x)), '[]')
      from (
        select (registrado_em at time zone 'America/Sao_Paulo')::date as dia, sum(ml) as ml
          from public.agua where paciente_id = p_paciente
         group by 1 order by 1 desc limit 100
      ) x
    ) end,
    'alertas', (select coalesce(jsonb_agg(to_jsonb(x)), '[]')
      from (
        select a.id, a.tipo, a.referencia, a.detalhe, av.visto_em
          from public.alertas a
          left join public.alertas_vistos av on av.alerta_id = a.id and av.medico_id = auth.uid()
         where a.paciente_id = p_paciente
         order by av.visto_em nulls first, a.criado_em desc limit 100
      ) x)
  );
end;
$$;

revoke execute on function public.painel_pacientes(integer), public.painel_ficha(uuid) from public, anon;
grant execute on function public.painel_pacientes(integer), public.painel_ficha(uuid) to authenticated;
