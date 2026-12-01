begin;

-- ===== Setup: pacientes A (e1) e B (e2), médicos verificados M (e3) e Q (e4, será rejeitado), admin e5 =====
select tests.criar_usuario('00000000-0000-0000-0000-0000000000e1', 'a@x.com', 'paciente', 'Paula');
select tests.criar_usuario('00000000-0000-0000-0000-0000000000e2', 'b@x.com', 'paciente', 'Pedro');
select tests.criar_usuario('00000000-0000-0000-0000-0000000000e3', 'm@x.com', 'medico', 'Ana Ribeiro');
select tests.criar_usuario('00000000-0000-0000-0000-0000000000e4', 'q@x.com', 'medico', 'Bruno Lima');
select tests.criar_usuario('00000000-0000-0000-0000-0000000000e5', 'adm@x.com', 'paciente', 'Admin');
update perfis set papel = 'admin' where id = '00000000-0000-0000-0000-0000000000e5';

select tests.como('00000000-0000-0000-0000-0000000000e1');
set local role authenticated;
insert into pacientes (id, data_nascimento, sexo, altura_cm) values (auth.uid(), '1990-01-01', 'feminino', 165);
reset role;
select tests.como('00000000-0000-0000-0000-0000000000e2');
set local role authenticated;
insert into pacientes (id, data_nascimento, sexo, altura_cm) values (auth.uid(), '1985-01-01', 'masculino', 175);
reset role;

do $$
declare m uuid; i int := 0;
begin
  for m in select unnest(array['00000000-0000-0000-0000-0000000000e3','00000000-0000-0000-0000-0000000000e4']::uuid[]) loop
    i := i + 1;
    perform set_config('request.jwt.claim.sub', m::text, true);
    set local role authenticated;
    insert into medicos (id, crm, uf, especialidade) values (m, '3000' || i, 'SP', 'Endocrinologia');
    reset role;
  end loop;
end $$;

select tests.como('00000000-0000-0000-0000-0000000000e5');
set local role authenticated;
select admin_verificar_medico(id, true) from medicos;
reset role;

-- A vincula M e Q
select set_config('t.cod_m', (select codigo from medicos where id = '00000000-0000-0000-0000-0000000000e3'), false);
select set_config('t.cod_q', (select codigo from medicos where id = '00000000-0000-0000-0000-0000000000e4'), false);
select tests.como('00000000-0000-0000-0000-0000000000e1');
set local role authenticated;
select vincular_medico(current_setting('t.cod_m'), 'v1');
select vincular_medico(current_setting('t.cod_q'), 'v1');
reset role;



-- Tratamento semanal: quinta (dow 4) às 20h, início em 2026-10-01. 2026-12-10 é quinta.
insert into tratamentos (paciente_id, medicamento, dose_texto, frequencia, dia_semana, horario, inicio)
values ('00000000-0000-0000-0000-0000000000e1', 'Caneta X', '0,25 mg', 'semanal', 4, '20:00', '2026-10-01');

-- constrói um tratamento em memória para testar a função pura
create function tests.trat(p_freq public.frequencia, p_dow smallint, p_hor time, p_inicio date)
returns public.tratamentos language sql as $$
  select row(gen_random_uuid(), '00000000-0000-0000-0000-0000000000e1', 'x', 'y', p_freq, p_dow, p_hor, p_inicio, null, now())::public.tratamentos
$$;

-- ===== parametro() e seeds =====
do $$ begin
  assert public.parametro('alerta_atraso_dias') = 2, 'seed atraso';
  assert public.parametro('alerta_sintoma_intensidade') = 2, 'seed intensidade';
  assert public.parametro('alerta_sintoma_dias') = 3, 'seed dias sintoma';
  assert public.parametro('alerta_perda_peso_pct_semana') = 1.5, 'seed perda de peso';
  assert public.parametro('alerta_sem_registro_dias') = 14, 'seed sem registro';
  assert (select count(*) from parametros where chave like 'alerta\_%' and status = 'rascunho') = 5, 'seeds em rascunho';
end $$;
select tests.espera_erro($q$select public.parametro('nao_existe')$q$, 'parâmetro não encontrado');

-- ===== ultima_aplicacao_prevista =====
do $$
declare s public.tratamentos := tests.trat('semanal', 4::smallint, '20:00', date '2026-10-01');
        d public.tratamentos := tests.trat('diaria', null, '08:00', date '2026-10-01');
