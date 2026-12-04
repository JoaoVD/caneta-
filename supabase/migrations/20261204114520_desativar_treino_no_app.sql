-- Novos cadastros gravam somente as preferências alimentares.
alter table public.preferencias
  alter column local_treino drop not null,
  alter column nivel_treino drop not null,
  alter column dias_treino drop not null,
  alter column duracao_treino drop not null;

-- Clientes antigos ainda recebem os campos vazios. O histórico continua
-- disponível no backup pessoal, inclusive registros enviados por uma fila antiga.
revoke execute on function public.montar_treinos(date, public.preferencias)
  from public, anon, authenticated;

create or replace function public.rotina_semanal(p_dia date) returns jsonb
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
  v_refeicoes jsonb;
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
  return jsonb_build_object(
    'premium', true, 'premium_ate', (select max(valida_ate) from public.assinaturas
      where paciente_id = v_uid and status in ('ativa', 'tolerancia') and valida_ate > now()),
    'preferencias', to_jsonb(v_preferencias) - 'paciente_id',
    'meta_proteina', v_meta, 'cardapio', public.montar_cardapio(v_inicio, v_preferencias, v_meta),
    'registros_refeicao', v_refeicoes,
    'treinos', '[]'::jsonb, 'registros_treino', '[]'::jsonb,
    'aderencia_treino', null, 'sugerir_progressao', false
  );
end;
$$;

create or replace function public.habitos_do_periodo(p_paciente uuid, p_inicio date, p_fim date) returns jsonb
language sql stable
set search_path = public, extensions, pg_temp
as $$
  with refeicoes as (
    select r.dia, sum(r.proteina_g)::integer as total_g, max(r.meta_g) as meta_g
      from public.registros_refeicao r
     where r.paciente_id = p_paciente and r.dia between p_inicio and p_fim
     group by r.dia
  )
  select jsonb_build_object(
    'proteina', (select jsonb_build_object('media_g', round(avg(total_g)), 'dias_registrados', count(*),
      'dias_com_meta', count(meta_g), 'dias_na_meta', count(*) filter (where total_g >= meta_g),
      'dias', coalesce(jsonb_agg(to_jsonb(refeicoes) order by dia), '[]')) from refeicoes),
    'treinos', jsonb_build_object('feitos', 0, 'parciais', 0, 'nao_feitos', 0, 'dias', '[]'::jsonb)
  );
$$;
