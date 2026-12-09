begin;
select tests.criar_usuario('00000000-0000-0000-0000-0000000000c1', 'p1@x.com', 'paciente', 'Paula');
select tests.criar_usuario('00000000-0000-0000-0000-0000000000c2', 'p2@x.com', 'paciente', 'Pedro');
select tests.criar_usuario('00000000-0000-0000-0000-0000000000c3', 'adm@x.com', 'paciente', 'Ana Admin');
select tests.criar_usuario('00000000-0000-0000-0000-0000000000c4', 'p3@x.com', 'paciente', 'Jovem');
select tests.criar_usuario('00000000-0000-0000-0000-0000000000c5', 'p4@x.com', 'paciente', 'Faz18Hoje');
select tests.criar_usuario('00000000-0000-0000-0000-0000000000c6', 'p5@x.com', 'paciente', 'Faz18Amanha');

-- paciente A: cadastro com 30 anos funciona; tenta forçar teste_gratis_usado
select tests.como('00000000-0000-0000-0000-0000000000c1');
set local role authenticated;
insert into pacientes (id, data_nascimento, sexo, altura_cm, peso_inicial_kg, teste_gratis_usado)
values (auth.uid(), (current_date - interval '30 years')::date, 'feminino', 165.5, 90.0, true);
do $$ begin
  assert (select teste_gratis_usado from pacientes where id=auth.uid()) = false, 'insert força teste_gratis_usado = false';
end $$;
select tests.espera_erro($q$update pacientes set teste_gratis_usado = true where id=auth.uid()$q$, 'campo controlado pelo sistema');
update pacientes set cintura_cm = 95.5, teste_gratis_usado = false where id=auth.uid();
do $$ begin assert (select cintura_cm from pacientes where id=auth.uid()) = 95.5; end $$;
select tests.espera_erro($q$insert into pacientes (id, data_nascimento, sexo, altura_cm) values ('00000000-0000-0000-0000-0000000000c2', '1990-01-01', 'masculino', 180)$q$, 'perfil não é de paciente');
select tests.espera_erro($q$update pacientes set altura_cm = 50 where id=auth.uid()$q$, 'check');
delete from pacientes where id=auth.uid();
reset role;
do $$ begin assert (select count(*) from pacientes) = 1, 'sem policy de delete: linha permanece'; end $$;

-- tratamentos de A
select tests.como('00000000-0000-0000-0000-0000000000c1');
set local role authenticated;
select tests.espera_erro($q$insert into tratamentos (paciente_id, medicamento, dose_texto, frequencia, horario, inicio)
  values (auth.uid(), 'Ozempic', '0,25 mg', 'semanal', '08:00', current_date)$q$, 'check');
insert into tratamentos (paciente_id, medicamento, dose_texto, frequencia, dia_semana, horario, inicio)
values (auth.uid(), 'Ozempic', '0,25 mg', 'semanal', 1, '08:00', current_date);
select tests.espera_erro($q$insert into tratamentos (paciente_id, medicamento, dose_texto, frequencia, horario, inicio)
  values (auth.uid(), 'Wegovy', '1 mg', 'diaria', '09:00', current_date)$q$, 'duplicate key');
update tratamentos set encerrado_em = current_date where paciente_id = auth.uid();
insert into tratamentos (paciente_id, medicamento, dose_texto, frequencia, horario, inicio)
values (auth.uid(), 'Wegovy', '1 mg', 'diaria', '09:00', current_date);
do $$ begin assert (select count(*) from tratamentos) = 2, 'A vê seus 2 tratamentos'; end $$;
select tests.espera_erro($q$insert into tratamentos (paciente_id, medicamento, dose_texto, frequencia, horario, inicio)
  values ('00000000-0000-0000-0000-0000000000c2', 'X', 'y', 'diaria', '09:00', current_date)$q$, 'row-level security');
reset role;

-- paciente B não vê dados de A; A não vê os de B
select tests.como('00000000-0000-0000-0000-0000000000c2');
set local role authenticated;
do $$ begin
  assert (select count(*) from pacientes) = 0, 'B não vê pacientes de A';
  assert (select count(*) from tratamentos) = 0, 'B não vê tratamentos de A';
