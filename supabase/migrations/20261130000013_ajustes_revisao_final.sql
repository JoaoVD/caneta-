-- Ajustes da revisão final: exclusão de médico, exportação, snapshot de acessos,
-- resumo_mensal com relógio injetável e endurecimento de hash_titular.

-- ===== hash_titular: só o sistema e service_role (pseudonimização, não anonimização) =====
revoke execute on function public.hash_titular(uuid) from public, anon, authenticated;
grant execute on function public.hash_titular(uuid) to service_role;

-- titular_hash sempre calculado pelo banco, ignorando valor enviado
create or replace function public.preencher_titular_hash_consentimento() returns trigger
language plpgsql security definer
set search_path = public, extensions, pg_temp
as $$
begin
  new.titular_hash := public.hash_titular(new.usuario_id);
  return new;
end $$;

create or replace function public.preencher_titular_hash_assinatura() returns trigger
language plpgsql security definer
set search_path = public, extensions, pg_temp
as $$
begin
  new.titular_hash := public.hash_titular(new.paciente_id);
  return new;
end $$;

revoke execute on function
  public.preencher_titular_hash_consentimento(), public.preencher_titular_hash_assinatura()
  from public, anon, authenticated;

-- ===== vínculos sobrevivem à exclusão do médico (histórico, sem dado de saúde) =====
alter table public.vinculos drop constraint vinculos_medico_id_fkey;
alter table public.vinculos alter column medico_id drop not null;
alter table public.vinculos
  add constraint vinculos_medico_id_fkey
  foreign key (medico_id) references public.medicos (id) on delete set null;

-- ===== acessos_medico: snapshot do médico (sobrevive à exclusão da conta dele) =====
alter table public.acessos_medico
  add column medico_hash text,
  add column medico_nome text,
  add column medico_crm text,
  add column medico_uf text;

update public.acessos_medico x
   set medico_hash = public.hash_titular(x.medico_id),
       medico_nome = p.nome,
       medico_crm = m.crm,
       medico_uf = m.uf
  from public.medicos m
  join public.perfis p on p.id = m.id
 where m.id = x.medico_id;

create function public.preencher_snapshot_medico() returns trigger
language plpgsql security definer
set search_path = public, extensions, pg_temp
as $$
begin
  new.medico_hash := public.hash_titular(new.medico_id);
  select p.nome, m.crm, m.uf
    into new.medico_nome, new.medico_crm, new.medico_uf
    from public.medicos m
    join public.perfis p on p.id = m.id
   where m.id = new.medico_id;
  if not found then
    new.medico_nome := null;
    new.medico_crm := null;
    new.medico_uf := null;
  end if;
  return new;
end $$;

revoke execute on function public.preencher_snapshot_medico() from public, anon, authenticated;

create trigger acessos_medico_snapshot before insert on public.acessos_medico
  for each row execute function public.preencher_snapshot_medico();

-- ===== excluir_minha_conta: médico revoga consentimentos e mantém vínculos inativos =====
create or replace function public.excluir_minha_conta(p_confirmacao text) returns void
language plpgsql security definer
set search_path = public, extensions, pg_temp
as $$
declare
  v_uid uuid := auth.uid();
begin
  if v_uid is null then
    raise exception 'faça login para excluir sua conta';
  end if;
  if p_confirmacao is distinct from 'EXCLUIR' then
    raise exception 'digite EXCLUIR para confirmar';
  end if;
  if public.e_admin() then
    raise exception 'conta de administrador não pode ser excluída por aqui';
  end if;

  -- Consentimentos próprios ficam retidos (sem dono), mas revogados.
  update public.consentimentos
     set revogado_em = now()
   where usuario_id = v_uid and revogado_em is null;

  -- Médico: pacientes deixam de compartilhar com ele; os vínculos ficam como
  -- histórico inativo (medico_id vira nulo na exclusão do médico).
  update public.consentimentos
     set revogado_em = now()
   where medico_id = v_uid and finalidade = 'compartilhar_medico' and revogado_em is null;
  update public.vinculos
     set ativo = false, revogado_em = coalesce(revogado_em, now())
   where medico_id = v_uid and ativo;

  -- Paciente: a cascata leva tratamentos, preferências, registros, vínculos e alertas;
  -- assinaturas e acessos_medico ficam com dono nulo.
  delete from public.pacientes where id = v_uid;
  delete from public.medicos where id = v_uid;
  delete from public.perfis where id = v_uid;

  insert into public.exclusoes_pendentes (usuario_id) values (v_uid)
  on conflict do nothing;
