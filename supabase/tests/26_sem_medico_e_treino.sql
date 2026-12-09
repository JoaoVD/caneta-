begin;

-- O Caneta+ é um acompanhante pessoal: sem médico e sem treino no banco.

-- Nada de médico, alerta ou treino sobrou.
do $$
begin
  assert to_regclass('public.medicos') is null, 'medicos ainda existe';
  assert to_regclass('public.vinculos') is null, 'vinculos ainda existe';
  assert to_regclass('public.alertas') is null, 'alertas ainda existe';
  assert to_regclass('public.alertas_vistos') is null, 'alertas_vistos ainda existe';
  assert to_regclass('public.acessos_medico') is null, 'acessos_medico ainda existe';
  assert to_regclass('public.resumos_alertas_enviados') is null, 'resumos_alertas_enviados ainda existe';
  assert to_regclass('public.registros_treino') is null, 'registros_treino ainda existe';
  assert to_regclass('public.exercicios') is null, 'exercicios ainda existe';
  assert not exists (
    select 1 from pg_proc
     where pronamespace = 'public'::regnamespace
       and prosrc ~* 'medico|vincul|alerta|treino|exercic'
  ), 'função ainda fala de médico, alerta ou treino';
  assert not exists (
    select 1 from information_schema.columns
     where table_schema = 'public' and column_name ~* 'medico|treino'
  ), 'coluna de médico ou treino sobrou';
  assert not exists (select 1 from pg_enum where enumlabel in ('medico', 'compartilhar_medico')),
    'valor de enum de médico sobrou';
  assert not exists (select 1 from public.parametros where chave like 'alerta\_%'),
    'parâmetro de alerta ao médico sobrou';
  assert not exists (select 1 from public.artigos where codigo = 'rotina-treino'), 'artigo de treino sobrou';
end $$;

-- Quem se cadastra pedindo papel de médico vira paciente.
select tests.criar_usuario('ffffffff-0000-0000-0000-000000000009', 'quer-ser-medico@teste.com', 'medico');
do $$
begin
  assert (select papel from public.perfis where id = 'ffffffff-0000-0000-0000-000000000009') = 'paciente';
end $$;

select tests.criar_usuario('ffffffff-0000-0000-0000-000000000001', 'alimentacao@teste.com');
insert into public.pacientes (id, data_nascimento, sexo, altura_cm)
values ('ffffffff-0000-0000-0000-000000000001', '1985-05-03', 'feminino', 165);
select tests.criar_usuario('ffffffff-0000-0000-0000-000000000002', 'outra@teste.com');
insert into public.pacientes (id, data_nascimento, sexo, altura_cm)
values ('ffffffff-0000-0000-0000-000000000002', '1985-05-03', 'feminino', 165);

select tests.como('ffffffff-0000-0000-0000-000000000001');
set local role authenticated;
insert into public.preferencias (paciente_id, padrao_alimentar, orcamento, refeicoes_por_dia)
values (auth.uid(), 'vegetariano', 'economico', 4);
select public.iniciar_teste_gratis();

do $$
declare
  rotina jsonb := public.rotina_semanal((now() at time zone 'America/Sao_Paulo')::date - 1);
  dados jsonb := public.baixar_meus_dados();
  mes jsonb := public.relatorio_mensal(auth.uid(), (now() at time zone 'America/Sao_Paulo')::date);
begin
  -- rotina só de alimentação
  assert rotina->'preferencias'->>'padrao_alimentar' = 'vegetariano';
  assert not (rotina ? 'treinos') and not (rotina ? 'registros_treino');
  assert not (rotina->'preferencias' ? 'local_treino');
  -- backup pessoal sem treino, vínculo, alerta ou acesso de médico
  assert not (dados ? 'treinos') and not (dados ? 'vinculos')
     and not (dados ? 'alertas') and not (dados ? 'acessos_medico');
  -- relatório próprio traz os hábitos, sem treino
  assert mes->'habitos' ? 'proteina' and not (mes->'habitos' ? 'treinos');
end $$;

-- Sinal de alarme registrado: nenhum alerta sai para terceiros, o registro fica.
insert into public.sintomas (paciente_id, dia, nausea, alarmes)
select auth.uid(), (now() at time zone 'America/Sao_Paulo')::date, 1, array[codigo]
  from public.sinais_alarme limit 1;

-- Relatório de outra pessoa nunca.
do $$
begin
  perform public.relatorio_mensal('ffffffff-0000-0000-0000-000000000002',
    (now() at time zone 'America/Sao_Paulo')::date);
  raise exception 'leu relatório de outra pessoa';
exception when others then
  assert sqlerrm = 'relatório não encontrado', sqlerrm;
end $$;

rollback;