begin
  assert public.ultima_aplicacao_prevista(s, timestamptz '2026-12-10 19:00-03') = timestamptz '2026-12-03 20:00-03', 'quinta 19h -> quinta anterior';
  assert public.ultima_aplicacao_prevista(s, timestamptz '2026-12-10 21:00-03') = timestamptz '2026-12-10 20:00-03', 'quinta 21h -> mesmo dia';
  assert public.ultima_aplicacao_prevista(s, timestamptz '2026-12-10 20:00-03') = timestamptz '2026-12-10 20:00-03', 'exatamente no horário conta';
  assert public.ultima_aplicacao_prevista(s, timestamptz '2026-12-12 12:00-03') = timestamptz '2026-12-10 20:00-03', 'sábado -> quinta';
  assert public.ultima_aplicacao_prevista(s, timestamptz '2026-12-11 01:00+00') = timestamptz '2026-12-10 20:00-03', 'dia local, não UTC (quinta 22h em SP)';
  assert public.ultima_aplicacao_prevista(s, timestamptz '2026-12-11 02:00+00') = timestamptz '2026-12-10 20:00-03', 'quinta 23h em SP';
  assert public.ultima_aplicacao_prevista(s, timestamptz '2026-12-10 23:30+00') = timestamptz '2026-12-10 20:00-03', 'quinta 20h30 em SP';
  assert public.ultima_aplicacao_prevista(s, timestamptz '2026-12-10 22:30+00') = timestamptz '2026-12-03 20:00-03', 'quinta 19h30 em SP -> anterior';
  assert public.ultima_aplicacao_prevista(tests.trat('semanal', 4::smallint, '20:00', date '2026-12-10'), timestamptz '2026-12-10 21:00-03') = timestamptz '2026-12-10 20:00-03', 'início no próprio dia';
  assert public.ultima_aplicacao_prevista(tests.trat('semanal', 4::smallint, '20:00', date '2026-12-10'), timestamptz '2026-12-10 19:00-03') is null, 'antes do início -> null';
  assert public.ultima_aplicacao_prevista(tests.trat('semanal', 4::smallint, '20:00', date '2026-12-10'), timestamptz '2026-12-09 12:00-03') is null, 'dia antes do início -> null';
  assert public.ultima_aplicacao_prevista(d, timestamptz '2026-12-10 07:00-03') = timestamptz '2026-12-09 08:00-03', 'diária antes do horário -> ontem';
  assert public.ultima_aplicacao_prevista(d, timestamptz '2026-12-10 09:00-03') = timestamptz '2026-12-10 08:00-03', 'diária depois do horário -> hoje';
  assert public.ultima_aplicacao_prevista(tests.trat('diaria', null, '08:00', date '2026-12-10'), timestamptz '2026-12-10 07:00-03') is null, 'diária antes do início -> null';
  assert public.ultima_aplicacao_prevista(tests.trat('diaria', null, '08:00', date '2026-12-10'), timestamptz '2026-12-10 09:00-03') = timestamptz '2026-12-10 08:00-03', 'diária no dia do início';
end $$;

-- ===== aplicacao_atrasada =====
-- A tomou a dose de quinta 3/12 (a de 10/12 ainda não venceu o prazo nos dois primeiros casos)
insert into aplicacoes (paciente_id, aplicada_em, dose_texto, local)
values ('00000000-0000-0000-0000-0000000000e1', timestamptz '2026-12-03 20:00-03', '0,25 mg', 'abdome_esq');
-- agora = sexta 21h: 1 dia depois da quinta 20h -> não alerta
select gerar_alertas(timestamptz '2026-12-11 21:00-03');
do $$ begin
  assert (select count(*) from alertas where tipo = 'aplicacao_atrasada') = 0, 'atraso de 1 dia não alerta';
end $$;
-- sábado 19h: ainda 2 dias menos 1h -> não alerta
select gerar_alertas(timestamptz '2026-12-12 19:00-03');
do $$ begin
  assert (select count(*) from alertas where tipo = 'aplicacao_atrasada') = 0, 'atraso de 47h não alerta';
end $$;
-- domingo 21h: 3 dias -> alerta
select gerar_alertas(timestamptz '2026-12-13 21:00-03');
do $$ begin
  assert (select count(*) from alertas where tipo = 'aplicacao_atrasada') = 1, 'atraso de 3 dias alerta';
  assert (select referencia from alertas where tipo = 'aplicacao_atrasada') = date '2026-12-10', 'referência = data da prevista';
  assert (select paciente_id from alertas where tipo = 'aplicacao_atrasada') = '00000000-0000-0000-0000-0000000000e1', 'alerta é de A';