end $$;
insert into pacientes (id, data_nascimento, sexo, altura_cm)
values (auth.uid(), '1985-05-05', 'masculino', 180);
insert into tratamentos (paciente_id, medicamento, dose_texto, frequencia, horario, inicio)
values (auth.uid(), 'Mounjaro', '2,5 mg', 'diaria', '07:00', current_date);
do $$ begin
  assert (select count(*) from pacientes) = 1, 'B vê só a própria linha';
  assert (select count(*) from tratamentos) = 1, 'B vê só o próprio tratamento';
end $$;
update tratamentos set medicamento = 'Hack' where paciente_id = '00000000-0000-0000-0000-0000000000c1';
delete from tratamentos where paciente_id = '00000000-0000-0000-0000-0000000000c1';
update pacientes set altura_cm = 200 where id = '00000000-0000-0000-0000-0000000000c1';
reset role;
do $$ begin
  assert (select count(*) from tratamentos where paciente_id='00000000-0000-0000-0000-0000000000c1') = 2, 'B não altera/apaga tratamentos de A';
  assert (select altura_cm from pacientes where id='00000000-0000-0000-0000-0000000000c1') = 165.5, 'B não altera paciente A';
end $$;
select tests.como('00000000-0000-0000-0000-0000000000c1');
set local role authenticated;
do $$ begin
  assert (select count(*) from pacientes) = 1, 'A vê só a própria linha';
  assert (select count(*) from tratamentos where medicamento = 'Mounjaro') = 0, 'A não vê tratamentos de B';
end $$;
-- A pode apagar o próprio tratamento
delete from tratamentos where paciente_id = auth.uid() and encerrado_em is not null;
do $$ begin assert (select count(*) from tratamentos) = 1; end $$;
reset role;

-- admin não vira paciente
update perfis set papel = 'admin' where id = '00000000-0000-0000-0000-0000000000c3';
select tests.como('00000000-0000-0000-0000-0000000000c3');
set local role authenticated;
select tests.espera_erro($q$insert into pacientes (id, data_nascimento, sexo, altura_cm) values (auth.uid(), '1980-01-01', 'feminino', 170)$q$, 'perfil não é de paciente');
reset role;

-- 17 anos
select tests.como('00000000-0000-0000-0000-0000000000c4');
set local role authenticated;
select tests.espera_erro(format($q$insert into pacientes (id, data_nascimento, sexo, altura_cm) values (auth.uid(), %L, 'outro', 170)$q$, (current_date - interval '17 years')::date), 'Caneta+ é para maiores de 18 anos');
reset role;

-- helper com datas fixas (independe de hoje)
do $$ begin
  assert e_maior_de_idade(date '2008-12-31', date '2026-12-30') = false, '31/12: véspera dos 18 rejeitada';
  assert e_maior_de_idade(date '2008-12-31', date '2026-12-31') = true, '31/12: faz 18 aceito';
  assert e_maior_de_idade(date '2008-02-29', date '2026-02-28') = false, '29/02: véspera rejeitada';
  assert e_maior_de_idade(date '2008-02-29', date '2026-03-01') = true, '29/02: depois aceito';
end $$;

-- fronteira: faz 18 hoje é aceito
select tests.como('00000000-0000-0000-0000-0000000000c5');
set local role authenticated;
insert into pacientes (id, data_nascimento, sexo, altura_cm) values (auth.uid(), (current_date - interval '18 years')::date, 'outro', 170);
reset role;

-- fronteira: faz 18 amanhã é rejeitado
select tests.como('00000000-0000-0000-0000-0000000000c6');
set local role authenticated;
select tests.espera_erro(format($q$insert into pacientes (id, data_nascimento, sexo, altura_cm) values (auth.uid(), %L, 'outro', 170)$q$, (current_date - interval '18 years' + interval '1 day')::date), 'Caneta+ é para maiores de 18 anos');
reset role;

-- service_role altera teste_gratis_usado
set local role service_role;
update pacientes set teste_gratis_usado = true where id = '00000000-0000-0000-0000-0000000000c1';
reset role;
do $$ begin assert (select teste_gratis_usado from pacientes where id='00000000-0000-0000-0000-0000000000c1') = true; end $$;
rollback;