end $$;

-- ===== resumo_mensal: relógio injetável; o mês em curso só conta até hoje =====
drop function public.resumo_mensal(uuid, date);

create function public.resumo_mensal(
  p_paciente uuid, p_mes date, p_agora timestamptz default now()
) returns jsonb
language plpgsql security definer
set search_path = public, extensions, pg_temp
as $$
declare
  v_ini date := date_trunc('month', p_mes)::date;
  v_fim date := (date_trunc('month', p_mes) + interval '1 month - 1 day')::date;
  -- fim efetivo: o mês ainda em curso só conta até hoje (data local)
  v_fim_ef date := least((date_trunc('month', p_mes) + interval '1 month - 1 day')::date,
                         (p_agora at time zone 'America/Sao_Paulo')::date);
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
  if p_mes is null then
    raise exception 'informe o mês';
  end if;
  perform public.autorizar_relatorio(p_paciente, 'relatorio_mensal');

  select coalesce(sum(
           case when t.frequencia = 'diaria'
                then (least(coalesce(t.encerrado_em, v_fim_ef), v_fim_ef) - greatest(t.inicio, v_ini) + 1)
                else (select count(*) from generate_series(
                        greatest(t.inicio, v_ini)::timestamp,
                        least(coalesce(t.encerrado_em, v_fim_ef), v_fim_ef)::timestamp, interval '1 day') d
                       where extract(dow from d) = t.dia_semana)
           end), 0)
    into v_previstas
    from public.tratamentos t
   where t.paciente_id = p_paciente
     and t.inicio <= v_fim_ef
     and (t.encerrado_em is null or t.encerrado_em >= v_ini)
     and greatest(t.inicio, v_ini) <= least(coalesce(t.encerrado_em, v_fim_ef), v_fim_ef);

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
                 and (g.registrado_em at time zone 'America/Sao_Paulo')::date between v_ini and v_fim_ef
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
      'dias_no_mes', greatest(v_fim_ef - v_ini + 1, 0)),
    'observacoes', v_obs);
end $$;

revoke execute on function public.resumo_mensal(uuid, date, timestamptz) from public, anon;
grant execute on function public.resumo_mensal(uuid, date, timestamptz) to authenticated;

-- ===== exportar_meus_dados: acessos com nome do snapshot; médico só com vínculos ativos =====
create or replace function public.exportar_meus_dados() returns jsonb
language plpgsql stable security definer
set search_path = public, extensions, pg_temp
as $$
declare
  v_uid uuid := auth.uid();
  v_perfil public.perfis;
  v_saida jsonb;