end $$;
delete from alertas;
delete from aplicacoes;
-- aplicação feita 1 dia antes da prevista conta
insert into aplicacoes (paciente_id, aplicada_em, dose_texto, local)
values ('00000000-0000-0000-0000-0000000000e1', timestamptz '2026-12-09 20:00-03', '0,25 mg', 'abdome_esq');
select gerar_alertas(timestamptz '2026-12-13 21:00-03');
do $$ begin
  assert (select count(*) from alertas where tipo = 'aplicacao_atrasada') = 0, 'aplicação 1 dia antes da prevista conta';
end $$;
delete from alertas;
delete from aplicacoes;
-- aplicação mais de 1 dia antes da prevista não conta
insert into aplicacoes (paciente_id, aplicada_em, dose_texto, local)
values ('00000000-0000-0000-0000-0000000000e1', timestamptz '2026-12-09 19:00-03', '0,25 mg', 'abdome_esq');
select gerar_alertas(timestamptz '2026-12-13 21:00-03');
do $$ begin
  assert (select count(*) from alertas where tipo = 'aplicacao_atrasada') = 1, 'aplicação anterior demais não conta';
end $$;
delete from alertas;
delete from aplicacoes;
-- aplicação depois da prevista conta
insert into aplicacoes (paciente_id, aplicada_em, dose_texto, local)
values ('00000000-0000-0000-0000-0000000000e1', timestamptz '2026-12-11 10:00-03', '0,25 mg', 'abdome_esq');
select gerar_alertas(timestamptz '2026-12-13 21:00-03');
do $$ begin
  assert (select count(*) from alertas where tipo = 'aplicacao_atrasada') = 0, 'aplicação posterior à prevista conta';
end $$;
delete from alertas;
delete from aplicacoes;

-- diária: sem aplicação há 3 dias alerta; com aplicação ontem não; aplicação futura não conta (paciente B)
insert into tratamentos (paciente_id, medicamento, dose_texto, frequencia, horario, inicio)
values ('00000000-0000-0000-0000-0000000000e2', 'Caneta Y', '1 mg', 'diaria', '08:00', '2026-10-01');
select gerar_alertas(timestamptz '2026-12-13 12:00-03');
do $$ begin
  assert (select count(*) from alertas where tipo = 'aplicacao_atrasada' and paciente_id = '00000000-0000-0000-0000-0000000000e2') = 1, 'diária sem aplicação alerta';
  assert (select referencia from alertas where tipo = 'aplicacao_atrasada' and paciente_id = '00000000-0000-0000-0000-0000000000e2') = date '2026-12-11', 'diária: referência = prevista com 2 dias de atraso';
end $$;
delete from alertas;
insert into aplicacoes (paciente_id, aplicada_em, dose_texto, local) values
  ('00000000-0000-0000-0000-0000000000e2', timestamptz '2026-12-09 10:00-03', '1 mg', 'abdome_esq'),
  ('00000000-0000-0000-0000-0000000000e2', timestamptz '2026-12-14 10:00-03', '1 mg', 'abdome_esq');
select gerar_alertas(timestamptz '2026-12-13 12:00-03');
do $$ begin
  assert (select count(*) from alertas where tipo = 'aplicacao_atrasada' and paciente_id = '00000000-0000-0000-0000-0000000000e2') = 1, 'diária: aplicação de 4 dias atrás e futura não contam';
end $$;
delete from alertas;
delete from aplicacoes where paciente_id = '00000000-0000-0000-0000-0000000000e2';
insert into aplicacoes (paciente_id, aplicada_em, dose_texto, local)
values ('00000000-0000-0000-0000-0000000000e2', timestamptz '2026-12-12 10:00-03', '1 mg', 'abdome_esq');
select gerar_alertas(timestamptz '2026-12-13 12:00-03');
do $$ begin
  assert (select count(*) from alertas where tipo = 'aplicacao_atrasada' and paciente_id = '00000000-0000-0000-0000-0000000000e2') = 0, 'diária com aplicação ontem não alerta';
end $$;
delete from alertas;
delete from aplicacoes where paciente_id = '00000000-0000-0000-0000-0000000000e2';
delete from tratamentos where paciente_id = '00000000-0000-0000-0000-0000000000e2';

-- ===== sintoma_persistente (hoje = 2026-12-13) =====
insert into sintomas (paciente_id, dia, nausea) values
  ('00000000-0000-0000-0000-0000000000e1', '2026-12-12', 2),
  ('00000000-0000-0000-0000-0000000000e1', '2026-12-13', 3);
