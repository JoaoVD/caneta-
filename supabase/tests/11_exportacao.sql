begin;

-- ===== Setup: pacientes A (e1), B (e2), C (e6, sem nenhum registro); médicos M (e3) e Q (e4); admin e5 =====
select tests.criar_usuario('00000000-0000-0000-0000-0000000000e1', 'a@x.com', 'paciente', 'Paula');
select tests.criar_usuario('00000000-0000-0000-0000-0000000000e2', 'b@x.com', 'paciente', 'Pedro');
select tests.criar_usuario('00000000-0000-0000-0000-0000000000e3', 'm@x.com', 'medico', 'Ana Ribeiro');
select tests.criar_usuario('00000000-0000-0000-0000-0000000000e4', 'q@x.com', 'medico', 'Bruno Lima');
select tests.criar_usuario('00000000-0000-0000-0000-0000000000e5', 'adm@x.com', 'paciente', 'Admin');
select tests.criar_usuario('00000000-0000-0000-0000-0000000000e6', 'c@x.com', 'paciente', 'Carla');
update perfis set papel = 'admin' where id = '00000000-0000-0000-0000-0000000000e5';

do $$
declare p uuid; i int := 0;
begin
  for p in select unnest(array['00000000-0000-0000-0000-0000000000e1','00000000-0000-0000-0000-0000000000e2','00000000-0000-0000-0000-0000000000e6']::uuid[]) loop
    perform set_config('request.jwt.claim.sub', p::text, true);
    set local role authenticated;
    insert into pacientes (id, data_nascimento, sexo, altura_cm) values (p, '1990-01-01', 'feminino', 165);
    reset role;
  end loop;
  for p in select unnest(array['00000000-0000-0000-0000-0000000000e3','00000000-0000-0000-0000-0000000000e4']::uuid[]) loop
    i := i + 1;
    perform set_config('request.jwt.claim.sub', p::text, true);
    set local role authenticated;
    insert into medicos (id, crm, uf, especialidade) values (p, '4000' || i, 'SP', 'Endocrinologia');
    reset role;
  end loop;
end $$;

select tests.como('00000000-0000-0000-0000-0000000000e5');
set local role authenticated;
select admin_verificar_medico(id, true) from medicos;
reset role;

select set_config('t.cod_m', (select codigo from medicos where id = '00000000-0000-0000-0000-0000000000e3'), false);
select set_config('t.cod_q', (select codigo from medicos where id = '00000000-0000-0000-0000-0000000000e4'), false);

-- A: consentimento de uso, vínculo com M e Q (Q depois desvinculado), retorno marcado por M
select tests.como('00000000-0000-0000-0000-0000000000e1');
set local role authenticated;
select registrar_consentimento('uso_app', 'v1');
select vincular_medico(current_setting('t.cod_m'), 'v1');
select vincular_medico(current_setting('t.cod_q'), 'v1');
select desvincular_medico('00000000-0000-0000-0000-0000000000e4');
reset role;
-- B vincula M (para provar que M tem outro paciente)
select tests.como('00000000-0000-0000-0000-0000000000e2');
set local role authenticated;
select vincular_medico(current_setting('t.cod_m'), 'v1');
reset role;
select tests.como('00000000-0000-0000-0000-0000000000e3');
set local role authenticated;
select definir_retorno('00000000-0000-0000-0000-0000000000e1', '2026-12-15');
reset role;

insert into tratamentos (paciente_id, medicamento, dose_texto, frequencia, dia_semana, horario, inicio)
values ('00000000-0000-0000-0000-0000000000e1', 'Caneta X', '0,25 mg', 'semanal', 4, '20:00', '2026-10-01'),
       ('00000000-0000-0000-0000-0000000000e2', 'Caneta B', '1 mg', 'semanal', 2, '08:00', '2026-10-01');

insert into preferencias (paciente_id, padrao_alimentar, orcamento, refeicoes_por_dia, local_treino, nivel_treino, dias_treino, duracao_treino)
values ('00000000-0000-0000-0000-0000000000e1', 'onivoro', 'livre', 4, 'casa_sem_equipamento', 'iniciante', 3, 30);

