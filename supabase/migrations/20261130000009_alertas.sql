create type public.tipo_alerta as enum (
  'aplicacao_atrasada', 'sintoma_persistente', 'sinal_alarme',
  'perda_peso_rapida', 'sem_registros', 'tratamento_encerrado'
);

-- referencia é o dia a que o alerta se refere: evita duplicata do mesmo alerta.
create table public.alertas (
  id uuid primary key default gen_random_uuid(),
  paciente_id uuid not null references public.pacientes (id) on delete cascade,
  tipo public.tipo_alerta not null,
  referencia date not null,
  detalhe jsonb not null default '{}',
  criado_em timestamptz not null default now(),
  unique (paciente_id, tipo, referencia)
);

create table public.alertas_vistos (
  alerta_id uuid not null references public.alertas (id) on delete cascade,
  medico_id uuid not null references public.medicos (id) on delete cascade,
  visto_em timestamptz not null default now(),
  primary key (alerta_id, medico_id)
);

alter table public.alertas enable row level security;
alter table public.alertas_vistos enable row level security;

-- Escrita só por funções security definer: sem policies de escrita e sem grant.
revoke all on public.alertas, public.alertas_vistos from anon;
revoke insert, update, delete, truncate on public.alertas, public.alertas_vistos from authenticated;

-- O paciente não vê a lista de alertas: o app já orienta na hora.
create policy alertas_select_medico on public.alertas
  for select to authenticated using (public.medico_ve_paciente(paciente_id));
create policy alertas_vistos_select_proprio on public.alertas_vistos
  for select to authenticated using (medico_id = auth.uid());

insert into public.parametros (chave, valor, unidade, descricao, status) values
  ('alerta_atraso_dias', 2, 'dias', 'Dias de atraso da aplicação para alertar', 'rascunho'),
  ('alerta_sintoma_intensidade', 2, 'escala', 'Intensidade mínima de sintoma persistente', 'rascunho'),
  ('alerta_sintoma_dias', 3, 'dias', 'Dias seguidos de sintoma para alertar', 'rascunho'),
  ('alerta_perda_peso_pct_semana', 1.5, '%/semana', 'Perda de peso semanal acima da qual alertar', 'rascunho'),
  ('alerta_sem_registro_dias', 14, 'dias', 'Dias sem nenhum registro para alertar', 'rascunho');

create function public.parametro(p_chave text) returns numeric
language plpgsql stable security definer
set search_path = public, extensions, pg_temp
as $$
declare
  v numeric;
begin
  select valor into v from public.parametros where chave = p_chave;
  if not found then
    raise exception 'parâmetro não encontrado';
  end if;
  return v;
end $$;

revoke execute on function public.parametro(text) from public, anon;
grant execute on function public.parametro(text) to authenticated;

-- Última data/hora prevista <= p_agora, no fuso de São Paulo; null se anterior ao início.
-- Stable (não immutable): depende do banco de fusos.
create function public.ultima_aplicacao_prevista(p_tratamento public.tratamentos, p_agora timestamptz)
returns timestamptz
language plpgsql stable
set search_path = public, extensions, pg_temp
as $$
declare
  v_agora_local timestamp := p_agora at time zone 'America/Sao_Paulo';
  v_hoje date := v_agora_local::date;
  v_dia date;
begin
  if p_tratamento.frequencia = 'semanal' then
    v_dia := v_hoje - ((extract(dow from v_hoje)::int - p_tratamento.dia_semana + 7) % 7);
    if v_dia + p_tratamento.horario > v_agora_local then
      v_dia := v_dia - 7;
    end if;
  else
    v_dia := v_hoje;
    if v_dia + p_tratamento.horario > v_agora_local then
      v_dia := v_dia - 1;
    end if;
  end if;
  if v_dia < p_tratamento.inicio then
    return null;
  end if;
  return (v_dia + p_tratamento.horario) at time zone 'America/Sao_Paulo';
end $$;

