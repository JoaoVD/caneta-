begin;

-- ===== Setup: pacientes A (e1) e B (e2) e uma conta O (e3) logada sem cadastro de paciente =====
select tests.criar_usuario('00000000-0000-0000-0000-0000000000e1', 'a@x.com', 'paciente', 'Paula');
select tests.criar_usuario('00000000-0000-0000-0000-0000000000e2', 'b@x.com', 'paciente', 'Pedro');
select tests.criar_usuario('00000000-0000-0000-0000-0000000000e3', 'o@x.com', 'paciente', 'Outra Conta');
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

-- ===== Cada paciente grava seus registros; B grava os dele =====
select tests.como('00000000-0000-0000-0000-0000000000e1');
set local role authenticated;
insert into aplicacoes (paciente_id, aplicada_em, dose_texto, local)
  values (auth.uid(), now(), '0,25 mg', 'abdome_esq'), (auth.uid(), now() - interval '7 days', '0,25 mg', 'coxa_dir');
insert into sintomas (paciente_id, dia, nausea, azia, alarmes, nota)
  values (auth.uid(), date '2026-11-01', 2, 0, '{dor_abdominal_forte}', 'ok');
insert into pesos (paciente_id, medido_em, peso_kg, cintura_cm) values (auth.uid(), date '2026-11-01', 92.4, 101.5);
insert into agua (paciente_id, ml) values (auth.uid(), 300), (auth.uid(), 500);
reset role;

select tests.como('00000000-0000-0000-0000-0000000000e2');
set local role authenticated;
insert into aplicacoes (paciente_id, aplicada_em, dose_texto, local) values (auth.uid(), now(), '0,5 mg', 'braco_dir');
insert into sintomas (paciente_id, dia, vomito) values (auth.uid(), date '2026-11-01', 1);
insert into pesos (paciente_id, medido_em, peso_kg) values (auth.uid(), date '2026-11-01', 80.0);
insert into agua (paciente_id, ml) values (auth.uid(), 250);
reset role;

-- ===== Isolamento entre pacientes =====
select tests.como('00000000-0000-0000-0000-0000000000e1');
set local role authenticated;
do $$ begin
  assert (select count(*) from aplicacoes) = 2, 'A vê só as 2 aplicações dela';
  assert (select count(*) from sintomas) = 1, 'A vê só os sintomas dela';
  assert (select count(*) from pesos) = 1, 'A vê só o peso dela';
  assert (select count(*) from agua) = 2, 'A vê só a água dela';
end $$;
reset role;

select tests.como('00000000-0000-0000-0000-0000000000e2');
set local role authenticated;
do $$ begin
  assert (select count(*) from aplicacoes) = 1, 'B vê só a aplicação dele';
  assert (select count(*) from sintomas) = 1, 'B vê só os sintomas dele';
  assert (select count(*) from pesos) = 1, 'B vê só o peso dele';
  assert (select count(*) from agua) = 1, 'B vê só a água dele';
end $$;
-- B não grava em nome de A
select tests.espera_erro($q$insert into agua (paciente_id, ml) values ('00000000-0000-0000-0000-0000000000e1', 100)$q$, 'row-level security');
select tests.espera_erro($q$insert into aplicacoes (paciente_id, aplicada_em, dose_texto, local)
  values ('00000000-0000-0000-0000-0000000000e1', now(), 'x', 'coxa_esq')$q$, 'row-level security');
-- B não move linha dele para A (with check) e não mexe em linhas de A (0 linhas)
select tests.espera_erro($q$update pesos set paciente_id = '00000000-0000-0000-0000-0000000000e1'$q$, 'row-level security');
update pesos set peso_kg = 1 where paciente_id = '00000000-0000-0000-0000-0000000000e1';
delete from agua where paciente_id = '00000000-0000-0000-0000-0000000000e1';
reset role;
do $$ begin
  assert (select peso_kg from pesos where paciente_id = '00000000-0000-0000-0000-0000000000e1') = 92.4, 'B não altera peso de A';
  assert (select count(*) from agua where paciente_id = '00000000-0000-0000-0000-0000000000e1') = 2, 'B não apaga água de A';
  assert (select count(*) from pesos where paciente_id = '00000000-0000-0000-0000-0000000000e2') = 1, 'peso de B ficou com B';
end $$;

