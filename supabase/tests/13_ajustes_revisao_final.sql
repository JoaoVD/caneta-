begin;

-- ===== Setup: A (e1, premium), N (e2, sem premium), médico M (e3) vinculado a ambos, admin e5 =====
select tests.criar_usuario('00000000-0000-0000-0000-0000000000e1', 'a@x.com', 'paciente', 'Paula');
select tests.criar_usuario('00000000-0000-0000-0000-0000000000e2', 'n@x.com', 'paciente', 'Nilo');
select tests.criar_usuario('00000000-0000-0000-0000-0000000000e3', 'm@x.com', 'medico', 'Ana Ribeiro');
select tests.criar_usuario('00000000-0000-0000-0000-0000000000e5', 'adm@x.com', 'paciente', 'Admin');
update perfis set papel = 'admin' where id = '00000000-0000-0000-0000-0000000000e5';

do $$
declare p uuid;
begin
  for p in select unnest(array['00000000-0000-0000-0000-0000000000e1','00000000-0000-0000-0000-0000000000e2']::uuid[]) loop
    perform set_config('request.jwt.claim.sub', p::text, true);
    set local role authenticated;
    insert into pacientes (id, data_nascimento, sexo, altura_cm) values (p, '1990-01-01', 'feminino', 165);
    reset role;
  end loop;
  perform set_config('request.jwt.claim.sub', '00000000-0000-0000-0000-0000000000e3', true);
  set local role authenticated;
  insert into medicos (id, crm, uf, especialidade) values ('00000000-0000-0000-0000-0000000000e3', '70001', 'RJ', 'Endocrinologia');
  reset role;
end $$;

select tests.como('00000000-0000-0000-0000-0000000000e5');
set local role authenticated;
select admin_verificar_medico(id, true) from medicos;
reset role;

select set_config('t.cod_m', (select codigo from medicos where id = '00000000-0000-0000-0000-0000000000e3'), false);
select tests.como('00000000-0000-0000-0000-0000000000e1');
set local role authenticated;
select vincular_medico(current_setting('t.cod_m'), 'v1');
reset role;
select tests.como('00000000-0000-0000-0000-0000000000e2');
set local role authenticated;
select vincular_medico(current_setting('t.cod_m'), 'v1');
reset role;

insert into assinaturas (paciente_id, plano, origem, status, valida_ate)
values ('00000000-0000-0000-0000-0000000000e1', 'mensal', 'gateway', 'ativa', now() + interval '1 day');

-- ===== hash_titular: só service_role (e o sistema) =====
set local role anon;
select tests.espera_erro($q$select public.hash_titular('00000000-0000-0000-0000-0000000000e1')$q$, 'permission denied');
reset role;
select tests.como('00000000-0000-0000-0000-0000000000e1');
set local role authenticated;
select tests.espera_erro($q$select public.hash_titular('00000000-0000-0000-0000-0000000000e1')$q$, 'permission denied');
reset role;
set local role service_role;
do $$ begin assert length(public.hash_titular('00000000-0000-0000-0000-0000000000e1')) = 64, 'service_role calcula o hash'; end $$;
reset role;

-- ===== titular_hash sempre calculado pelo gatilho, ignorando o valor enviado =====
insert into consentimentos (usuario_id, finalidade, versao_texto, titular_hash)
values ('00000000-0000-0000-0000-0000000000e1', 'uso_app', 'v9', 'forjado');
insert into assinaturas (paciente_id, plano, origem, status, valida_ate, titular_hash)
values ('00000000-0000-0000-0000-0000000000e2', 'mensal', 'gateway', 'ativa', now() + interval '1 day', 'forjado');
do $$ begin
  assert (select titular_hash from consentimentos where versao_texto = 'v9') = public.hash_titular('00000000-0000-0000-0000-0000000000e1'),
    'consentimento ignora titular_hash enviado';
  assert (select titular_hash from assinaturas where paciente_id = '00000000-0000-0000-0000-0000000000e2')
         = public.hash_titular('00000000-0000-0000-0000-0000000000e2'),
    'assinatura ignora titular_hash enviado';
end $$;
delete from assinaturas where paciente_id = '00000000-0000-0000-0000-0000000000e2';

-- ===== acessos_medico: snapshot do médico =====
select tests.como('00000000-0000-0000-0000-0000000000e3');
set local role authenticated;
select registrar_acesso('00000000-0000-0000-0000-0000000000e1', 'ficha');
reset role;
do $$ begin
  assert (select medico_hash from acessos_medico where recurso = 'ficha') = public.hash_titular('00000000-0000-0000-0000-0000000000e3'), 'snapshot: medico_hash';
  assert (select medico_nome from acessos_medico where recurso = 'ficha') = 'Ana Ribeiro', 'snapshot: nome';
  assert (select medico_crm from acessos_medico where recurso = 'ficha') = '70001', 'snapshot: crm';
  assert (select medico_uf from acessos_medico where recurso = 'ficha') = 'RJ', 'snapshot: uf';