create function public.gerar_alertas(p_agora timestamptz default now()) returns integer
language plpgsql security definer
set search_path = public, extensions, pg_temp
as $$
declare
  v_hoje date := (p_agora at time zone 'America/Sao_Paulo')::date;
  v_atraso numeric := public.parametro('alerta_atraso_dias');
  v_limite_atraso timestamptz;
  v_intensidade int := public.parametro('alerta_sintoma_intensidade')::int;
  v_dias_sintoma int := public.parametro('alerta_sintoma_dias')::int;
  v_perda numeric := public.parametro('alerta_perda_peso_pct_semana');
  v_sem_registro numeric := public.parametro('alerta_sem_registro_dias');
  v_total integer := 0;
  v_n integer;
begin
  -- aplicação atrasada: a prevista mais recente que já passou há pelo menos v_atraso dias
  v_limite_atraso := p_agora - v_atraso * interval '1 day';
  insert into public.alertas (paciente_id, tipo, referencia)
  select t.paciente_id, 'aplicacao_atrasada',
         (t.prevista at time zone 'America/Sao_Paulo')::date
    from (select x.paciente_id, public.ultima_aplicacao_prevista(x, v_limite_atraso) as prevista
            from public.tratamentos x where x.encerrado_em is null) t
   where t.prevista is not null
     and not exists (
       select 1 from public.aplicacoes a
        where a.paciente_id = t.paciente_id
          and a.aplicada_em >= t.prevista - interval '1 day'
          and a.aplicada_em <= p_agora)
  on conflict do nothing;
  get diagnostics v_n = row_count;
  v_total := v_total + v_n;

  -- sintoma persistente: todos os dias da janela com intensidade mínima
  insert into public.alertas (paciente_id, tipo, referencia, detalhe)
  select q.paciente_id, 'sintoma_persistente', v_hoje,
         jsonb_build_object('sintomas', to_jsonb(q.colunas))
    from (
      select t.paciente_id, array_agg(c.nome order by c.ordem) as colunas
        from public.tratamentos t
        cross join unnest(array['nausea','vomito','intestino_preso','azia',
                                'cansaco','tontura','falta_apetite','diarreia'])
             with ordinality as c(nome, ordem)
       where t.encerrado_em is null
         and (select count(*) from public.sintomas s
               where s.paciente_id = t.paciente_id
                 and s.dia between v_hoje - (v_dias_sintoma - 1) and v_hoje
                 and coalesce((to_jsonb(s) ->> c.nome)::int, 0) >= v_intensidade
             ) = v_dias_sintoma
       group by t.paciente_id
    ) q
  on conflict do nothing;
  get diagnostics v_n = row_count;
  v_total := v_total + v_n;

  -- perda de peso rápida
  insert into public.alertas (paciente_id, tipo, referencia, detalhe)
  select t.paciente_id, 'perda_peso_rapida', p2.medido_em,
         jsonb_build_object('pct_semana',
           round((p1.peso_kg - p2.peso_kg) / p1.peso_kg * 100 * 7 / (p2.medido_em - p1.medido_em), 2))
    from public.tratamentos t
    cross join lateral (
      select medido_em, peso_kg from public.pesos
       where paciente_id = t.paciente_id and medido_em <= v_hoje
       order by medido_em desc, id limit 1) p2
    cross join lateral (
      select medido_em, peso_kg from public.pesos
       where paciente_id = t.paciente_id
         and p2.medido_em - medido_em between 5 and 10
       order by medido_em desc, id limit 1) p1
   where t.encerrado_em is null
     and (p1.peso_kg - p2.peso_kg) / p1.peso_kg * 100 * 7 / (p2.medido_em - p1.medido_em) > v_perda
  on conflict do nothing;
  get diagnostics v_n = row_count;
  v_total := v_total + v_n;

  -- sem registros
  insert into public.alertas (paciente_id, tipo, referencia)
  select u.paciente_id, 'sem_registros', u.ultimo
    from (
      select t.paciente_id,
             greatest(
               (select max((a.aplicada_em at time zone 'America/Sao_Paulo')::date)
                  from public.aplicacoes a where a.paciente_id = t.paciente_id),
               (select max(s.dia) from public.sintomas s where s.paciente_id = t.paciente_id),
               (select max(p.medido_em) from public.pesos p where p.paciente_id = t.paciente_id),
               (select max((g.registrado_em at time zone 'America/Sao_Paulo')::date)
                  from public.agua g where g.paciente_id = t.paciente_id),
               t.inicio
             ) as ultimo
        from public.tratamentos t
       where t.encerrado_em is null
    ) u
   where v_hoje - u.ultimo >= v_sem_registro
  on conflict do nothing;
  get diagnostics v_n = row_count;
  v_total := v_total + v_n;

  return v_total;
