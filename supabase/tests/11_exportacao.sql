begin;

-- ===== Setup: pacientes A (e1), B (e2), C (e6, sem nenhum registro); admin e5 =====
select tests.criar_usuario('00000000-0000-0000-0000-0000000000e1', 'a@x.com', 'paciente', 'Paula');
select tests.criar_usuario('00000000-0000-0000-0000-0000000000e2', 'b@x.com', 'paciente', 'Pedro');
select tests.criar_usuario('00000000-0000-0000-0000-0000000000e5', 'adm@x.com', 'paciente', 'Admin');
select tests.criar_usuario('00000000-0000-0000-0000-0000000000e6', 'c@x.com', 'paciente', 'Carla');
update perfis set papel = 'admin' where id = '00000000-0000-0000-0000-0000000000e5';

do $$
declare p uuid;
begin
  for p in select unnest(array['00000000-0000-0000-0000-0000000000e1','00000000-0000-0000-0000-0000000000e2','00000000-0000-0000-0000-0000000000e6']::uuid[]) loop
    perform set_config('request.jwt.claim.sub', p::text, true);
    set local role authenticated;
    insert into pacientes (id, data_nascimento, sexo, altura_cm) values (p, '1990-01-01', 'feminino', 165);
    reset role;
  end loop;
end $$;

-- A: consentimento de uso
select tests.como('00000000-0000-0000-0000-0000000000e1');
set local role authenticated;
select registrar_consentimento('uso_app', 'v1');
reset role;
insert into tratamentos (paciente_id, medicamento, dose_texto, frequencia, dia_semana, horario, inicio)
values ('00000000-0000-0000-0000-0000000000e1', 'Caneta X', '0,25 mg', 'semanal', 4, '20:00', '2026-10-01'),
       ('00000000-0000-0000-0000-0000000000e2', 'Caneta B', '1 mg', 'semanal', 2, '08:00', '2026-10-01');

insert into preferencias (paciente_id, padrao_alimentar, orcamento, refeicoes_por_dia)
values ('00000000-0000-0000-0000-0000000000e1', 'onivoro', 'livre', 4);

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
     array['agua','analises_prato','aplicacoes','assinaturas','consentimentos','gerado_em','paciente','perfil','pesos','preferencias','sintomas','tratamentos'] then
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
  if jsonb_array_length(j -> 'consentimentos') <> 1 then raise exception 'consentimentos'; end if;
  if jsonb_array_length(j -> 'assinaturas') <> 1 then raise exception 'assinaturas'; end if;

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
  if j::text like '%titular_hash%' then raise exception 'titular_hash vazou'; end if;

  -- nada do paciente B (por ids e por valores exclusivos; gerado_em fica de fora,
  -- porque o horário pode conter os mesmos dígitos)
  if (j - 'gerado_em')::text like '%0000000000e2%' or (j - 'gerado_em')::text like '%00000000a0b1%'
     or (j - 'gerado_em')::text like '%Pedro%' or (j - 'gerado_em')::text like '%Nota do B%'
     or (j - 'gerado_em')::text like '%99.9%' or (j - 'gerado_em')::text like '%777%'
     or (j - 'gerado_em')::text like '%Caneta B%' then
    raise exception 'dado de outro paciente no export';
  end if;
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
  if jsonb_array_length(j -> 'aplicacoes') <> 1 then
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
  foreach k in array array['tratamentos','aplicacoes','sintomas','pesos','agua','consentimentos','assinaturas','analises_prato'] loop
    if j -> k is distinct from '[]'::jsonb then raise exception '% deveria ser []: %', k, j -> k; end if;
  end loop;
  if jsonb_typeof(j -> 'preferencias') <> 'null' then raise exception 'preferencias deveria ser null'; end if;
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