end $$;

-- inserção direta: valores enviados são ignorados
insert into acessos_medico (medico_id, paciente_id, titular_hash, recurso, medico_hash, medico_nome, medico_crm, medico_uf)
values ('00000000-0000-0000-0000-0000000000e3', '00000000-0000-0000-0000-0000000000e1', 'h', 'exportacao', 'x', 'Falso', '1', 'AC');
insert into acessos_medico (medico_id, paciente_id, titular_hash, recurso, medico_hash, medico_nome, medico_crm, medico_uf)
values (null, '00000000-0000-0000-0000-0000000000e1', 'h', 'relatorio_diario', 'x', 'Falso', '1', 'AC');
do $$ begin
  assert (select medico_nome from acessos_medico where recurso = 'exportacao') = 'Ana Ribeiro', 'gatilho sobrescreve nome enviado';
  assert (select medico_crm || medico_uf from acessos_medico where recurso = 'exportacao') = '70001RJ', 'gatilho sobrescreve crm/uf enviados';
  assert (select medico_hash from acessos_medico where recurso = 'exportacao') = public.hash_titular('00000000-0000-0000-0000-0000000000e3'), 'gatilho sobrescreve hash enviado';
  assert (select medico_hash is null and medico_nome is null and medico_crm is null and medico_uf is null
            from acessos_medico where recurso = 'relatorio_diario'), 'sem médico, snapshot nulo';
end $$;
delete from acessos_medico where recurso in ('exportacao', 'relatorio_diario');

-- ===== resumo_mensal: p_agora =====
create function tests.resumo(p_pac uuid, p_mes date, p_agora timestamptz) returns jsonb
language sql as $$ select public.resumo_mensal(p_pac, p_mes, p_agora) $$;

create function tests.previstas(p_mes date, p_agora timestamptz) returns text
language plpgsql as $$
declare r jsonb;
begin
  r := public.resumo_mensal('00000000-0000-0000-0000-0000000000e1', p_mes, p_agora);
  return (r -> 'aplicacoes' ->> 'previstas') || '/' || coalesce(r -> 'aplicacoes' ->> 'adesao_pct', 'null')
         || '/' || (r -> 'agua' ->> 'dias_no_mes');
end $$;
select tests.como('00000000-0000-0000-0000-0000000000e1');
grant execute on function tests.previstas(date, timestamptz) to authenticated;
grant execute on function tests.resumo(uuid, date, timestamptz) to authenticated;

-- semanal (quinta) desde 01/10; hoje = 17/11 (12h local): só 05 e 12 já passaram
insert into tratamentos (paciente_id, medicamento, dose_texto, frequencia, dia_semana, horario, inicio)
values ('00000000-0000-0000-0000-0000000000e1', 'Caneta X', '0,25 mg', 'semanal', 4, '20:00', '2026-10-01');
set local role authenticated;
do $$ begin
  assert tests.previstas('2026-11-20', '2026-11-17T15:00:00Z') = '2/0/17', 'mês corrente no meio: 2 previstas, adesão 0, 17 dias';
  assert tests.previstas('2026-11-20', '2026-12-05T15:00:00Z') = '4/0/30', 'mês fechado: 4 previstas, 30 dias';
  assert tests.previstas('2026-12-10', '2026-11-17T15:00:00Z') = '0/null/0', 'mês futuro: 0 previstas, adesão nula, 0 dias';
  -- 22h local de 17/11 já é 18/11 em UTC: vale a data local
  assert tests.previstas('2026-11-01', '2026-11-18T01:00:00Z') = '2/0/17', 'data local de p_agora (17/11 22h)';
  -- quinta 19/11 às 12h local: a quinta de hoje já conta
  assert tests.previstas('2026-11-01', '2026-11-19T15:00:00Z') = '3/0/19', 'dia de hoje conta';
end $$;
reset role;

-- diária desde 01/10, sem fim
delete from tratamentos where paciente_id = '00000000-0000-0000-0000-0000000000e1';
insert into tratamentos (paciente_id, medicamento, dose_texto, frequencia, horario, inicio)
values ('00000000-0000-0000-0000-0000000000e1', 'Caneta D', '0,25 mg', 'diaria', '08:00', '2026-10-01');
select tests.como('00000000-0000-0000-0000-0000000000e1');
set local role authenticated;
do $$ begin
  assert tests.previstas('2026-11-01', '2026-11-17T15:00:00Z') = '17/0/17', 'diária no mês corrente: 17';
  assert tests.previstas('2026-10-15', '2026-11-17T15:00:00Z') = '31/0/31', 'diária em mês passado: 31';
  assert tests.previstas('2026-11-01', '2026-12-05T15:00:00Z') = '30/0/30', 'diária em mês fechado: 30';
end $$;
reset role;

