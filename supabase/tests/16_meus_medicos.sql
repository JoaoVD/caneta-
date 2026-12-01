begin;

-- meus_medicos(): vínculos ATIVOS do paciente logado, com qualquer status do
-- médico (pendente e recusado também aparecem, para o paciente poder
-- desvincular); proximo_retorno só de médico verificado.

select tests.criar_usuario('00000000-0000-0000-0000-0000000001a1', 'p1@x.com', 'paciente', 'Paula');
select tests.criar_usuario('00000000-0000-0000-0000-0000000001a2', 'p2@x.com', 'paciente', 'Pedro');
select tests.criar_usuario('00000000-0000-0000-0000-0000000001b1', 'm1@x.com', 'medico', 'Ana Ribeiro');
select tests.criar_usuario('00000000-0000-0000-0000-0000000001b2', 'm2@x.com', 'medico', 'Bruno Lima');
select tests.criar_usuario('00000000-0000-0000-0000-0000000001b3', 'm3@x.com', 'medico', 'Carla Dias');
select tests.criar_usuario('00000000-0000-0000-0000-0000000001b4', 'm4@x.com', 'medico', 'Davi Souza');

insert into pacientes (id, data_nascimento, sexo, altura_cm) values
  ('00000000-0000-0000-0000-0000000001a1', '1990-01-01', 'feminino', 165),
  ('00000000-0000-0000-0000-0000000001a2', '1985-01-01', 'masculino', 175);

-- Como superusuário: status direto (o gatilho só barra authenticated/anon).
insert into medicos (id, crm, uf, especialidade, celular, status, verificado_em) values
  ('00000000-0000-0000-0000-0000000001b1', '5001', 'SP', 'Endocrinologia', '11999990001', 'verificado', now()),
  ('00000000-0000-0000-0000-0000000001b2', '5002', 'SP', 'Clínica médica', '11999990002', 'pendente', null),
  ('00000000-0000-0000-0000-0000000001b3', '5003', 'SP', 'Nutrologia', '11999990003', 'verificado', now()),
  ('00000000-0000-0000-0000-0000000001b4', '5004', 'SP', 'Cardiologia', '11999990004', 'recusado', now());

insert into vinculos (paciente_id, medico_id, ativo, criado_em, revogado_em, proximo_retorno) values
  -- verificado, com retorno
  ('00000000-0000-0000-0000-0000000001a1', '00000000-0000-0000-0000-0000000001b1', true,
   '2026-11-01 12:00+00', null, '2026-12-15'),
  -- pendente (ex.: trocou o CRM), com retorno antigo que não deve aparecer
  ('00000000-0000-0000-0000-0000000001a1', '00000000-0000-0000-0000-0000000001b2', true,
   '2026-11-02 12:00+00', null, '2026-12-10'),
  -- desvinculado: não aparece
  ('00000000-0000-0000-0000-0000000001a1', '00000000-0000-0000-0000-0000000001b3', false,
   '2026-11-03 12:00+00', '2026-11-20 12:00+00', '2026-12-05'),
  -- recusado: aparece, sem retorno
  ('00000000-0000-0000-0000-0000000001a1', '00000000-0000-0000-0000-0000000001b4', true,
   '2026-11-04 12:00+00', null, '2026-12-08'),
  -- vínculo de outro paciente
  ('00000000-0000-0000-0000-0000000001a2', '00000000-0000-0000-0000-0000000001b3', true,
   '2026-11-05 12:00+00', null, '2026-12-01');

-- ===== Paciente 1: só os próprios vínculos ativos =====
select tests.como('00000000-0000-0000-0000-0000000001a1');
set local role authenticated;
do $$
declare r record;
begin
  assert (select count(*) from meus_medicos()) = 3, '3 vínculos ativos (revogado fora)';
  assert not exists (select 1 from meus_medicos()
                      where medico_id = '00000000-0000-0000-0000-0000000001b3'), 'revogado não aparece';

  select * into r from meus_medicos() where medico_id = '00000000-0000-0000-0000-0000000001b1';
  assert r.nome = 'Ana Ribeiro', 'nome do verificado';
  assert r.especialidade = 'Endocrinologia', 'especialidade';
  assert r.status = 'verificado', 'status verificado';
  assert r.proximo_retorno = date '2026-12-15', 'retorno do verificado';
  assert r.vinculado_em = timestamptz '2026-11-01 12:00+00', 'vinculado_em';

  select * into r from meus_medicos() where medico_id = '00000000-0000-0000-0000-0000000001b2';
  assert r.nome = 'Bruno Lima' and r.status = 'pendente', 'pendente listado';
  assert r.proximo_retorno is null, 'pendente sem retorno';

  select * into r from meus_medicos() where medico_id = '00000000-0000-0000-0000-0000000001b4';
  assert r.status = 'recusado' and r.proximo_retorno is null, 'recusado listado sem retorno';

  -- ordem de vínculo
  assert (select array_agg(nome) from meus_medicos())
         = array['Ana Ribeiro', 'Bruno Lima', 'Davi Souza'], 'ordem por vinculado_em';
end $$;
reset role;
-- só as colunas combinadas (nada de CRM, celular ou código)
do $$ begin
  assert (select pg_get_function_result('public.meus_medicos()'::regprocedure))
    = 'TABLE(medico_id uuid, nome text, especialidade text, status status_medico, '
      'proximo_retorno date, vinculado_em timestamp with time zone)',
    'colunas: ' || pg_get_function_result('public.meus_medicos()'::regprocedure);
end $$;

-- ===== Paciente 2: só o dele =====
select tests.como('00000000-0000-0000-0000-0000000001a2');
set local role authenticated;
do $$ begin
  assert (select count(*) from meus_medicos()) = 1, 'p2 vê 1';
  assert (select medico_id from meus_medicos()) = '00000000-0000-0000-0000-0000000001b3', 'p2 vê o seu';
end $$;
reset role;

-- ===== Médico não vê nada (não é paciente desses vínculos) =====
select tests.como('00000000-0000-0000-0000-0000000001b1');
set local role authenticated;
do $$ begin
  assert (select count(*) from meus_medicos()) = 0, 'médico vê 0';
end $$;
reset role;

-- ===== Sem login: anon não executa =====
set local role anon;
select tests.espera_erro($q$select * from meus_medicos()$q$, 'permission denied');
reset role;

rollback;
