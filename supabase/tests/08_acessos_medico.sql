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


-- ===== hash_titular =====
do $$ begin
  assert length(public.hash_titular('00000000-0000-0000-0000-0000000000e1')) = 64, 'hash tem 64 caracteres';
  assert public.hash_titular('00000000-0000-0000-0000-0000000000e1') = public.hash_titular('00000000-0000-0000-0000-0000000000e1'), 'hash estável';
  assert public.hash_titular('00000000-0000-0000-0000-0000000000e1') <> public.hash_titular('00000000-0000-0000-0000-0000000000e2'), 'hash difere por titular';
  assert public.hash_titular(null) is null, 'hash de null é null';
end $$;

-- ===== M (vinculado) registra acesso =====
select tests.como('00000000-0000-0000-0000-0000000000e3');
set local role authenticated;
select registrar_acesso('00000000-0000-0000-0000-0000000000e1', 'ficha');
select registrar_acesso('00000000-0000-0000-0000-0000000000e1', 'exportacao');
do $$ begin
  assert (select count(*) from acessos_medico) = 2, 'M vê os próprios acessos';
end $$;
-- M não está vinculado a B
select tests.espera_erro($q$select registrar_acesso('00000000-0000-0000-0000-0000000000e2', 'ficha')$q$, 'sem vínculo ativo com o paciente');
-- escrita direta barrada
select tests.espera_erro($q$insert into acessos_medico (medico_id, paciente_id, titular_hash, recurso)
  values (auth.uid(), '00000000-0000-0000-0000-0000000000e1', 'x', 'ficha')$q$, 'permission denied');
select tests.espera_erro($q$update acessos_medico set recurso = 'ficha'$q$, 'permission denied');
select tests.espera_erro($q$delete from acessos_medico$q$, 'permission denied');
reset role;

do $$ begin
  assert (select count(*) from acessos_medico) = 2, 'tentativa negada não grava';
  assert (select titular_hash from acessos_medico limit 1) = public.hash_titular('00000000-0000-0000-0000-0000000000e1'), 'grava hash do titular';
  assert (select medico_id from acessos_medico limit 1) = '00000000-0000-0000-0000-0000000000e3', 'grava o médico';
end $$;

-- ===== Paciente A vê o registro com o nome do recurso =====
select tests.como('00000000-0000-0000-0000-0000000000e1');
set local role authenticated;
do $$ begin
  assert (select count(*) from acessos_medico) = 2, 'A vê os acessos aos próprios dados';
  assert (select count(*) from acessos_medico where recurso::text = 'ficha') = 1, 'A vê o recurso ficha';
  assert (select count(*) from acessos_medico where recurso::text = 'exportacao') = 1, 'A vê o recurso exportacao';
end $$;
select tests.espera_erro($q$insert into acessos_medico (medico_id, paciente_id, titular_hash, recurso)
  values (null, auth.uid(), 'x', 'ficha')$q$, 'permission denied');
select tests.espera_erro($q$select registrar_acesso(auth.uid(), 'ficha')$q$, 'sem vínculo ativo com o paciente');
reset role;

-- ===== B não vê acessos aos dados de A =====
select tests.como('00000000-0000-0000-0000-0000000000e2');
set local role authenticated;
do $$ begin
  assert (select count(*) from acessos_medico) = 0, 'B vê 0 acessos de A';
end $$;
reset role;

-- ===== Q (outro médico) não vê acessos de M; depois de rejeitado, não registra =====
select tests.como('00000000-0000-0000-0000-0000000000e4');
set local role authenticated;
do $$ begin
  assert (select count(*) from acessos_medico) = 0, 'Q não vê acessos de M';
end $$;
select registrar_acesso('00000000-0000-0000-0000-0000000000e1', 'relatorio_mensal');
do $$ begin
  assert (select count(*) from acessos_medico) = 1, 'Q vê só o próprio acesso';
end $$;
reset role;

select tests.como('00000000-0000-0000-0000-0000000000e5');
set local role authenticated;
select admin_verificar_medico('00000000-0000-0000-0000-0000000000e4', false);
do $$ begin
  assert (select count(*) from acessos_medico) = 3, 'admin lê tudo';
end $$;
reset role;

select tests.como('00000000-0000-0000-0000-0000000000e4');
set local role authenticated;
select tests.espera_erro($q$select registrar_acesso('00000000-0000-0000-0000-0000000000e1', 'relatorio_diario')$q$, 'sem vínculo ativo com o paciente');
reset role;

-- ===== A desvincula M: M não registra mais, mas o histórico fica =====
select tests.como('00000000-0000-0000-0000-0000000000e1');
set local role authenticated;
select desvincular_medico('00000000-0000-0000-0000-0000000000e3');
do $$ begin
  assert (select count(*) from acessos_medico) = 3, 'A mantém o histórico de acessos';
end $$;
reset role;
select tests.como('00000000-0000-0000-0000-0000000000e3');
set local role authenticated;
select tests.espera_erro($q$select registrar_acesso('00000000-0000-0000-0000-0000000000e1', 'ficha')$q$, 'sem vínculo ativo com o paciente');
reset role;

-- ===== Anônimo =====
set local role anon;
select set_config('request.jwt.claim.sub', '', true);
select tests.espera_erro($q$select count(*) from acessos_medico$q$, 'permission denied');
select tests.espera_erro($q$select registrar_acesso('00000000-0000-0000-0000-0000000000e1', 'ficha')$q$, 'permission denied');
reset role;

rollback;