-- Inseridos fora de ordem de propósito
insert into aplicacoes (id, paciente_id, aplicada_em, dose_texto, local) values
  ('00000000-0000-0000-0000-00000000a002', '00000000-0000-0000-0000-0000000000e1', '2026-11-12T23:00:00Z', '0,25 mg', 'coxa_dir'),
  ('00000000-0000-0000-0000-00000000a001', '00000000-0000-0000-0000-0000000000e1', '2026-11-05T23:00:00Z', '0,25 mg', 'coxa_esq'),
  ('00000000-0000-0000-0000-00000000a0b1', '00000000-0000-0000-0000-0000000000e2', '2026-11-05T23:00:00Z', '1 mg', 'coxa_esq');

insert into sintomas (paciente_id, dia, nausea, nota) values
  ('00000000-0000-0000-0000-0000000000e1', '2026-11-04', 2, 'Enjoo leve'),
  ('00000000-0000-0000-0000-0000000000e1', '2026-11-03', 1, null),
  ('00000000-0000-0000-0000-0000000000e1', '2026-11-05', 0, null),
  ('00000000-0000-0000-0000-0000000000e2', '2026-11-03', 3, 'Nota do B');

insert into pesos (paciente_id, medido_em, peso_kg) values
  ('00000000-0000-0000-0000-0000000000e1', '2026-11-20', 79.5),
  ('00000000-0000-0000-0000-0000000000e1', '2026-11-03', 82.0),
  ('00000000-0000-0000-0000-0000000000e2', '2026-11-03', 99.9);

insert into agua (paciente_id, registrado_em, ml) values
  ('00000000-0000-0000-0000-0000000000e1', '2026-11-03T12:00:00Z', 300),
  ('00000000-0000-0000-0000-0000000000e1', '2026-11-03T15:00:00Z', 500),
  ('00000000-0000-0000-0000-0000000000e2', '2026-11-03T12:00:00Z', 777);

insert into assinaturas (paciente_id, plano, origem, status, valida_ate) values
  ('00000000-0000-0000-0000-0000000000e1', 'mensal', 'gateway', 'ativa', '2027-01-01T00:00:00Z'),
  ('00000000-0000-0000-0000-0000000000e2', 'anual', 'gateway', 'ativa', '2027-06-01T00:00:00Z');

insert into alertas (id, paciente_id, tipo, referencia, detalhe, criado_em) values
  ('00000000-0000-0000-0000-00000000c002', '00000000-0000-0000-0000-0000000000e1', 'sem_registros', '2026-11-10', '{"dias": 4}', '2026-11-11T08:00:00Z'),
  ('00000000-0000-0000-0000-00000000c001', '00000000-0000-0000-0000-0000000000e1', 'aplicacao_atrasada', '2026-11-08', '{}', '2026-11-09T08:00:00Z'),
  ('00000000-0000-0000-0000-00000000c0b1', '00000000-0000-0000-0000-0000000000e2', 'sinal_alarme', '2026-11-08', '{"marca": "alerta-do-b"}', '2026-11-09T08:00:00Z');
insert into alertas_vistos (alerta_id, medico_id) values
  ('00000000-0000-0000-0000-00000000c001', '00000000-0000-0000-0000-0000000000e3');

-- M acessa A duas vezes e B uma vez; Q acessa A uma vez (antes do desvínculo, inserido direto)
insert into acessos_medico (medico_id, paciente_id, titular_hash, recurso, acessado_em) values
  ('00000000-0000-0000-0000-0000000000e3', '00000000-0000-0000-0000-0000000000e1', 'hash-a', 'ficha', '2026-11-10T10:00:00Z'),
  ('00000000-0000-0000-0000-0000000000e3', '00000000-0000-0000-0000-0000000000e1', 'hash-a', 'relatorio_mensal', '2026-11-11T10:00:00Z'),
  ('00000000-0000-0000-0000-0000000000e4', '00000000-0000-0000-0000-0000000000e1', 'hash-a', 'ficha', '2026-11-09T10:00:00Z'),
  ('00000000-0000-0000-0000-0000000000e3', '00000000-0000-0000-0000-0000000000e2', 'hash-b', 'ficha', '2026-11-10T11:00:00Z');