select gerar_alertas(timestamptz '2026-12-13 12:00-03');
do $$ begin
  assert (select count(*) from alertas where tipo = 'sintoma_persistente') = 0, 'intensidade 2 por 2 dias não alerta';
end $$;
insert into sintomas (paciente_id, dia, nausea) values ('00000000-0000-0000-0000-0000000000e1', '2026-12-11', 1);
select gerar_alertas(timestamptz '2026-12-13 12:00-03');
do $$ begin
  assert (select count(*) from alertas where tipo = 'sintoma_persistente') = 0, 'intensidade 1 num dos 3 dias não alerta';
end $$;
update sintomas set nausea = 2 where dia = '2026-12-11';
select gerar_alertas(timestamptz '2026-12-13 12:00-03');
do $$ begin
  assert (select count(*) from alertas where tipo = 'sintoma_persistente') = 1, 'intensidade 2 por 3 dias alerta';
  assert (select referencia from alertas where tipo = 'sintoma_persistente') = date '2026-12-13', 'referência = hoje';
  assert (select detalhe from alertas where tipo = 'sintoma_persistente') = '{"sintomas": ["nausea"]}'::jsonb, 'detalhe com a coluna';
  assert public.gerar_alertas(timestamptz '2026-12-13 12:00-03') = 0, 'sintoma_persistente idempotente';
  assert (select count(*) from alertas where tipo = 'sintoma_persistente') = 1, 'sintoma_persistente sem duplicata';
end $$;
delete from alertas;
-- dois sintomas qualificam: um alerta, ambos no detalhe
update sintomas set vomito = 2 where dia >= '2026-12-11';
select gerar_alertas(timestamptz '2026-12-13 12:00-03');
do $$ begin
  assert (select count(*) from alertas where tipo = 'sintoma_persistente') = 1, 'um alerta por paciente por dia';
  assert (select detalhe -> 'sintomas' from alertas where tipo = 'sintoma_persistente') @> '["nausea","vomito"]'::jsonb, 'detalhe lista todos';
  assert jsonb_array_length((select detalhe -> 'sintomas' from alertas where tipo = 'sintoma_persistente')) = 2, 'só os dois';
end $$;
delete from alertas;
-- dias não terminando hoje: agora = 2026-12-15 não alerta
select gerar_alertas(timestamptz '2026-12-15 12:00-03');
do $$ begin
  assert (select count(*) from alertas where tipo = 'sintoma_persistente') = 0, 'janela precisa terminar hoje';
end $$;
delete from alertas;
delete from sintomas;

-- ===== perda_peso_rapida (hoje = 2026-12-13) =====
-- 1% em 7 dias: não alerta
insert into pesos (paciente_id, medido_em, peso_kg) values
  ('00000000-0000-0000-0000-0000000000e1', '2026-12-06', 80.0),
  ('00000000-0000-0000-0000-0000000000e1', '2026-12-13', 79.2);
select gerar_alertas(timestamptz '2026-12-13 12:00-03');
do $$ begin
  assert (select count(*) from alertas where tipo = 'perda_peso_rapida') = 0, 'perda de 1% não alerta';
end $$;
-- 2% em 7 dias: alerta
update pesos set peso_kg = 78.4 where medido_em = '2026-12-13';
select gerar_alertas(timestamptz '2026-12-13 12:00-03');
do $$ begin
  assert (select count(*) from alertas where tipo = 'perda_peso_rapida') = 1, 'perda de 2% alerta';
  assert (select referencia from alertas where tipo = 'perda_peso_rapida') = date '2026-12-13', 'referência = peso mais recente';
  assert public.gerar_alertas(timestamptz '2026-12-13 12:00-03') = 0, 'perda_peso_rapida idempotente';
  assert (select count(*) from alertas where tipo = 'perda_peso_rapida') = 1, 'perda_peso_rapida sem duplicata';
end $$;
delete from alertas;
delete from pesos;
-- exatamente 10 dias de distância compara (2,5% em 10 dias = 1,75% por semana)
insert into pesos (paciente_id, medido_em, peso_kg) values
  ('00000000-0000-0000-0000-0000000000e1', '2026-12-03', 80.0),
  ('00000000-0000-0000-0000-0000000000e1', '2026-12-13', 78.0);
select gerar_alertas(timestamptz '2026-12-13 12:00-03');
do $$ begin
  assert (select count(*) from alertas where tipo = 'perda_peso_rapida') = 1, '10 dias de distância compara';
