-- Dados dos relatórios diário e mensal (premium). Datas locais em America/Sao_Paulo.
-- Voláteis (não stable): quando o chamador é médico, gravam o registro de acesso.

-- Checagens comuns: acesso primeiro (mesma mensagem para id inexistente), depois premium.
create function public.autorizar_relatorio(p_paciente uuid, p_recurso public.recurso_acesso) returns void
language plpgsql security definer
set search_path = public, extensions, pg_temp
as $$
begin
  if p_paciente is null
     or not (coalesce(p_paciente = auth.uid(), false) or public.medico_ve_paciente(p_paciente)) then
    raise exception 'relatório não encontrado';
  end if;
  if not public.e_premium(p_paciente) then
    raise exception 'relatório disponível no plano premium';
  end if;
  if p_paciente is distinct from auth.uid() then
    perform public.registrar_acesso(p_paciente, p_recurso);
  end if;
end $$;

revoke execute on function public.autorizar_relatorio(uuid, public.recurso_acesso)
  from public, anon, authenticated;

create function public.resumo_mensal(p_paciente uuid, p_mes date) returns jsonb
language plpgsql security definer
set search_path = public, extensions, pg_temp
as $$
declare
  v_ini date := date_trunc('month', p_mes)::date;
  v_fim date := (date_trunc('month', p_mes) + interval '1 month - 1 day')::date;
  v_por_kg numeric := public.parametro('agua_ml_por_kg');
  v_min numeric := public.parametro('agua_ml_min');
  v_max numeric := public.parametro('agua_ml_max');
  v_previstas integer;
  v_registradas integer;
  v_peso_ini numeric;
  v_peso_fim numeric;
  v_semanas jsonb;
  v_media integer;
  v_na_meta integer;
  v_obs jsonb;
begin
  perform public.autorizar_relatorio(p_paciente, 'relatorio_mensal');

  select coalesce(sum(
           case when t.frequencia = 'diaria'
                then (least(coalesce(t.encerrado_em, v_fim), v_fim) - greatest(t.inicio, v_ini) + 1)
                else (select count(*) from generate_series(
                        greatest(t.inicio, v_ini), least(coalesce(t.encerrado_em, v_fim), v_fim), interval '1 day') d
                       where extract(dow from d) = t.dia_semana)
           end), 0)
    into v_previstas
    from public.tratamentos t
   where t.paciente_id = p_paciente
     and t.inicio <= v_fim
     and (t.encerrado_em is null or t.encerrado_em >= v_ini)
     and greatest(t.inicio, v_ini) <= least(coalesce(t.encerrado_em, v_fim), v_fim);

  select count(*) into v_registradas
    from public.aplicacoes a
   where a.paciente_id = p_paciente
     and (a.aplicada_em at time zone 'America/Sao_Paulo')::date between v_ini and v_fim;

  select (array_agg(peso_kg order by medido_em, id))[1],
         (array_agg(peso_kg order by medido_em desc, id desc))[1]
    into v_peso_ini, v_peso_fim
    from public.pesos
   where paciente_id = p_paciente and medido_em between v_ini and v_fim;

  select coalesce(jsonb_agg(jsonb_build_object(
           'semana_inicio', w.semana,
           'nausea', w.nausea, 'vomito', w.vomito, 'intestino_preso', w.intestino_preso,
           'azia', w.azia, 'cansaco', w.cansaco, 'tontura', w.tontura,
           'falta_apetite', w.falta_apetite, 'diarreia', w.diarreia
         ) order by w.semana), '[]')
    into v_semanas
    from (
      select s.dia - (extract(isodow from s.dia)::int - 1) as semana,
             max(s.nausea) as nausea, max(s.vomito) as vomito,
             max(s.intestino_preso) as intestino_preso, max(s.azia) as azia,
             max(s.cansaco) as cansaco, max(s.tontura) as tontura,
             max(s.falta_apetite) as falta_apetite, max(s.diarreia) as diarreia
        from public.sintomas s
       where s.paciente_id = p_paciente and s.dia between v_ini and v_fim
       group by 1
    ) w;

  select round(avg(d.total))::integer,
         count(*) filter (where d.total >= coalesce(
           round(least(greatest(v_por_kg * d.peso, v_min), v_max) / 100) * 100, v_min))::integer
    into v_media, v_na_meta
    from (
      select x.dia, x.total,
             (select p.peso_kg from public.pesos p
               where p.paciente_id = p_paciente and p.medido_em <= x.dia
               order by p.medido_em desc, p.id desc limit 1) as peso
        from (select (g.registrado_em at time zone 'America/Sao_Paulo')::date as dia, sum(g.ml) as total
                from public.agua g
               where g.paciente_id = p_paciente
                 and (g.registrado_em at time zone 'America/Sao_Paulo')::date between v_ini and v_fim
               group by 1) x
    ) d;

  select coalesce(jsonb_agg(s.nota order by s.dia), '[]') into v_obs
    from public.sintomas s
   where s.paciente_id = p_paciente and s.dia between v_ini and v_fim
     and btrim(coalesce(s.nota, '')) <> '';

  return jsonb_build_object(
    'mes', to_char(v_ini, 'YYYY-MM'),
    'aplicacoes', jsonb_build_object(
      'previstas', v_previstas,
      'registradas', v_registradas,
      'adesao_pct', case when v_previstas = 0 then null
                         else round(least(v_registradas, v_previstas) * 100.0 / v_previstas) end),
    'peso', jsonb_build_object(
      'inicio', v_peso_ini, 'fim', v_peso_fim, 'variacao', v_peso_fim - v_peso_ini),
    'sintomas_por_semana', v_semanas,
    'agua', jsonb_build_object(
      'media_ml', v_media, 'dias_na_meta', coalesce(v_na_meta, 0),
      'dias_no_mes', v_fim - v_ini + 1),
    'observacoes', v_obs);
end $$;

create function public.resumo_diario(p_paciente uuid, p_dia date) returns jsonb
language plpgsql security definer
set search_path = public, extensions, pg_temp
as $$
declare
  v_sintomas jsonb;
begin
  perform public.autorizar_relatorio(p_paciente, 'relatorio_diario');

  select to_jsonb(s) - 'id' - 'paciente_id' - 'criado_em' into v_sintomas
    from public.sintomas s
   where s.paciente_id = p_paciente and s.dia = p_dia;

  return jsonb_build_object(
    'dia', p_dia,
    'aplicacao', exists (
      select 1 from public.aplicacoes a
       where a.paciente_id = p_paciente
         and (a.aplicada_em at time zone 'America/Sao_Paulo')::date = p_dia),
    'agua_ml', (select coalesce(sum(g.ml), 0) from public.agua g
                 where g.paciente_id = p_paciente
                   and (g.registrado_em at time zone 'America/Sao_Paulo')::date = p_dia),
    'sintomas', v_sintomas,
    'peso', (select p.peso_kg from public.pesos p
              where p.paciente_id = p_paciente and p.medido_em = p_dia
              order by p.id desc limit 1));
end $$;

revoke execute on function public.resumo_mensal(uuid, date), public.resumo_diario(uuid, date)
  from public, anon;
grant execute on function public.resumo_mensal(uuid, date), public.resumo_diario(uuid, date)
  to authenticated;