begin
  if v_uid is null then
    raise exception 'faça login para exportar seus dados';
  end if;

  select * into v_perfil from public.perfis where id = v_uid;
  if v_perfil.id is null then
    raise exception 'perfil não encontrado';
  end if;

  v_saida := jsonb_build_object('perfil', to_jsonb(v_perfil));

  if v_perfil.papel = 'paciente' then
    v_saida := v_saida || jsonb_build_object(
      'paciente', (select to_jsonb(p) from public.pacientes p where p.id = v_uid),
      'tratamentos', coalesce((select jsonb_agg(to_jsonb(t) order by t.inicio, t.criado_em, t.id)
                                 from public.tratamentos t where t.paciente_id = v_uid), '[]'::jsonb),
      'preferencias', (select to_jsonb(f) from public.preferencias f where f.paciente_id = v_uid),
      'aplicacoes', coalesce((select jsonb_agg(to_jsonb(a) order by a.aplicada_em, a.id)
                                from public.aplicacoes a where a.paciente_id = v_uid), '[]'::jsonb),
      'sintomas', coalesce((select jsonb_agg(to_jsonb(s) order by s.dia, s.id)
                              from public.sintomas s where s.paciente_id = v_uid), '[]'::jsonb),
      'pesos', coalesce((select jsonb_agg(to_jsonb(w) order by w.medido_em, w.id)
                           from public.pesos w where w.paciente_id = v_uid), '[]'::jsonb),
      'agua', coalesce((select jsonb_agg(to_jsonb(g) order by g.registrado_em, g.id)
                          from public.agua g where g.paciente_id = v_uid), '[]'::jsonb),
      'vinculos', coalesce((
        select jsonb_agg(jsonb_build_object(
                 'medico_id', v.medico_id,
                 'nome', mp.nome,
                 'especialidade', m.especialidade,
                 'ativo', v.ativo,
                 'criado_em', v.criado_em,
                 'revogado_em', v.revogado_em,
                 'proximo_retorno', v.proximo_retorno
               ) order by v.criado_em, v.id)
          from public.vinculos v
          left join public.medicos m on m.id = v.medico_id
          left join public.perfis mp on mp.id = v.medico_id
         where v.paciente_id = v_uid), '[]'::jsonb),
      'consentimentos', coalesce((select jsonb_agg(to_jsonb(c) - 'titular_hash' order by c.aceito_em, c.id)
                                    from public.consentimentos c where c.usuario_id = v_uid), '[]'::jsonb),
      'assinaturas', coalesce((select jsonb_agg(to_jsonb(s) - 'titular_hash' order by s.valida_ate, s.id)
                                 from public.assinaturas s where s.paciente_id = v_uid), '[]'::jsonb),
      'alertas', coalesce((
        select jsonb_agg(jsonb_build_object(
                 'id', al.id,
                 'tipo', al.tipo,
                 'referencia', al.referencia,
                 'detalhe', al.detalhe,
                 'criado_em', al.criado_em
               ) order by al.criado_em, al.id)
          from public.alertas al where al.paciente_id = v_uid), '[]'::jsonb),
      'acessos_medico', coalesce((
        select jsonb_agg(jsonb_build_object(
                 'nome', coalesce(mp.nome, x.medico_nome),
                 'recurso', x.recurso,
                 'acessado_em', x.acessado_em
               ) order by x.acessado_em, x.id)
          from public.acessos_medico x
          left join public.perfis mp on mp.id = x.medico_id
         where x.paciente_id = v_uid), '[]'::jsonb)
    );
  elsif v_perfil.papel = 'medico' then
    v_saida := v_saida || jsonb_build_object(
      'medico', (select to_jsonb(m) from public.medicos m where m.id = v_uid),
      'vinculos', coalesce((
        select jsonb_agg(jsonb_build_object(
                 'paciente_id', v.paciente_id,
                 'ativo', v.ativo,
                 'criado_em', v.criado_em,
                 'revogado_em', v.revogado_em,
                 'proximo_retorno', v.proximo_retorno
               ) order by v.criado_em, v.id)
          from public.vinculos v where v.medico_id = v_uid and v.ativo), '[]'::jsonb),
      'consentimentos', coalesce((select jsonb_agg(to_jsonb(c) - 'titular_hash' order by c.aceito_em, c.id)
                                    from public.consentimentos c where c.usuario_id = v_uid), '[]'::jsonb)
    );
  end if;

  return v_saida || jsonb_build_object('gerado_em', now());
end $$;