end $$;

revoke execute on function public.gerar_alertas(timestamptz) from public, anon, authenticated;
grant execute on function public.gerar_alertas(timestamptz) to service_role;

revoke execute on function public.ultima_aplicacao_prevista(public.tratamentos, timestamptz)
  from public, anon;

-- Gatilhos imediatos: security definer porque o cliente não escreve em alertas.
create function public.alertar_sinal_alarme() returns trigger
language plpgsql security definer
set search_path = public, extensions, pg_temp
as $$
declare
  v_antigo text[];
  v_novo text[];
  v_id uuid;
begin
  if cardinality(new.alarmes) = 0 then
    return null;
  end if;

  select a.id, array(select distinct c from jsonb_array_elements_text(a.detalhe -> 'alarmes') c order by c)
    into v_id, v_antigo
    from public.alertas a
   where a.paciente_id = new.paciente_id and a.tipo = 'sinal_alarme' and a.referencia = new.dia;

  v_novo := array(select distinct c from unnest(coalesce(v_antigo, '{}') || new.alarmes) c order by c);

  insert into public.alertas (paciente_id, tipo, referencia, detalhe)
  values (new.paciente_id, 'sinal_alarme', new.dia, jsonb_build_object('alarmes', to_jsonb(v_novo)))
  on conflict (paciente_id, tipo, referencia)
  do update set detalhe = excluded.detalhe;

  -- novo sinal no mesmo dia: o médico precisa ver o alerta de novo
  if v_id is not null and cardinality(v_novo) > cardinality(v_antigo) then
    delete from public.alertas_vistos where alerta_id = v_id;
  end if;
  return null;
end $$;

create trigger sintomas_alertar_alarme
  after insert or update of alarmes on public.sintomas
  for each row execute function public.alertar_sinal_alarme();

create function public.alertar_tratamento_encerrado() returns trigger
language plpgsql security definer
set search_path = public, extensions, pg_temp
as $$
begin
  if old.encerrado_em is null and new.encerrado_em is not null then
    insert into public.alertas (paciente_id, tipo, referencia)
    values (new.paciente_id, 'tratamento_encerrado', new.encerrado_em)
    on conflict do nothing;
  end if;
  return null;
end $$;

create trigger tratamentos_alertar_encerrado
  after update of encerrado_em on public.tratamentos
  for each row execute function public.alertar_tratamento_encerrado();

revoke execute on function public.alertar_sinal_alarme(), public.alertar_tratamento_encerrado()
  from public, anon, authenticated;

create function public.marcar_alerta_visto(p_alerta uuid) returns void
language plpgsql security definer
set search_path = public, extensions, pg_temp
as $$
declare
  v_paciente uuid;
begin
  select paciente_id into v_paciente from public.alertas where id = p_alerta;
  if v_paciente is null or not public.medico_ve_paciente(v_paciente) then
    raise exception 'alerta não encontrado';
  end if;
  insert into public.alertas_vistos (alerta_id, medico_id)
  values (p_alerta, auth.uid())
  on conflict do nothing;
end $$;

revoke execute on function public.marcar_alerta_visto(uuid) from public, anon;
grant execute on function public.marcar_alerta_visto(uuid) to authenticated;