-- ===== Anônimo e sem sessão =====
reset role;
select set_config('request.jwt.claim.sub', '', true);
set local role anon;
select tests.espera_erro($$select exportar_meus_dados()$$, 'permission denied');
reset role;
-- chamada sem uid (como postgres) cai na checagem de login
select tests.espera_erro($$select exportar_meus_dados()$$, 'faça login para exportar seus dados');

-- ===== Paciente A =====
select tests.como('00000000-0000-0000-0000-0000000000e1');
set local role authenticated;
select set_config('t.exp_a', exportar_meus_dados()::text, false);
reset role;

do $$
declare
  j jsonb := current_setting('t.exp_a')::jsonb;
  k text;
begin
  -- chaves exatas
  if (select array_agg(x order by x) from jsonb_object_keys(j) x) is distinct from
     array['acessos_medico','agua','alertas','aplicacoes','assinaturas','consentimentos','gerado_em','paciente','perfil','pesos','preferencias','sintomas','tratamentos','vinculos'] then
    raise exception 'chaves inesperadas: %', (select array_agg(x order by x) from jsonb_object_keys(j) x);
  end if;
  if j -> 'gerado_em' is null or jsonb_typeof(j -> 'gerado_em') <> 'string' then raise exception 'gerado_em ausente'; end if;

  if j #>> '{perfil,nome}' <> 'Paula' or j #>> '{perfil,papel}' <> 'paciente' then raise exception 'perfil errado: %', j -> 'perfil'; end if;
  if j #>> '{paciente,id}' <> '00000000-0000-0000-0000-0000000000e1' then raise exception 'paciente errado'; end if;

  if jsonb_array_length(j -> 'tratamentos') <> 1 then raise exception 'tratamentos'; end if;
  if j #>> '{preferencias,padrao_alimentar}' <> 'onivoro' then raise exception 'preferencias: %', j -> 'preferencias'; end if;
  if jsonb_array_length(j -> 'aplicacoes') <> 2 then raise exception 'aplicacoes'; end if;
  if jsonb_array_length(j -> 'sintomas') <> 3 then raise exception 'sintomas'; end if;
  if jsonb_array_length(j -> 'pesos') <> 2 then raise exception 'pesos'; end if;
  if jsonb_array_length(j -> 'agua') <> 2 then raise exception 'agua'; end if;
  if jsonb_array_length(j -> 'vinculos') <> 2 then raise exception 'vinculos (inclui revogado)'; end if;
  if jsonb_array_length(j -> 'consentimentos') <> 3 then raise exception 'consentimentos'; end if;
  if jsonb_array_length(j -> 'assinaturas') <> 1 then raise exception 'assinaturas'; end if;
  if jsonb_array_length(j -> 'acessos_medico') <> 3 then raise exception 'acessos_medico'; end if;
  if (select array_agg(e ->> 'id') from jsonb_array_elements(j -> 'alertas') e)
     is distinct from array['00000000-0000-0000-0000-00000000c001','00000000-0000-0000-0000-00000000c002'] then
    raise exception 'alertas de A: %', j -> 'alertas';
  end if;
  if exists (select 1 from jsonb_array_elements(j -> 'alertas') e
              where (select array_agg(kk order by kk) from jsonb_object_keys(e) kk) is distinct from
                    array['criado_em','detalhe','id','referencia','tipo']) then
    raise exception 'campos de alertas: %', j -> 'alertas';
  end if;
  if j::text like '%visto_em%' or j::text like '%alertas_vistos%' then raise exception 'alertas_vistos vazou'; end if;

  -- ordem ascendente por data
  if (select array_agg(e ->> 'id') from jsonb_array_elements(j -> 'aplicacoes') e)
     is distinct from array['00000000-0000-0000-0000-00000000a001','00000000-0000-0000-0000-00000000a002'] then
    raise exception 'aplicacoes fora de ordem';
  end if;
  if (select array_agg(e ->> 'dia') from jsonb_array_elements(j -> 'sintomas') e) is distinct from array['2026-11-03','2026-11-04','2026-11-05'] then
    raise exception 'sintomas fora de ordem';
  end if;
  if (select array_agg(e ->> 'medido_em') from jsonb_array_elements(j -> 'pesos') e) is distinct from array['2026-11-03','2026-11-20'] then
    raise exception 'pesos fora de ordem';
  end if;
  if (select array_agg((e ->> 'ml')::int) from jsonb_array_elements(j -> 'agua') e) is distinct from array[300, 500] then
    raise exception 'agua fora de ordem';
  end if;
  if (select array_agg(e ->> 'recurso') from jsonb_array_elements(j -> 'acessos_medico') e) is distinct from array['ficha','ficha','relatorio_mensal'] then
    raise exception 'acessos_medico fora de ordem: %', j -> 'acessos_medico';
  end if;

  -- vínculos com nome do médico, sem dados do paciente além dos próprios
  if not exists (select 1 from jsonb_array_elements(j -> 'vinculos') e
                  where e ->> 'medico_id' = '00000000-0000-0000-0000-0000000000e3' and e ->> 'nome' = 'Ana Ribeiro'
                    and e ->> 'especialidade' = 'Endocrinologia' and (e ->> 'ativo')::boolean
                    and e ->> 'proximo_retorno' = '2026-12-15' and e ->> 'revogado_em' is null) then
    raise exception 'vinculo de M incorreto: %', j -> 'vinculos';
  end if;
  if not exists (select 1 from jsonb_array_elements(j -> 'vinculos') e
                  where e ->> 'medico_id' = '00000000-0000-0000-0000-0000000000e4' and e ->> 'nome' = 'Bruno Lima'
                    and not (e ->> 'ativo')::boolean and e ->> 'revogado_em' is not null) then
    raise exception 'vinculo de Q incorreto';
  end if;

  -- acessos: nome do médico e recurso, sem hash do titular
  if exists (select 1 from jsonb_array_elements(j -> 'acessos_medico') e where not (e ? 'nome') or not (e ? 'recurso') or not (e ? 'acessado_em')) then
    raise exception 'acessos_medico sem campos esperados';
  end if;
  if j::text like '%hash-a%' or j::text like '%titular_hash%' then raise exception 'titular_hash vazou'; end if;

  -- nada do paciente B (por ids e por valores exclusivos)
  if j::text like '%0000000000e2%' or j::text like '%00000000a0b1%' or j::text like '%Pedro%'
     or j::text like '%Nota do B%' or j::text like '%99.9%' or j::text like '%777%' or j::text like '%Caneta B%'
     or j::text like '%hash-b%' or j::text like '%c0b1%' or j::text like '%alerta-do-b%' then
    raise exception 'dado de outro paciente no export';
  end if;
  -- nem dados da conta do médico além do nome/especialidade
  if j::text like '%40001%' or j::text like '%4000%' then raise exception 'CRM do médico vazou'; end if;
