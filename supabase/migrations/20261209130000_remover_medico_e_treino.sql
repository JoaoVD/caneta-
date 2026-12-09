-- Caneta+ vira acompanhante pessoal (design revisado em 09/12/2026):
-- sai tudo o que era do médico (vínculos, painel, alertas, acessos) e do treino.
-- O app ainda não foi lançado, então os dados dessas tabelas são de teste e
-- são apagados junto.

-- 1. Funções que continuam, reescritas sem médico e sem treino -------------

-- Cadastro: todo usuário novo é paciente. Admin continua sendo definido à mão.
create or replace function public.ao_criar_usuario() returns trigger
language plpgsql security definer
set search_path = public, extensions, pg_temp
as $$
begin
  insert into public.perfis (id, papel, nome)
  values (
    new.id,
    'paciente',
    coalesce(
      new.raw_user_meta_data ->> 'nome',
      new.raw_user_meta_data ->> 'full_name',
      new.raw_user_meta_data ->> 'name',
      ''
    )
  );
  return new;
end $$;

-- Premium: só a própria pessoa consulta o próprio direito.
create or replace function public.e_premium(p_paciente uuid) returns boolean
language sql stable security definer
set search_path = public, extensions, pg_temp
as $$
  select coalesce(p_paciente = auth.uid(), false)
     and exists (
       select 1 from public.assinaturas a
        where a.paciente_id = p_paciente
          and a.status in ('ativa', 'tolerancia')
          and a.valida_ate > now()
     )
$$;

-- Relatórios: só da própria pessoa, no premium. Sem registro de acesso de terceiros.
drop function public.autorizar_relatorio(uuid, public.recurso_acesso);
create function public.autorizar_relatorio(p_paciente uuid) returns void
language plpgsql security definer
set search_path = public, extensions, pg_temp
as $$
begin
  if p_paciente is null or p_paciente is distinct from auth.uid() then
    raise exception 'relatório não encontrado';
  end if;
  if not public.e_premium(p_paciente) then
    raise exception 'relatório disponível no plano premium';
  end if;
end $$;
revoke execute on function public.autorizar_relatorio(uuid) from public, anon, authenticated;

create or replace function public.resumo_diario(p_paciente uuid, p_dia date) returns jsonb
language plpgsql security definer
set search_path = public, extensions, pg_temp
as $$
declare
  v_sintomas jsonb;
begin
  perform public.autorizar_relatorio(p_paciente);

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

create or replace function public.resumo_mensal(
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
  perform public.autorizar_relatorio(p_paciente);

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

-- Hábitos do período: só proteína (o treino saiu do app).
create or replace function public.habitos_do_periodo(p_paciente uuid, p_inicio date, p_fim date)
returns jsonb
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
      'dias', coalesce(jsonb_agg(to_jsonb(refeicoes) order by dia), '[]')) from refeicoes)
  );
$$;

-- Relatórios da própria pessoa: os hábitos entram sempre (o premium já foi conferido).
create or replace function public.relatorio_diario(p_paciente uuid, p_dia date) returns jsonb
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
    'habitos', public.habitos_do_periodo(p_paciente, p_dia, p_dia));
end;
$$;

create or replace function public.relatorio_mensal(p_paciente uuid, p_mes date) returns jsonb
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
    'habitos', public.habitos_do_periodo(p_paciente, v_inicio, v_fim));
end;
$$;

-- Rotina da semana: só alimentação.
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
    'registros_refeicao', v_refeicoes
  );
end;
$$;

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

  -- Consentimentos ficam retidos (sem dono), mas revogados.
  update public.consentimentos
     set revogado_em = now()
   where usuario_id = v_uid and revogado_em is null;

  -- A cascata leva tratamentos, preferências e registros; assinaturas ficam com dono nulo.
  delete from public.pacientes where id = v_uid;
  delete from public.perfis where id = v_uid;

  insert into public.exclusoes_pendentes (usuario_id) values (v_uid)
  on conflict do nothing;
end $$;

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
      'consentimentos', coalesce((select jsonb_agg(to_jsonb(c) - 'titular_hash' order by c.aceito_em, c.id)
                                    from public.consentimentos c where c.usuario_id = v_uid), '[]'::jsonb),
      'assinaturas', coalesce((select jsonb_agg(to_jsonb(s) - 'titular_hash' order by s.valida_ate, s.id)
                                 from public.assinaturas s where s.paciente_id = v_uid), '[]'::jsonb)
    );
  end if;

  return v_saida || jsonb_build_object('gerado_em', now());
end $$;

create or replace function public.baixar_meus_dados() returns jsonb
language sql stable security definer
set search_path = public, extensions, pg_temp
as $$
  select public.exportar_meus_dados() || jsonb_build_object(
    'email', (select email from auth.users where id = (select auth.uid())),
    'refeicoes', (select coalesce(jsonb_agg(to_jsonb(r) order by dia, momento), '[]')
      from public.registros_refeicao r where paciente_id = (select auth.uid()))
  )
$$;

-- Catálogo do admin: sem exercícios.
create or replace function public.admin_catalogo(p_tabela text) returns jsonb
language plpgsql stable security definer
set search_path = public, extensions, pg_temp
as $$
declare v_saida jsonb;
begin
  if not public.e_admin() then raise exception 'apenas admin'; end if;
  if p_tabela is null or p_tabela not in ('receitas','artigos','parametros','sinais_alarme') then
    raise exception 'categoria inválida';
  end if;
  execute format(
    'select coalesce(jsonb_agg(to_jsonb(item)), ''[]'') from (select * from public.%I order by 1 limit 1000) item',
    p_tabela) into v_saida;
  return v_saida;
