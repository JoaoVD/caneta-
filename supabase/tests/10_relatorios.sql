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




-- Tratamento semanal: quinta (dow 4) às 20h, início em 2026-10-01. Em novembro de 2026: 5, 12, 19 e 26.
insert into tratamentos (paciente_id, medicamento, dose_texto, frequencia, dia_semana, horario, inicio)
values ('00000000-0000-0000-0000-0000000000e1', 'Caneta X', '0,25 mg', 'semanal', 4, '20:00', '2026-10-01');

-- Aplicações (20h local = 23h UTC); uma em 31/10 às 23h local fica fora do mês.
insert into aplicacoes (id, paciente_id, aplicada_em, dose_texto, local) values
  ('00000000-0000-0000-0000-00000000a001', '00000000-0000-0000-0000-0000000000e1', '2026-11-01T02:00:00Z', '0,25 mg', 'coxa_esq'),
  ('00000000-0000-0000-0000-00000000a002', '00000000-0000-0000-0000-0000000000e1', '2026-11-05T23:00:00Z', '0,25 mg', 'coxa_esq'),
  ('00000000-0000-0000-0000-00000000a003', '00000000-0000-0000-0000-0000000000e1', '2026-11-12T23:00:00Z', '0,25 mg', 'coxa_dir'),
  ('00000000-0000-0000-0000-00000000a004', '00000000-0000-0000-0000-0000000000e1', '2026-11-19T23:00:00Z', '0,25 mg', 'abdome_esq'),
  ('00000000-0000-0000-0000-00000000a005', '00000000-0000-0000-0000-0000000000e1', '2026-11-26T23:00:00Z', '0,25 mg', 'abdome_dir');

-- Pesos: 20/10 fica fora do mês.
insert into pesos (paciente_id, medido_em, peso_kg) values
  ('00000000-0000-0000-0000-0000000000e1', '2026-10-20', 85.0),
  ('00000000-0000-0000-0000-0000000000e1', '2026-11-03', 82.0),
  ('00000000-0000-0000-0000-0000000000e1', '2026-11-20', 79.5),
  ('00000000-0000-0000-0000-0000000000e1', '2026-11-28', 78.4);

-- Sintomas: 31/10 e 01/12 ficam fora do mês; 01/11 (domingo) pertence à semana de 26/10.
insert into sintomas (paciente_id, dia, nausea, vomito, cansaco, azia, tontura, diarreia, nota) values
  ('00000000-0000-0000-0000-0000000000e1', '2026-10-31', 3, null, null, null, null, null, 'Fora: outubro'),
  ('00000000-0000-0000-0000-0000000000e1', '2026-11-01', null, null, null, null, 1, null, null),
  ('00000000-0000-0000-0000-0000000000e1', '2026-11-02', 1, null, 2, null, null, null, null),
  ('00000000-0000-0000-0000-0000000000e1', '2026-11-04', 3, null, null, null, null, null, 'Enjoo forte após a dose'),
  ('00000000-0000-0000-0000-0000000000e1', '2026-11-05', 2, 1, null, null, null, null, '   '),
  ('00000000-0000-0000-0000-0000000000e1', '2026-11-17', null, null, null, 2, null, null, null),
  ('00000000-0000-0000-0000-0000000000e1', '2026-11-30', null, null, null, null, null, 1, 'Fim do mês'),
  ('00000000-0000-0000-0000-0000000000e1', '2026-12-01', 3, null, null, null, null, null, 'Fora: dezembro');

-- Água (UTC-3): 02h UTC de 01/11 = 31/10 local (fora); 02h30 UTC de 01/12 = 30/11 local (dentro).
insert into agua (paciente_id, registrado_em, ml) values
  ('00000000-0000-0000-0000-0000000000e1', '2026-11-01T02:00:00Z', 900),
  ('00000000-0000-0000-0000-0000000000e1', '2026-11-03T12:00:00Z', 1500),
  ('00000000-0000-0000-0000-0000000000e1', '2026-11-03T18:00:00Z', 1500),
  ('00000000-0000-0000-0000-0000000000e1', '2026-11-10T15:00:00Z', 2000),
  ('00000000-0000-0000-0000-0000000000e1', '2026-11-20T12:00:00Z', 1400),
  ('00000000-0000-0000-0000-0000000000e1', '2026-11-20T18:00:00Z', 1400),
  ('00000000-0000-0000-0000-0000000000e1', '2026-11-29T15:00:00Z', 1300),
  ('00000000-0000-0000-0000-0000000000e1', '2026-11-29T20:00:00Z', 1300),
  ('00000000-0000-0000-0000-0000000000e1', '2026-12-01T02:30:00Z', 500);