end $$;

-- ===== Paciente B não vê dados de A =====
select tests.como('00000000-0000-0000-0000-0000000000e2');
set local role authenticated;
select set_config('t.exp_b', exportar_meus_dados()::text, false);
reset role;
do $$
declare j jsonb := current_setting('t.exp_b')::jsonb;
begin
  if j::text like '%0000000000e1%' or j::text like '%Paula%' or j::text like '%a001%' or j::text like '%Enjoo leve%' then
    raise exception 'dado de A no export de B';
  end if;
  if jsonb_array_length(j -> 'aplicacoes') <> 1 or jsonb_array_length(j -> 'acessos_medico') <> 1 or jsonb_array_length(j -> 'alertas') <> 1 then
    raise exception 'contagens de B';
  end if;
  if jsonb_typeof(j -> 'preferencias') <> 'null' then
    raise exception 'preferencias de B deveria ser null';
  end if;
end $$;

-- ===== Paciente sem registros: listas vazias são [] =====
select tests.como('00000000-0000-0000-0000-0000000000e6');
set local role authenticated;
select set_config('t.exp_c', exportar_meus_dados()::text, false);
reset role;
do $$
declare j jsonb := current_setting('t.exp_c')::jsonb; k text;
begin
  foreach k in array array['tratamentos','aplicacoes','sintomas','pesos','agua','vinculos','consentimentos','assinaturas','alertas','acessos_medico'] loop
    if j -> k is distinct from '[]'::jsonb then raise exception '% deveria ser []: %', k, j -> k; end if;
  end loop;
  if jsonb_typeof(j -> 'preferencias') <> 'null' then raise exception 'preferencias deveria ser null'; end if;