end;
$$;

create or replace function public.admin_publicar_conteudo(
  p_tabela text, p_codigo text, p_publicar boolean
) returns void
language plpgsql security definer
set search_path = public, extensions, pg_temp
as $$
declare
  v_coluna text := case when p_tabela = 'parametros' then 'chave' else 'codigo' end;
  v_mudados integer;
  v_status public.status_conteudo := case when p_publicar then 'revisado' else 'rascunho' end;
begin
  if not public.e_admin() then raise exception 'apenas admin'; end if;
  if p_tabela is null or p_tabela not in ('receitas','artigos','parametros','sinais_alarme')
     or p_publicar is null then raise exception 'categoria inválida'; end if;
  execute format('update public.%I set status = $1 where %I = $2 and status <> $1', p_tabela, v_coluna)
    using v_status, p_codigo;
  get diagnostics v_mudados = row_count;
  if v_mudados > 0 then
    insert into public.revisoes_conteudo (revisor, categoria, codigo, publicado)
      values (auth.uid(), p_tabela, p_codigo, p_publicar);
  end if;
end;
$$;

-- 2. Funções só de médico, alertas e treino: saem --------------------------

do $$
declare r record;
begin
  for r in
    select p.oid::regprocedure as assinatura
      from pg_proc p
     where p.pronamespace = 'public'::regnamespace
       and p.proname = any (array[
         'admin_verificar_medico', 'autorizar_habitos_medico', 'definir_retorno',
         'desvincular_medico', 'gerar_alertas', 'gerar_codigo_medico',
         'habitos_medicos_autorizados', 'marcar_alerta_visto', 'medico_ve_paciente',
         'meus_medicos', 'paciente_ve_medico', 'painel_adesao', 'painel_ficha',
         'painel_ficha_base', 'painel_pacientes', 'pode_ver_habitos',
         'preencher_snapshot_medico', 'preparar_medico', 'proteger_medico',
         'registrar_acesso', 'registrar_resumo_alertas_enviado',
         'resumos_alertas_pendentes', 'vincular_medico',
         'alertar_sinal_alarme', 'alertar_tratamento_encerrado',
         'montar_treinos', 'series_treino_validas'
       ])
  loop
    execute format('drop function %s cascade', r.assinatura);
  end loop;
end $$;

-- 3. Tabelas, colunas e parâmetros ----------------------------------------

drop table public.alertas_vistos;
drop table public.resumos_alertas_enviados;
drop table public.alertas;
drop table public.acessos_medico;
drop table public.vinculos;

delete from public.consentimentos where finalidade = 'compartilhar_medico';
alter table public.consentimentos drop column medico_id;

-- Contas de médico de teste: perfil e dados de médico saem; o login some
-- quando a conta de autenticação for apagada no Supabase.
delete from public.perfis where papel = 'medico';
drop table public.medicos;

drop table public.registros_treino;
drop table public.exercicios;
alter table public.preferencias
  drop column local_treino,
  drop column nivel_treino,
  drop column dias_treino,
  drop column duracao_treino,
  drop column limitacoes;

delete from public.parametros where chave like 'alerta\_%';
delete from public.revisoes_conteudo where categoria = 'exercicios';
delete from public.artigos where codigo = 'rotina-treino';

-- 4. Tipos ----------------------------------------------------------------

drop type public.status_medico;
drop type public.tipo_alerta;
drop type public.recurso_acesso;
drop type public.local_treino;
drop type public.nivel_treino;
drop type public.resultado_treino;

-- Enums sem os valores de médico. Postgres não remove valor de enum:
-- troca-se o tipo, com as funções que o usam na assinatura.
alter type public.finalidade_consentimento rename to finalidade_consentimento_antiga;
create type public.finalidade_consentimento as enum ('uso_app');
alter table public.consentimentos
  alter column finalidade type public.finalidade_consentimento
  using finalidade::text::public.finalidade_consentimento;
drop function public.registrar_consentimento(public.finalidade_consentimento_antiga, text);
create function public.registrar_consentimento(
  p_finalidade public.finalidade_consentimento, p_versao text
) returns uuid
language plpgsql security definer
set search_path = public, extensions, pg_temp
as $$
declare
  v_id uuid;
begin
  if auth.uid() is null then
    raise exception 'não autenticado';
  end if;
  if nullif(btrim(p_versao), '') is null then
    raise exception 'versão do consentimento obrigatória';
  end if;
  insert into public.consentimentos (usuario_id, finalidade, versao_texto)
  values (auth.uid(), p_finalidade, p_versao)
  returning id into v_id;
  return v_id;
end $$;
revoke execute on function public.registrar_consentimento(public.finalidade_consentimento, text)
  from public, anon;
grant execute on function public.registrar_consentimento(public.finalidade_consentimento, text)
  to authenticated;
drop type public.finalidade_consentimento_antiga;

alter type public.papel rename to papel_antigo;
create type public.papel as enum ('paciente', 'admin');
alter table public.perfis
  alter column papel type public.papel using papel::text::public.papel;
drop function public.papel_atual();
create function public.papel_atual() returns public.papel
language sql stable security definer
set search_path = public, extensions, pg_temp
as $$ select papel from public.perfis where id = auth.uid() $$;
drop type public.papel_antigo;