-- Premium para A (superusuário): B não tem.
insert into assinaturas (paciente_id, plano, origem, status, valida_ate)
values ('00000000-0000-0000-0000-0000000000e1', 'mensal', 'gateway', 'ativa', now() + interval '1 day');

-- ===== resumo_mensal: paciente lendo o próprio =====
select tests.como('00000000-0000-0000-0000-0000000000e1');
set local role authenticated;
select set_config('t.mensal', public.resumo_mensal('00000000-0000-0000-0000-0000000000e1', '2026-11-17', '2026-12-05T12:00:00Z')::text, false);
reset role;

do $$
declare r jsonb := current_setting('t.mensal')::jsonb;
begin
  assert r ->> 'mes' = '2026-11', 'mes';
  assert (r -> 'aplicacoes' ->> 'previstas')::int = 4, 'previstas 4';
  assert (r -> 'aplicacoes' ->> 'registradas')::int = 4, 'registradas 4 (31/10 local fica fora)';
  assert (r -> 'aplicacoes' ->> 'adesao_pct')::int = 100, 'adesao 100';
  assert (r -> 'peso' ->> 'inicio')::numeric = 82.0, 'peso inicio';
  assert (r -> 'peso' ->> 'fim')::numeric = 78.4, 'peso fim';
  assert (r -> 'peso' ->> 'variacao')::numeric = -3.6, 'peso variacao';
  assert jsonb_array_length(r -> 'sintomas_por_semana') = 4, 'quatro semanas com sintomas';
  assert r -> 'sintomas_por_semana' -> 0 ->> 'semana_inicio' = '2026-10-26', 'semana 1';
  assert (r -> 'sintomas_por_semana' -> 0 ->> 'tontura')::int = 1, 'semana 1 tontura';
  assert r -> 'sintomas_por_semana' -> 0 -> 'nausea' = 'null'::jsonb, 'semana 1 nausea nula';
  assert r -> 'sintomas_por_semana' -> 1 ->> 'semana_inicio' = '2026-11-02', 'semana 2';
  assert (r -> 'sintomas_por_semana' -> 1 ->> 'nausea')::int = 3, 'semana 2 max nausea';
  assert (r -> 'sintomas_por_semana' -> 1 ->> 'vomito')::int = 1, 'semana 2 vomito';
  assert (r -> 'sintomas_por_semana' -> 1 ->> 'cansaco')::int = 2, 'semana 2 cansaco';
  assert r -> 'sintomas_por_semana' -> 2 ->> 'semana_inicio' = '2026-11-16', 'semana 3';
  assert (r -> 'sintomas_por_semana' -> 2 ->> 'azia')::int = 2, 'semana 3 azia';
  assert r -> 'sintomas_por_semana' -> 3 ->> 'semana_inicio' = '2026-11-30', 'semana 4';
  assert (r -> 'sintomas_por_semana' -> 3 ->> 'diarreia')::int = 1, 'semana 4 diarreia';
  -- dias com água: 3000, 2000, 2800, 2600, 500 (30/11 local) => média 2180
  assert (r -> 'agua' ->> 'media_ml')::int = 2180, 'agua media';
  -- metas: 03/11 2900 (3000 ok); 10/11 2900 (2000 não); 20/11 2800 (2800 ok); 29/11 2700 (2600 não); 30/11 2700 (500 não)
  assert (r -> 'agua' ->> 'dias_na_meta')::int = 2, 'dias na meta';
  assert (r -> 'agua' ->> 'dias_no_mes')::int = 30, 'dias no mes';
  assert r -> 'observacoes' = '["Enjoo forte após a dose", "Fim do mês"]'::jsonb, 'observacoes';