-- ===== Constraints =====
select tests.como('00000000-0000-0000-0000-0000000000e1');
set local role authenticated;
-- intensidade de sintomas: 0..3
select tests.espera_erro($q$insert into sintomas (paciente_id, dia, nausea) values (auth.uid(), date '2026-11-02', 4)$q$, 'check constraint');
select tests.espera_erro($q$insert into sintomas (paciente_id, dia, diarreia) values (auth.uid(), date '2026-11-02', -1)$q$, 'check constraint');
insert into sintomas (paciente_id, dia, nausea, diarreia) values (auth.uid(), date '2026-11-02', 3, 0);
-- um registro de sintomas por dia
select tests.espera_erro($q$insert into sintomas (paciente_id, dia) values (auth.uid(), date '2026-11-01')$q$, 'duplicate key');
-- água: 50..2000 ml
select tests.espera_erro($q$insert into agua (paciente_id, ml) values (auth.uid(), 49)$q$, 'check constraint');
select tests.espera_erro($q$insert into agua (paciente_id, ml) values (auth.uid(), 2001)$q$, 'check constraint');
insert into agua (paciente_id, ml) values (auth.uid(), 50), (auth.uid(), 2000);
-- peso: 30..400 kg
select tests.espera_erro($q$insert into pesos (paciente_id, medido_em, peso_kg) values (auth.uid(), date '2026-11-02', 29.9)$q$, 'check constraint');
select tests.espera_erro($q$insert into pesos (paciente_id, medido_em, peso_kg) values (auth.uid(), date '2026-11-02', 400.1)$q$, 'check constraint');
insert into pesos (paciente_id, medido_em, peso_kg) values (auth.uid(), date '2026-11-02', 30), (auth.uid(), date '2026-11-03', 400);
-- local de aplicação inválido
select tests.espera_erro($q$insert into aplicacoes (paciente_id, aplicada_em, dose_texto, local)
  values (auth.uid(), now(), 'x', 'pescoco')$q$, 'invalid input value for enum');
-- A atualiza e apaga o que é dela
update agua set ml = 100 where ml = 50;
delete from agua where ml = 2000;
do $$ begin
  assert (select count(*) from agua where ml = 100) = 1, 'A atualiza a própria água';
  assert (select count(*) from agua where ml = 2000) = 0, 'A apaga a própria água';
end $$;
-- A não move linha dela para B
select tests.espera_erro($q$update aplicacoes set paciente_id = '00000000-0000-0000-0000-0000000000e2'$q$, 'row-level security');
select tests.espera_erro($q$update sintomas set paciente_id = '00000000-0000-0000-0000-0000000000e2'$q$, 'row-level security');
select tests.espera_erro($q$update agua set paciente_id = '00000000-0000-0000-0000-0000000000e2'$q$, 'row-level security');
reset role;

-- ===== Outra conta logada (O) não lê nem escreve registros alheios =====
select tests.como('00000000-0000-0000-0000-0000000000e3');
set local role authenticated;
do $$ begin
  assert (select count(*) from aplicacoes) = 0, 'registro direto restrito ao titular';
  assert (select count(*) from aplicacoes where paciente_id = '00000000-0000-0000-0000-0000000000e2') = 0, 'O não vê aplicações de B';
  assert (select count(*) from sintomas) = 0, 'registro direto restrito ao titular';
  assert (select count(*) from pesos) = 0, 'registro direto restrito ao titular';
  assert (select count(*) from agua) = 0, 'registro direto restrito ao titular';
  assert (select count(*) from sintomas where paciente_id = '00000000-0000-0000-0000-0000000000e2') = 0, 'O não vê sintomas de B';
  assert (select count(*) from pesos where paciente_id = '00000000-0000-0000-0000-0000000000e2') = 0, 'O não vê pesos de B';
  assert (select count(*) from agua where paciente_id = '00000000-0000-0000-0000-0000000000e2') = 0, 'O não vê água de B';
end $$;
select tests.espera_erro($q$insert into aplicacoes (paciente_id, aplicada_em, dose_texto, local)
  values ('00000000-0000-0000-0000-0000000000e1', now(), '1 mg', 'coxa_esq')$q$, 'row-level security');
select tests.espera_erro($q$insert into agua (paciente_id, ml) values ('00000000-0000-0000-0000-0000000000e1', 100)$q$, 'row-level security');
-- inserir "como si mesmo" passa na RLS mas falha na FK: O não tem linha em pacientes
select tests.espera_erro($q$insert into agua (paciente_id, ml) values (auth.uid(), 100)$q$, 'foreign key');
update pesos set peso_kg = 1;
update aplicacoes set dose_texto = 'adulterada';
update sintomas set nota = 'adulterada';
delete from agua;
delete from pesos;
delete from aplicacoes;
delete from sintomas;
reset role;
do $$ begin
  assert (select count(*) from pesos where peso_kg = 1) = 0, 'update de O em pesos afeta 0 linhas';
  assert (select count(*) from aplicacoes where dose_texto = 'adulterada') = 0, 'update de O em aplicacoes afeta 0 linhas';
  assert (select count(*) from sintomas where nota = 'adulterada') = 0, 'update de O em sintomas afeta 0 linhas';
  assert (select count(*) from agua) = 4, 'delete de O em agua afeta 0 linhas';
  assert (select count(*) from pesos) = 4, 'delete de O em pesos afeta 0 linhas';
  assert (select count(*) from aplicacoes) = 3, 'delete de O em aplicacoes afeta 0 linhas';
  assert (select count(*) from sintomas) = 3, 'delete de O em sintomas afeta 0 linhas';
end $$;

-- ===== Anônimo não lê nada =====
set local role anon;
select set_config('request.jwt.claim.sub', '', true);
do $$ begin
  assert (select count(*) from aplicacoes) = 0 and (select count(*) from sintomas) = 0
     and (select count(*) from pesos) = 0 and (select count(*) from agua) = 0, 'anônimo não vê registros';
end $$;
reset role;

rollback;