end $$;
delete from alertas;
delete from pesos;
-- 5 dias, 1,375% -> equivalente semanal 1,925% -> alerta
insert into pesos (paciente_id, medido_em, peso_kg) values
  ('00000000-0000-0000-0000-0000000000e1', '2026-12-08', 80.0),
  ('00000000-0000-0000-0000-0000000000e1', '2026-12-13', 78.9);
select gerar_alertas(timestamptz '2026-12-13 12:00-03');
do $$ begin
  assert (select count(*) from alertas where tipo = 'perda_peso_rapida') = 1, 'normaliza para perda semanal';
end $$;
delete from alertas;
delete from pesos;
-- 4 dias de distância: não compara
insert into pesos (paciente_id, medido_em, peso_kg) values
  ('00000000-0000-0000-0000-0000000000e1', '2026-12-09', 80.0),
  ('00000000-0000-0000-0000-0000000000e1', '2026-12-13', 70.0);
select gerar_alertas(timestamptz '2026-12-13 12:00-03');
do $$ begin
  assert (select count(*) from alertas where tipo = 'perda_peso_rapida') = 0, '4 dias de distância não compara';
end $$;
delete from alertas;
delete from pesos;
-- 11 dias de distância: não compara
insert into pesos (paciente_id, medido_em, peso_kg) values
  ('00000000-0000-0000-0000-0000000000e1', '2026-12-02', 80.0),
  ('00000000-0000-0000-0000-0000000000e1', '2026-12-13', 70.0);
select gerar_alertas(timestamptz '2026-12-13 12:00-03');
do $$ begin
  assert (select count(*) from alertas where tipo = 'perda_peso_rapida') = 0, '11 dias de distância não compara';
end $$;
delete from alertas;
delete from pesos;
-- ganho de peso não alerta
insert into pesos (paciente_id, medido_em, peso_kg) values
  ('00000000-0000-0000-0000-0000000000e1', '2026-12-06', 80.0),
  ('00000000-0000-0000-0000-0000000000e1', '2026-12-13', 85.0);
select gerar_alertas(timestamptz '2026-12-13 12:00-03');
do $$ begin
  assert (select count(*) from alertas where tipo = 'perda_peso_rapida') = 0, 'ganho não alerta';
end $$;
delete from alertas;
delete from pesos;

-- ===== sem_registros =====
select gerar_alertas(timestamptz '2026-12-13 12:00-03');
do $$ begin
  assert (select count(*) from alertas where tipo = 'sem_registros') = 1, 'sem nenhum registro desde o início alerta';
  assert (select referencia from alertas where tipo = 'sem_registros') = date '2026-10-01', 'referência = início';
end $$;
delete from alertas;
-- registros anteriores ao início do tratamento não contam: início 2026-10-01, aplicação em 2026-09-20
insert into aplicacoes (paciente_id, aplicada_em, dose_texto, local)
values ('00000000-0000-0000-0000-0000000000e1', timestamptz '2026-09-20 10:00-03', 'x', 'abdome_esq');
select gerar_alertas(timestamptz '2026-10-14 12:00-03');
do $$ begin assert (select count(*) from alertas where tipo = 'sem_registros') = 0, 'dado anterior ao início não dispara (13 dias do início)'; end $$;
select gerar_alertas(timestamptz '2026-10-15 12:00-03');
do $$ begin
  assert (select count(*) from alertas where tipo = 'sem_registros') = 1, '14 dias do início alerta';
  assert (select referencia from alertas where tipo = 'sem_registros') = date '2026-10-01', 'referência = início';
end $$;
delete from alertas;
delete from aplicacoes;
-- água em 2026-12-10 (local) a 3 dias: não alerta
insert into agua (paciente_id, registrado_em, ml) values ('00000000-0000-0000-0000-0000000000e1', timestamptz '2026-12-10 22:00-03', 200);
select gerar_alertas(timestamptz '2026-12-13 12:00-03');
do $$ begin
  assert (select count(*) from alertas where tipo = 'sem_registros') = 0, 'registro recente não alerta';
end $$;
-- 13 dias: não alerta; 14 dias: alerta; dia local (01:00 UTC de 11/12 = 10/12 em SP)
update agua set registrado_em = timestamptz '2026-12-11 01:00+00';
select gerar_alertas(timestamptz '2026-12-23 12:00-03');
do $$ begin
  assert (select count(*) from alertas where tipo = 'sem_registros') = 0, '13 dias não alerta';
end $$;
select gerar_alertas(timestamptz '2026-12-24 12:00-03');
do $$ begin
  assert (select count(*) from alertas where tipo = 'sem_registros') = 1, '14 dias alerta';
  assert (select referencia from alertas where tipo = 'sem_registros') = date '2026-12-10', 'referência = dia local do último registro';
