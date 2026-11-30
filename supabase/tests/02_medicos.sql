begin;
select tests.criar_usuario('00000000-0000-0000-0000-0000000000b1', 'p@x.com', 'paciente', 'Paula');
select tests.criar_usuario('00000000-0000-0000-0000-0000000000b2', 'm@x.com', 'medico', 'Ana Ribeiro');
select tests.criar_usuario('00000000-0000-0000-0000-0000000000b3', 'a@x.com', 'paciente', 'Admin');
select tests.criar_usuario('00000000-0000-0000-0000-0000000000b4', 'j@x.com', 'medico', 'José Álvares');
update perfis set papel='admin' where id='00000000-0000-0000-0000-0000000000b3';

-- médico insere a própria linha (tenta se auto-verificar)
select tests.como('00000000-0000-0000-0000-0000000000b2');
set local role authenticated;
insert into medicos (id, crm, uf, especialidade, status, verificado_em, codigo)
values (auth.uid(), '12345', 'SP', 'Endocrinologia', 'verificado', now(), 'DR-FAKE-0000');
do $$ begin
  assert (select codigo from medicos where id=auth.uid()) ~ '^DR-[A-Z]{1,8}-[0-9]{4}$', 'formato do código';
  assert (select codigo from medicos where id=auth.uid()) like 'DR-ANA-%', 'código começa com DR-ANA-';
  assert (select status from medicos where id=auth.uid()) = 'pendente', 'status pendente';
  assert (select verificado_em from medicos where id=auth.uid()) is null, 'verificado_em nulo';
end $$;
select tests.espera_erro($q$update medicos set status='verificado' where id=auth.uid()$q$, 'apenas o admin altera status e código');
select tests.espera_erro($q$update medicos set codigo='DR-X-1111' where id=auth.uid()$q$, 'apenas o admin altera status e código');
update medicos set celular='11999990000' where id=auth.uid();
select tests.espera_erro($q$select admin_verificar_medico(auth.uid(), true)$q$, 'apenas admin');
delete from medicos where id=auth.uid();
reset role;
do $$ begin
  assert (select count(*) from medicos) = 1, 'sem policy de delete: linha permanece';
  assert (select celular from medicos where id='00000000-0000-0000-0000-0000000000b2') = '11999990000';
end $$;

-- paciente não insere em medicos
select tests.como('00000000-0000-0000-0000-0000000000b1');
set local role authenticated;
select tests.espera_erro($q$insert into medicos (id, crm, uf, especialidade) values (auth.uid(), '1', 'SP', 'x')$q$, 'perfil não é de médico');
do $$ begin assert (select count(*) from medicos) = 0, 'paciente não vê médicos (sem vínculo)'; end $$;
reset role;

-- médico não insere linha de outro
select tests.como('00000000-0000-0000-0000-0000000000b4');
set local role authenticated;
select tests.espera_erro($q$insert into medicos (id, crm, uf, especialidade) values ('00000000-0000-0000-0000-0000000000b2', '9', 'RJ', 'x')$q$, 'row-level security');
insert into medicos (id, crm, uf, especialidade) values (auth.uid(), '777', 'RJ', 'Clínica');
do $$ begin
  assert (select codigo from medicos where id=auth.uid()) like 'DR-JOSE-%', 'acento removido';
  assert (select codigo from medicos where id=auth.uid()) ~ '^DR-[A-Z]{1,8}-[0-9]{4}$';
  assert (select count(*) from medicos) = 1, 'médico vê só a própria linha';
end $$;
reset role;

-- admin aprova e recusa
select tests.como('00000000-0000-0000-0000-0000000000b3');
set local role authenticated;
do $$ begin assert (select count(*) from medicos) = 2, 'admin vê todos'; end $$;
select admin_verificar_medico('00000000-0000-0000-0000-0000000000b2', true);
select admin_verificar_medico('00000000-0000-0000-0000-0000000000b4', false);
do $$ begin
  assert (select status from medicos where id='00000000-0000-0000-0000-0000000000b2') = 'verificado';
  assert (select verificado_em from medicos where id='00000000-0000-0000-0000-0000000000b2') is not null;
  assert (select status from medicos where id='00000000-0000-0000-0000-0000000000b4') = 'recusado';
  assert (select verificado_em from medicos where id='00000000-0000-0000-0000-0000000000b4') is not null;
end $$;
select tests.espera_erro($q$select admin_verificar_medico('00000000-0000-0000-0000-0000000000ff', true)$q$, 'médico não encontrado');
reset role;

-- crm/uf alterados após aprovação voltam para pendente
select tests.como('00000000-0000-0000-0000-0000000000b2');
set local role authenticated;
update medicos set especialidade='Cardiologia' where id=auth.uid();
do $$ begin
  assert (select status from medicos where id=auth.uid()) = 'verificado', 'especialidade não afeta verificação';
  assert (select verificado_em from medicos where id=auth.uid()) is not null;
end $$;
update medicos set crm='54321' where id=auth.uid();
do $$ begin
  assert (select status from medicos where id=auth.uid()) = 'pendente', 'crm alterado volta a pendente';
  assert (select verificado_em from medicos where id=auth.uid()) is null;
  assert (select codigo from medicos where id=auth.uid()) like 'DR-ANA-%', 'codigo mantido';
end $$;
reset role;
rollback;
