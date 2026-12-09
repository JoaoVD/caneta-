begin;
select tests.criar_usuario('00000000-0000-0000-0000-0000000000a1', 'p@x.com', 'paciente', 'Paula');
select tests.criar_usuario('00000000-0000-0000-0000-0000000000a2', 'm@x.com', 'medico', 'Ana');
select tests.criar_usuario('00000000-0000-0000-0000-0000000000a3', 'h@x.com', 'admin', 'Hacker');
do $$ begin
  assert (select papel from perfis where id='00000000-0000-0000-0000-0000000000a3') = 'paciente', 'cadastro nunca cria admin';
  assert (select papel from perfis where id='00000000-0000-0000-0000-0000000000a2') = 'paciente', 'não existe mais papel de médico';
end $$;
insert into auth.users (id, email, raw_user_meta_data) values
  ('00000000-0000-0000-0000-0000000000a4', 'g@x.com', '{"full_name":"Gabi Google"}'),
  ('00000000-0000-0000-0000-0000000000a5', 'a@x.com', '{"name":"Apple Ana"}');
do $$ begin
  assert (select nome from perfis where id='00000000-0000-0000-0000-0000000000a4') = 'Gabi Google', 'OAuth full_name';
  assert (select nome from perfis where id='00000000-0000-0000-0000-0000000000a5') = 'Apple Ana', 'OAuth name';
end $$;
select tests.como('00000000-0000-0000-0000-0000000000a1');
set local role authenticated;
do $$ begin assert (select count(*) from perfis) = 1, 'paciente vê só o próprio perfil'; end $$;
select tests.espera_erro($q$update perfis set papel='admin' where id=auth.uid()$q$, 'papel não pode ser alterado');
update perfis set nome = 'Paula S.' where id = auth.uid();
reset role;
do $$ begin assert (select nome from perfis where id='00000000-0000-0000-0000-0000000000a1') = 'Paula S.'; end $$;
update perfis set papel='admin' where id='00000000-0000-0000-0000-0000000000a3';
select tests.como('00000000-0000-0000-0000-0000000000a3');
set local role authenticated;
do $$ begin assert (select count(*) from perfis) = 5, 'admin vê todos os perfis'; end $$;
update perfis set papel='paciente' where id=auth.uid();
reset role;
do $$ begin assert (select papel from perfis where id='00000000-0000-0000-0000-0000000000a3') = 'paciente', 'admin passa pelo guard de papel'; end $$;
rollback;