end $$;

-- 3 de 4 = 75
delete from aplicacoes where id = '00000000-0000-0000-0000-00000000a004';
select tests.como('00000000-0000-0000-0000-0000000000e1');
set local role authenticated;
select set_config('t.mensal', public.resumo_mensal('00000000-0000-0000-0000-0000000000e1', '2026-11-01', '2026-12-05T12:00:00Z')::text, false);
reset role;
do $$ begin
  assert (current_setting('t.mensal')::jsonb -> 'aplicacoes' ->> 'adesao_pct')::int = 75, 'adesao 75';
end $$;

-- mês sem tratamento nem registros: previstas 0 => adesão nula; peso e água nulos
select tests.como('00000000-0000-0000-0000-0000000000e1');
set local role authenticated;
select set_config('t.mensal', public.resumo_mensal('00000000-0000-0000-0000-0000000000e1', '2026-08-10')::text, false);
reset role;
do $$
declare r jsonb := current_setting('t.mensal')::jsonb;
begin
  assert (r -> 'aplicacoes' ->> 'previstas')::int = 0, 'sem previstas';
  assert r -> 'aplicacoes' -> 'adesao_pct' = 'null'::jsonb, 'adesao nula';
  assert r -> 'peso' -> 'variacao' = 'null'::jsonb, 'variacao nula';
  assert r -> 'sintomas_por_semana' = '[]'::jsonb, 'sem semanas';
  assert r -> 'agua' -> 'media_ml' = 'null'::jsonb, 'media nula';
  assert (r -> 'agua' ->> 'dias_na_meta')::int = 0, 'sem dias na meta';
  assert r -> 'observacoes' = '[]'::jsonb, 'sem observacoes';
end $$;

-- ===== resumo_diario: paciente =====
select tests.como('00000000-0000-0000-0000-0000000000e1');
set local role authenticated;
select set_config('t.d3', public.resumo_diario('00000000-0000-0000-0000-0000000000e1', '2026-11-03')::text, false);
select set_config('t.d4', public.resumo_diario('00000000-0000-0000-0000-0000000000e1', '2026-11-04')::text, false);
select set_config('t.d5', public.resumo_diario('00000000-0000-0000-0000-0000000000e1', '2026-11-05')::text, false);
reset role;
do $$ begin
  assert current_setting('t.d3')::jsonb = '{"dia":"2026-11-03","aplicacao":false,"agua_ml":3000,"sintomas":null,"peso":82.0}'::jsonb, 'diario 03/11';
  assert (current_setting('t.d4')::jsonb ->> 'agua_ml')::int = 0, 'diario agua 0';
  assert (current_setting('t.d4')::jsonb -> 'sintomas' ->> 'nausea')::int = 3, 'diario sintomas';
  assert current_setting('t.d4')::jsonb -> 'sintomas' ->> 'nota' = 'Enjoo forte após a dose', 'diario nota';
  assert not (current_setting('t.d4')::jsonb -> 'sintomas' ? 'paciente_id'), 'sem paciente_id';
  assert current_setting('t.d4')::jsonb -> 'peso' = 'null'::jsonb, 'diario peso nulo';
  assert (current_setting('t.d5')::jsonb ->> 'aplicacao')::boolean, 'diario aplicacao (20h local)';
end $$;
-- aplicação às 23h local de 30/11 conta no dia local, não no dia UTC
insert into aplicacoes (paciente_id, aplicada_em, dose_texto, local)
values ('00000000-0000-0000-0000-0000000000e1', '2026-12-01T02:00:00Z', '0,25 mg', 'coxa_esq');
select tests.como('00000000-0000-0000-0000-0000000000e1');
set local role authenticated;
select set_config('t.d30', public.resumo_diario('00000000-0000-0000-0000-0000000000e1', '2026-11-30')::text, false);
reset role;
do $$ begin
  assert (current_setting('t.d30')::jsonb ->> 'aplicacao')::boolean, 'diario 30/11 local';
  assert (current_setting('t.d30')::jsonb ->> 'agua_ml')::int = 500, 'diario agua 30/11 local';