-- diária que começa no meio do mês (10/11)
delete from tratamentos where paciente_id = '00000000-0000-0000-0000-0000000000e1';
insert into tratamentos (paciente_id, medicamento, dose_texto, frequencia, horario, inicio)
values ('00000000-0000-0000-0000-0000000000e1', 'Caneta D', '0,25 mg', 'diaria', '08:00', '2026-11-10');
select tests.como('00000000-0000-0000-0000-0000000000e1');
set local role authenticated;
do $$ begin
  assert tests.previstas('2026-11-01', '2026-11-17T15:00:00Z') = '8/0/17', 'início no meio: 10..17 = 8';
  assert tests.previstas('2026-11-01', '2026-12-05T15:00:00Z') = '21/0/30', 'início no meio, mês fechado: 10..30 = 21';
  assert tests.previstas('2026-11-01', '2026-11-05T15:00:00Z') = '0/null/5', 'ainda não começou: 0 previstas';
end $$;
reset role;

-- diária encerrada dentro do mês (09/11)
delete from tratamentos where paciente_id = '00000000-0000-0000-0000-0000000000e1';
insert into tratamentos (paciente_id, medicamento, dose_texto, frequencia, horario, inicio, encerrado_em)
values ('00000000-0000-0000-0000-0000000000e1', 'Caneta D', '0,25 mg', 'diaria', '08:00', '2026-10-01', '2026-11-09');
select tests.como('00000000-0000-0000-0000-0000000000e1');
set local role authenticated;
do $$ begin
  assert tests.previstas('2026-11-01', '2026-12-05T15:00:00Z') = '9/0/30', 'encerrada em 09/11: 9 previstas';
  assert tests.previstas('2026-11-01', '2026-11-05T15:00:00Z') = '5/0/5', 'hoje antes do encerramento: 5 previstas';
end $$;
reset role;

-- semanal (quinta) encerrada em 12/11, seguida de diária a partir de 13/11; hoje = 28/11
delete from tratamentos where paciente_id = '00000000-0000-0000-0000-0000000000e1';
insert into tratamentos (paciente_id, medicamento, dose_texto, frequencia, dia_semana, horario, inicio, encerrado_em)
values ('00000000-0000-0000-0000-0000000000e1', 'Caneta X', '0,25 mg', 'semanal', 4, '20:00', '2026-10-01', '2026-11-12');
insert into tratamentos (paciente_id, medicamento, dose_texto, frequencia, horario, inicio)
values ('00000000-0000-0000-0000-0000000000e1', 'Caneta D', '0,5 mg', 'diaria', '08:00', '2026-11-13');
select tests.como('00000000-0000-0000-0000-0000000000e1');
set local role authenticated;
do $$ begin
  -- semanal: 05 e 12 = 2; diária: 13..28 = 16
  assert tests.previstas('2026-11-01', '2026-11-28T15:00:00Z') = '18/0/28', 'semanal e depois diária: 18';
end $$;
reset role;

-- ===== resumo_mensal: erros =====
select tests.como('00000000-0000-0000-0000-0000000000e1');
set local role authenticated;
select tests.espera_erro($q$select public.resumo_mensal('00000000-0000-0000-0000-0000000000e1', null)$q$, 'informe o mês');
reset role;

-- mês nulo não grava acesso (nem para médico, nem de médico sem premium do paciente)
select set_config('t.antes', count(*)::text, false) from acessos_medico;
select tests.como('00000000-0000-0000-0000-0000000000e3');
set local role authenticated;
select tests.espera_erro($q$select public.resumo_mensal('00000000-0000-0000-0000-0000000000e1', null)$q$, 'informe o mês');
-- médico vinculado a paciente sem premium recebe o erro de premium e nada é gravado
select tests.espera_erro($q$select public.resumo_mensal('00000000-0000-0000-0000-0000000000e2', '2026-11-01')$q$, 'relatório disponível no plano premium');
select tests.espera_erro($q$select public.resumo_mensal('00000000-0000-0000-0000-0000000000e2', '2026-11-01', '2026-11-20T12:00:00Z')$q$, 'relatório disponível no plano premium');
reset role;
do $$ begin
  assert (select count(*) from acessos_medico) = current_setting('t.antes')::int, 'erros não gravam acessos_medico';
end $$;

-- médico vinculado a paciente premium: lê e grava um acesso com snapshot
select tests.como('00000000-0000-0000-0000-0000000000e3');
set local role authenticated;
select set_config('t.m', public.resumo_mensal('00000000-0000-0000-0000-0000000000e1', '2026-11-01', '2026-11-28T15:00:00Z')::text, false);
reset role;
do $$ begin
  assert (current_setting('t.m')::jsonb -> 'aplicacoes' ->> 'previstas')::int = 18, 'médico lê o mesmo resumo';
  assert (select count(*) from acessos_medico where recurso = 'relatorio_mensal' and medico_nome = 'Ana Ribeiro') = 1, 'acesso mensal com snapshot';
end $$;

-- anon não executa a nova assinatura
set local role anon;
select tests.espera_erro($q$select public.resumo_mensal('00000000-0000-0000-0000-0000000000e1', '2026-11-01', now())$q$, 'permission denied');
reset role;

rollback;