end $$;
delete from alertas;
delete from agua;
-- cada tabela conta como registro
insert into pesos (paciente_id, medido_em, peso_kg) values ('00000000-0000-0000-0000-0000000000e1', '2026-12-12', 80);
select gerar_alertas(timestamptz '2026-12-13 12:00-03');
do $$ begin assert (select count(*) from alertas where tipo = 'sem_registros') = 0, 'peso conta como registro'; end $$;
delete from pesos;
insert into sintomas (paciente_id, dia) values ('00000000-0000-0000-0000-0000000000e1', '2026-12-12');
select gerar_alertas(timestamptz '2026-12-13 12:00-03');
do $$ begin assert (select count(*) from alertas where tipo = 'sem_registros') = 0, 'sintoma conta como registro'; end $$;
delete from sintomas;
insert into aplicacoes (paciente_id, aplicada_em, dose_texto, local) values ('00000000-0000-0000-0000-0000000000e1', timestamptz '2026-12-12 10:00-03', 'x', 'abdome_esq');
select gerar_alertas(timestamptz '2026-12-13 12:00-03');
do $$ begin assert (select count(*) from alertas where tipo = 'sem_registros') = 0, 'aplicação conta como registro'; end $$;
delete from alertas;
delete from aplicacoes;

-- ===== idempotência e retorno =====
do $$
declare n1 int; n2 int; total int;
begin
  n1 := public.gerar_alertas(timestamptz '2026-12-13 21:00-03');
  select count(*) into total from alertas;
  n2 := public.gerar_alertas(timestamptz '2026-12-13 21:00-03');
  assert n1 = total and n1 >= 2, 'primeira chamada devolve os criados';
  assert n2 = 0, 'segunda chamada não cria nada';
  assert (select count(*) from alertas) = total, 'sem duplicata';
end $$;

-- B (sem tratamento) nunca recebe alerta de gerar_alertas
do $$ begin
  assert (select count(*) from alertas where paciente_id = '00000000-0000-0000-0000-0000000000e2') = 0, 'sem tratamento ativo não é avaliado';
end $$;
-- alerta de B inserido à mão (para testar isolamento de visão)
insert into alertas (paciente_id, tipo, referencia) values ('00000000-0000-0000-0000-0000000000e2', 'sem_registros', '2026-12-01');

-- ===== visibilidade e escrita =====
select tests.como('00000000-0000-0000-0000-0000000000e3');
set local role authenticated;
do $$ begin
  assert jsonb_array_length(public.painel_ficha('00000000-0000-0000-0000-0000000000e1')->'alertas') > 0, 'médico vinculado vê alertas de A na ficha';
  assert (select count(*) from alertas where paciente_id = '00000000-0000-0000-0000-0000000000e2') = 0, 'médico não vê alertas de paciente não vinculado';
end $$;
select tests.espera_erro($q$insert into alertas (paciente_id, tipo, referencia) values ('00000000-0000-0000-0000-0000000000e1', 'sem_registros', '2026-01-01')$q$, 'permission denied');
select tests.espera_erro($q$update alertas set referencia = '2026-01-01'$q$, 'permission denied');
select tests.espera_erro($q$delete from alertas$q$, 'permission denied');
select tests.espera_erro($q$insert into alertas_vistos (alerta_id, medico_id) select id, auth.uid() from alertas limit 1$q$, 'permission denied');
select tests.espera_erro($q$select gerar_alertas()$q$, 'permission denied');
reset role;

select tests.como('00000000-0000-0000-0000-0000000000e1');
set local role authenticated;
do $$ begin assert (select count(*) from alertas) = 0, 'paciente não vê os próprios alertas'; end $$;
select tests.espera_erro($q$select gerar_alertas()$q$, 'permission denied');
select tests.espera_erro($q$delete from alertas$q$, 'permission denied');
reset role;
set local role anon;
select tests.espera_erro($q$select public.ultima_aplicacao_prevista(null::public.tratamentos, now())$q$, 'permission denied');
reset role;

select tests.como('00000000-0000-0000-0000-0000000000e2');
set local role authenticated;
do $$ begin assert (select count(*) from alertas) = 0, 'outro paciente vê 0'; end $$;
reset role;