end $$;

-- paciente não grava acesso
do $$ begin assert (select count(*) from acessos_medico) = 0, 'paciente não gera acesso'; end $$;

-- ===== médico vinculado: lê e gera um registro por chamada =====
select tests.como('00000000-0000-0000-0000-0000000000e3');
set local role authenticated;
select set_config('t.m', public.resumo_mensal('00000000-0000-0000-0000-0000000000e1', '2026-11-01', '2026-12-05T12:00:00Z')::text, false);
reset role;
do $$ begin
  assert (current_setting('t.m')::jsonb -> 'aplicacoes' ->> 'registradas')::int = 4, 'médico lê mensal';
  assert (select count(*) from acessos_medico where recurso = 'relatorio_mensal'
            and medico_id = '00000000-0000-0000-0000-0000000000e3'
            and paciente_id = '00000000-0000-0000-0000-0000000000e1') = 1, 'acesso mensal registrado';
end $$;
select tests.como('00000000-0000-0000-0000-0000000000e3');
set local role authenticated;
select set_config('t.m', public.resumo_diario('00000000-0000-0000-0000-0000000000e1', '2026-11-03')::text, false);
reset role;
do $$ begin
  assert (current_setting('t.m')::jsonb ->> 'agua_ml')::int = 3000, 'médico lê diário';
  assert (select count(*) from acessos_medico where recurso = 'relatorio_diario') = 1, 'acesso diário registrado';
  assert (select count(*) from acessos_medico) = 2, 'dois acessos no total';
end $$;

-- ===== erros =====
-- paciente sem premium lendo o próprio
select tests.como('00000000-0000-0000-0000-0000000000e2');
set local role authenticated;
select tests.espera_erro($q$select public.resumo_mensal('00000000-0000-0000-0000-0000000000e2', '2026-11-01')$q$, 'relatório disponível no plano premium');
select tests.espera_erro($q$select public.resumo_diario('00000000-0000-0000-0000-0000000000e2', '2026-11-01')$q$, 'relatório disponível no plano premium');
-- outro paciente
select tests.espera_erro($q$select public.resumo_mensal('00000000-0000-0000-0000-0000000000e1', '2026-11-01')$q$, 'relatório não encontrado');
select tests.espera_erro($q$select public.resumo_diario('00000000-0000-0000-0000-0000000000e1', '2026-11-03')$q$, 'relatório não encontrado');
-- id inexistente: mesma mensagem
select tests.espera_erro($q$select public.resumo_mensal('00000000-0000-0000-0000-0000000000ff', '2026-11-01')$q$, 'relatório não encontrado');
select tests.espera_erro($q$select public.resumo_diario('00000000-0000-0000-0000-0000000000ff', '2026-11-03')$q$, 'relatório não encontrado');
reset role;

-- médico sem vínculo com B
select tests.como('00000000-0000-0000-0000-0000000000e3');
set local role authenticated;
select tests.espera_erro($q$select public.resumo_mensal('00000000-0000-0000-0000-0000000000e2', '2026-11-01')$q$, 'relatório não encontrado');
reset role;

-- médico desvinculado: perde o acesso
select tests.como('00000000-0000-0000-0000-0000000000e1');
set local role authenticated;
select desvincular_medico('00000000-0000-0000-0000-0000000000e3');
reset role;
select tests.como('00000000-0000-0000-0000-0000000000e3');
set local role authenticated;
select tests.espera_erro($q$select public.resumo_diario('00000000-0000-0000-0000-0000000000e1', '2026-11-03')$q$, 'relatório não encontrado');
reset role;
do $$ begin assert (select count(*) from acessos_medico) = 2, 'erros não geram acesso'; end $$;

-- anon não executa
set local role anon;
select tests.espera_erro($q$select public.resumo_mensal('00000000-0000-0000-0000-0000000000e1', '2026-11-01')$q$, 'permission denied');
reset role;

rollback;