end $$;

-- ===== Médico M: só chaves de médico, sem dado de saúde, e nada gravado =====
select set_config('t.antes', count(*)::text, false) from acessos_medico;
select tests.como('00000000-0000-0000-0000-0000000000e3');
set local role authenticated;
select set_config('t.exp_m', exportar_meus_dados()::text, false);
reset role;
select set_config('t.depois', count(*)::text, false) from acessos_medico;
do $$
declare j jsonb := current_setting('t.exp_m')::jsonb;
begin
  if (select array_agg(x order by x) from jsonb_object_keys(j) x) is distinct from
     array['consentimentos','gerado_em','medico','perfil','vinculos'] then
    raise exception 'chaves de médico inesperadas: %', (select array_agg(x order by x) from jsonb_object_keys(j) x);
  end if;
  if j #>> '{perfil,nome}' <> 'Ana Ribeiro' or j #>> '{medico,crm}' <> '40001' or j #>> '{medico,status}' <> 'verificado' then
    raise exception 'dados do médico errados';
  end if;
  if not (j -> 'medico' ? 'codigo' and j -> 'medico' ? 'uf' and j -> 'medico' ? 'especialidade' and j -> 'medico' ? 'verificado_em') then
    raise exception 'medico sem todas as colunas';
  end if;
  if jsonb_array_length(j -> 'vinculos') <> 2 then raise exception 'vinculos do médico'; end if;
  if exists (select 1 from jsonb_array_elements(j -> 'vinculos') e
              where (select array_agg(k order by k) from jsonb_object_keys(e) k) is distinct from
                    array['ativo','criado_em','paciente_id','proximo_retorno','revogado_em']) then
    raise exception 'campos de vínculo do médico: %', j -> 'vinculos';
  end if;
  if jsonb_array_length(j -> 'consentimentos') <> 0 then raise exception 'médico não tem consentimentos'; end if;
  if j::text like '%Paula%' or j::text like '%Pedro%' or j::text like '%Enjoo%' or j::text like '%Caneta%'
     or j::text like '%peso_kg%' or j::text like '%aplicacoes%' then
    raise exception 'dado de saúde/nome de paciente no export do médico';
  end if;
end $$;
do $$
begin
  if current_setting('t.antes') <> current_setting('t.depois') then raise exception 'exportar_meus_dados gravou acessos_medico'; end if;
end $$;

-- ===== Médico Q (desvinculado de A): exportação só traz vínculos ativos =====
select tests.como('00000000-0000-0000-0000-0000000000e4');
set local role authenticated;
select set_config('t.exp_q', exportar_meus_dados()::text, false);
reset role;
do $$
declare j jsonb := current_setting('t.exp_q')::jsonb;
begin
  if jsonb_array_length(j -> 'vinculos') <> 0 then raise exception 'Q não deveria ver vínculos revogados: %', j -> 'vinculos'; end if;
  if j::text like '%0000000000e1%' then raise exception 'paciente_id antigo no export de Q'; end if;
end $$;

-- ===== Admin: perfil + gerado_em =====
select tests.como('00000000-0000-0000-0000-0000000000e5');
set local role authenticated;
select set_config('t.exp_adm', exportar_meus_dados()::text, false);
reset role;
do $$
declare j jsonb := current_setting('t.exp_adm')::jsonb;
begin
  if (select array_agg(x order by x) from jsonb_object_keys(j) x) is distinct from array['gerado_em','perfil'] then
    raise exception 'chaves de admin: %', (select array_agg(x order by x) from jsonb_object_keys(j) x);
  end if;
  if j #>> '{perfil,papel}' <> 'admin' then raise exception 'perfil admin'; end if;
end $$;

rollback;