-- Q (vinculado, depois rejeitado) vê 0
select tests.como('00000000-0000-0000-0000-0000000000e5');
set local role authenticated;
select admin_verificar_medico('00000000-0000-0000-0000-0000000000e4', false);
reset role;
select tests.como('00000000-0000-0000-0000-0000000000e4');
set local role authenticated;
do $$ begin assert (select count(*) from alertas) = 0, 'médico rejeitado vê 0'; end $$;
select tests.espera_erro($q$select marcar_alerta_visto((select id from alertas limit 1))$q$, 'alerta não encontrado');
reset role;
do $$ begin assert (select count(*) from alertas_vistos) = 0, 'rejeitado não marcou nada'; end $$;
select set_config('t.alerta', (select id::text from alertas where paciente_id = '00000000-0000-0000-0000-0000000000e1' limit 1), false);
select tests.como('00000000-0000-0000-0000-0000000000e4');
set local role authenticated;
select tests.espera_erro($q$select marcar_alerta_visto(current_setting('t.alerta')::uuid)$q$, 'alerta não encontrado');
reset role;

-- paciente e inexistente não marcam
select tests.como('00000000-0000-0000-0000-0000000000e1');
set local role authenticated;
select tests.espera_erro($q$select marcar_alerta_visto(current_setting('t.alerta')::uuid)$q$, 'alerta não encontrado');
reset role;
select tests.como('00000000-0000-0000-0000-0000000000e3');
set local role authenticated;
select tests.espera_erro($q$select marcar_alerta_visto(gen_random_uuid())$q$, 'alerta não encontrado');
reset role;
select set_config('t.alerta_b', (select id::text from alertas where paciente_id = '00000000-0000-0000-0000-0000000000e2'), false);
select tests.como('00000000-0000-0000-0000-0000000000e3');
set local role authenticated;
select tests.espera_erro($q$select marcar_alerta_visto(current_setting('t.alerta_b')::uuid)$q$, 'alerta não encontrado');

-- M marca visto (duas vezes não dá erro)
select marcar_alerta_visto(current_setting('t.alerta')::uuid);
select marcar_alerta_visto(current_setting('t.alerta')::uuid);
do $$ begin
  assert (select count(*) from alertas_vistos) = 1, 'M vê o próprio visto, uma vez';
  assert (select medico_id from alertas_vistos) = '00000000-0000-0000-0000-0000000000e3', 'visto é de M';
end $$;
select tests.espera_erro($q$insert into alertas_vistos (alerta_id, medico_id) values (current_setting('t.alerta')::uuid, auth.uid())$q$, 'permission denied');
select tests.espera_erro($q$delete from alertas_vistos$q$, 'permission denied');
reset role;
select tests.como('00000000-0000-0000-0000-0000000000e1');
set local role authenticated;
do $$ begin assert (select count(*) from alertas_vistos) = 0, 'paciente não vê alertas_vistos'; end $$;
reset role;

-- gerar_alertas é permitido a service_role
set local role service_role;
select gerar_alertas(timestamptz '2026-12-13 21:00-03');
reset role;

-- ===== segundo sinal de alarme no mesmo dia reabre o alerta para o médico =====
select tests.como('00000000-0000-0000-0000-0000000000e1');
set local role authenticated;
insert into sintomas (paciente_id, dia, alarmes) values (auth.uid(), '2026-12-20', '{dor_abdominal_forte}');
reset role;
select set_config('t.alerta_alarme', (select id::text from alertas where tipo = 'sinal_alarme'), false);
select tests.como('00000000-0000-0000-0000-0000000000e3');
set local role authenticated;
select marcar_alerta_visto(current_setting('t.alerta_alarme')::uuid);
reset role;
select tests.como('00000000-0000-0000-0000-0000000000e1');
set local role authenticated;
update sintomas set alarmes = '{dor_abdominal_forte}', nota = 'x' where dia = '2026-12-20';
update sintomas set alarmes = '{dor_abdominal_forte}' where dia = '2026-12-20';
reset role;
do $$ begin
  assert (select count(*) from alertas_vistos where alerta_id = current_setting('t.alerta_alarme')::uuid) = 1, 'mesmos códigos não apagam o visto';
end $$;
set local role authenticated;
update sintomas set alarmes = '{vomitos_sem_hidratar}' where dia = '2026-12-20';
reset role;
do $$ begin
  assert (select count(*) from alertas where tipo = 'sinal_alarme') = 1, 'ainda um alerta no dia';
  assert (select detalhe from alertas where tipo = 'sinal_alarme') = '{"alarmes": ["dor_abdominal_forte", "vomitos_sem_hidratar"]}'::jsonb, 'detalhe com a união ordenada';
  assert (select count(*) from alertas_vistos where alerta_id = current_setting('t.alerta_alarme')::uuid) = 0, 'novo sinal zera o visto';
