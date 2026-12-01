-- O consentimento original cobria aplicações, sintomas, peso e água.
-- Alimentação e treino recebem uma autorização opcional por vínculo.
create function public.autorizar_habitos_medico(p_medico uuid, p_autorizar boolean) returns void
language plpgsql security definer
set search_path = public, extensions, pg_temp
as $$
declare
  v_paciente uuid := auth.uid();
begin
  if v_paciente is null or p_autorizar is null then
    raise exception 'vínculo não encontrado';
  end if;
  perform 1 from public.vinculos v
    join public.medicos m on m.id = v.medico_id
   where v.paciente_id = v_paciente and v.medico_id = p_medico and v.ativo
     and (not p_autorizar or m.status = 'verificado')
   for update of v;
  if not found then raise exception 'vínculo não encontrado'; end if;

  if p_autorizar then
    if not exists (
      select 1 from public.consentimentos c
      where c.usuario_id = v_paciente and c.medico_id = p_medico
        and c.finalidade = 'compartilhar_medico' and c.versao_texto = 'compartilhar-habitos-2026-12-01'
        and c.revogado_em is null
    ) then
      insert into public.consentimentos (usuario_id, finalidade, versao_texto, medico_id)
      values (v_paciente, 'compartilhar_medico', 'compartilhar-habitos-2026-12-01', p_medico);
    end if;
  else
    update public.consentimentos set revogado_em = now()
     where usuario_id = v_paciente and medico_id = p_medico and finalidade = 'compartilhar_medico'
       and versao_texto = 'compartilhar-habitos-2026-12-01' and revogado_em is null;
  end if;
end;
$$;

create function public.habitos_medicos_autorizados() returns uuid[]
language sql stable
set search_path = public, extensions, pg_temp
as $$
  select coalesce(array_agg(distinct medico_id), '{}'::uuid[])
    from public.consentimentos
   where usuario_id = (select auth.uid()) and finalidade = 'compartilhar_medico'
     and versao_texto = 'compartilhar-habitos-2026-12-01'
     and revogado_em is null and medico_id is not null
$$;

create function public.pode_ver_habitos(p_paciente uuid) returns boolean
language sql stable
set search_path = public, extensions, pg_temp
as $$
  select coalesce(p_paciente = (select auth.uid()), false)
    or (public.medico_ve_paciente(p_paciente) and exists (
      select 1 from public.consentimentos
      where usuario_id = p_paciente and medico_id = (select auth.uid())
        and finalidade = 'compartilhar_medico' and versao_texto = 'compartilhar-habitos-2026-12-01'
        and revogado_em is null
    ))
$$;

create function public.habitos_do_periodo(p_paciente uuid, p_inicio date, p_fim date) returns jsonb
language sql stable
set search_path = public, extensions, pg_temp
as $$
  with refeicoes as (
    select r.dia, sum(r.proteina_g)::integer as total_g, max(r.meta_g) as meta_g
      from public.registros_refeicao r
     where r.paciente_id = p_paciente and r.dia between p_inicio and p_fim
     group by r.dia
  ), treinos as (
    select r.dia, r.resultado from public.registros_treino r
     where r.paciente_id = p_paciente and r.dia between p_inicio and p_fim
  )
  select jsonb_build_object(
    'proteina', (select jsonb_build_object('media_g', round(avg(total_g)), 'dias_registrados', count(*),
      'dias_com_meta', count(meta_g), 'dias_na_meta', count(*) filter (where total_g >= meta_g),
      'dias', coalesce(jsonb_agg(to_jsonb(refeicoes) order by dia), '[]')) from refeicoes),
    'treinos', (select jsonb_build_object('feitos', count(*) filter (where resultado = 'feito'),
      'parciais', count(*) filter (where resultado = 'parcial'),
      'nao_feitos', count(*) filter (where resultado = 'nao_feito'),
      'dias', coalesce(jsonb_agg(to_jsonb(treinos) order by dia), '[]')) from treinos)
  );
$$;

create function public.relatorio_diario(p_paciente uuid, p_dia date) returns jsonb
language plpgsql security definer
set search_path = public, extensions, pg_temp
as $$
declare v_base jsonb;
begin
  if p_dia is null or not isfinite(p_dia) or p_dia > (now() at time zone 'America/Sao_Paulo')::date then
    raise exception 'selecione uma data válida';
  end if;
  v_base := public.resumo_diario(p_paciente, p_dia);
  return v_base || jsonb_build_object(
    'paciente', (select nome from public.perfis where id = p_paciente),
    'habitos', case when public.pode_ver_habitos(p_paciente)
    then public.habitos_do_periodo(p_paciente, p_dia, p_dia) end);
end;
$$;

create function public.relatorio_mensal(p_paciente uuid, p_mes date) returns jsonb
language plpgsql security definer
set search_path = public, extensions, pg_temp
as $$
declare
  v_hoje date := (now() at time zone 'America/Sao_Paulo')::date;
  v_inicio date;
  v_fim date;
  v_base jsonb;
begin
  if p_mes is null or not isfinite(p_mes) then
    raise exception 'selecione um mês válido';
  end if;
  v_inicio := date_trunc('month', p_mes)::date;
  if v_inicio > v_hoje then raise exception 'selecione um mês válido'; end if;
  v_fim := least(v_hoje, (v_inicio + interval '1 month - 1 day')::date);
  v_base := public.resumo_mensal(p_paciente, v_inicio);
  return v_base || jsonb_build_object('inicio', v_inicio, 'fim', v_fim,
    'paciente', (select nome from public.perfis where id = p_paciente),
    'habitos', case when public.pode_ver_habitos(p_paciente)
      then public.habitos_do_periodo(p_paciente, v_inicio, v_fim) end);
end;
$$;

alter function public.painel_ficha(uuid) rename to painel_ficha_base;
revoke execute on function public.painel_ficha_base(uuid) from public, anon, authenticated;

create function public.painel_ficha(p_paciente uuid) returns jsonb
language plpgsql security definer
set search_path = public, extensions, pg_temp
as $$
declare
  v_hoje date := (now() at time zone 'America/Sao_Paulo')::date;
  v_base jsonb;
begin
  v_base := public.painel_ficha_base(p_paciente);
  return v_base || jsonb_build_object('habitos',
    case when (v_base->>'premium')::boolean and public.pode_ver_habitos(p_paciente)
      then public.habitos_do_periodo(p_paciente, v_hoje - 27, v_hoje) end);
end;
$$;

revoke execute on function public.pode_ver_habitos(uuid),
  public.habitos_do_periodo(uuid, date, date) from public, anon, authenticated;
revoke execute on function public.autorizar_habitos_medico(uuid, boolean),
  public.habitos_medicos_autorizados(), public.relatorio_diario(uuid, date),
  public.relatorio_mensal(uuid, date), public.painel_ficha(uuid) from public, anon;
grant execute on function public.autorizar_habitos_medico(uuid, boolean),
  public.habitos_medicos_autorizados(), public.relatorio_diario(uuid, date),
  public.relatorio_mensal(uuid, date), public.painel_ficha(uuid) to authenticated;