end $$;
delete from sintomas;
delete from alertas where tipo = 'sinal_alarme';

-- ===== A desvincula M: M vê 0 e não marca =====
select tests.como('00000000-0000-0000-0000-0000000000e1');
set local role authenticated;
select desvincular_medico('00000000-0000-0000-0000-0000000000e3');
reset role;
select tests.como('00000000-0000-0000-0000-0000000000e3');
set local role authenticated;
do $$ begin
  assert (select count(*) from alertas) = 0, 'médico desvinculado vê 0';
  assert (select count(*) from alertas_vistos) = 1, 'médico mantém os próprios vistos';
end $$;
select tests.espera_erro($q$select marcar_alerta_visto(current_setting('t.alerta')::uuid)$q$, 'alerta não encontrado');
reset role;

-- ===== Anônimo =====
set local role anon;
select set_config('request.jwt.claim.sub', '', true);
select tests.espera_erro($q$select count(*) from alertas$q$, 'permission denied');
select tests.espera_erro($q$select count(*) from alertas_vistos$q$, 'permission denied');
select tests.espera_erro($q$select gerar_alertas()$q$, 'permission denied');
select tests.espera_erro($q$select marcar_alerta_visto(gen_random_uuid())$q$, 'permission denied');
reset role;

-- ===== Gatilho sinal_alarme =====
delete from alertas;
select tests.como('00000000-0000-0000-0000-0000000000e1');
set local role authenticated;
insert into sintomas (paciente_id, dia, nausea, alarmes) values (auth.uid(), '2026-12-14', 1, '{}');
reset role;
do $$ begin assert (select count(*) from alertas) = 0, 'sem alarme não cria alerta'; end $$;
set local role authenticated;
update sintomas set alarmes = '{dor_abdominal_forte}' where dia = '2026-12-14';
reset role;
do $$ begin
  assert (select count(*) from alertas where tipo = 'sinal_alarme') = 1, 'update com alarme cria alerta imediato';
  assert (select referencia from alertas where tipo = 'sinal_alarme') = date '2026-12-14', 'referência = dia do sintoma';
  assert (select detalhe from alertas where tipo = 'sinal_alarme') = '{"alarmes": ["dor_abdominal_forte"]}'::jsonb, 'detalhe com os alarmes';
end $$;
set local role authenticated;
update sintomas set alarmes = '{dor_abdominal_forte,vomitos_sem_hidratar}' where dia = '2026-12-14';
update sintomas set alarmes = '{}' where dia = '2026-12-14';
reset role;
do $$ begin assert (select count(*) from alertas where tipo = 'sinal_alarme') = 1, 'mesmo dia não duplica; esvaziar não apaga'; end $$;
set local role authenticated;
insert into sintomas (paciente_id, dia, alarmes) values (auth.uid(), '2026-12-15', '{vomitos_sem_hidratar}');
reset role;
do $$ begin
  assert (select count(*) from alertas where tipo = 'sinal_alarme') = 2, 'insert com alarme cria alerta';
  assert (select count(*) from alertas where tipo = 'sinal_alarme' and referencia = date '2026-12-15') = 1, 'referência do insert';
end $$;

-- ===== Gatilho tratamento_encerrado =====
delete from alertas;
select tests.como('00000000-0000-0000-0000-0000000000e1');
set local role authenticated;
update tratamentos set dose_texto = '0,5 mg' where paciente_id = auth.uid();
reset role;
do $$ begin assert (select count(*) from alertas) = 0, 'outra alteração não cria alerta'; end $$;
set local role authenticated;
update tratamentos set encerrado_em = '2026-12-16' where paciente_id = auth.uid();
reset role;
do $$ begin
  assert (select count(*) from alertas where tipo = 'tratamento_encerrado') = 1, 'encerrar cria alerta imediato';
  assert (select referencia from alertas where tipo = 'tratamento_encerrado') = date '2026-12-16', 'referência = encerrado_em';
end $$;
set local role authenticated;
update tratamentos set encerrado_em = '2026-12-17' where paciente_id = auth.uid();
reset role;
do $$ begin assert (select count(*) from alertas where tipo = 'tratamento_encerrado') = 1, 'alterar a data não duplica'; end $$;

-- tratamento encerrado não é avaliado por gerar_alertas
delete from alertas;
select gerar_alertas(timestamptz '2026-12-30 12:00-03');
do $$ begin assert (select count(*) from alertas where paciente_id = '00000000-0000-0000-0000-0000000000e1') = 0, 'só tratamento ativo é avaliado'; end $$;

rollback;
