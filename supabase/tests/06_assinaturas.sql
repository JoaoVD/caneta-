begin;

-- ===== Setup: pacientes A (e1) e B (e2), contas O (e3) e Q (e4) sem cadastro de paciente =====
select tests.criar_usuario('00000000-0000-0000-0000-0000000000e1', 'a@x.com', 'paciente', 'Paula');
select tests.criar_usuario('00000000-0000-0000-0000-0000000000e2', 'b@x.com', 'paciente', 'Pedro');
select tests.criar_usuario('00000000-0000-0000-0000-0000000000e3', 'o@x.com', 'paciente', 'Outra Conta');
select tests.criar_usuario('00000000-0000-0000-0000-0000000000e4', 'o2@x.com', 'paciente', 'Mais Uma');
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

-- ===== precos: leitura pública e valores do seed =====
set local role anon;
select set_config('request.jwt.claim.sub', '', true);
do $$ begin
  assert (select count(*) from precos) = 3, 'anon lê os 3 preços';
  assert (select valor_centavos from precos where plano = 'mensal') = 2990, 'mensal 2990';
  assert (select meses from precos where plano = 'mensal') = 1, 'mensal 1 mês';
  assert (select valor_centavos from precos where plano = 'trimestral') = 7490, 'trimestral 7490';
  assert (select meses from precos where plano = 'trimestral') = 3, 'trimestral 3 meses';
  assert (select valor_centavos from precos where plano = 'anual') = 23990, 'anual 23990';
  assert (select meses from precos where plano = 'anual') = 12, 'anual 12 meses';
end $$;
-- anon não altera preços (RLS: nenhuma linha afetada)
update precos set valor_centavos = 1;
do $$ begin
  assert (select valor_centavos from precos where plano = 'mensal') = 2990, 'anon não alterou preço';
end $$;
reset role;

-- anon não inicia teste grátis
set local role anon;
select tests.espera_erro('select iniciar_teste_gratis()', 'permission denied');
reset role;

-- ===== Paciente sem assinatura =====
select tests.como('00000000-0000-0000-0000-0000000000e1');
set local role authenticated;
do $$ begin
  assert e_premium(auth.uid()) = false, 'sem assinatura não é premium';
end $$;

-- paciente não escreve em assinaturas
select tests.espera_erro($q$insert into assinaturas (paciente_id, plano, origem, status, valida_ate)
  values (auth.uid(), 'anual', 'gateway', 'ativa', now() + interval '1 year')$q$, 'row-level security');
reset role;

-- ===== Teste grátis =====
select tests.como('00000000-0000-0000-0000-0000000000e1');
set local role authenticated;
select set_config('t.ate', iniciar_teste_gratis()::text, false);
do $$ begin
  assert current_setting('t.ate')::timestamptz between now() + interval '7 days' - interval '1 minute'
     and now() + interval '7 days' + interval '1 minute', 'valida_ate ≈ 7 dias';
  assert e_premium(auth.uid()) = true, 'premium após o teste';
  assert (select count(*) from assinaturas) = 1, 'uma assinatura';
  assert (select origem from assinaturas) = 'teste_gratis' and (select plano from assinaturas) is null
     and (select status from assinaturas) = 'ativa', 'linha do teste correta';
  assert (select teste_gratis_usado from pacientes where id = auth.uid()), 'marcou teste_gratis_usado';
end $$;
select tests.espera_erro('select iniciar_teste_gratis()', 'teste grátis já utilizado');
reset role;

-- ===== Conta sem cadastro de paciente não inicia teste =====
select tests.como('00000000-0000-0000-0000-0000000000e3');
set local role authenticated;
select tests.espera_erro('select iniciar_teste_gratis()', 'apenas pacientes iniciam o teste grátis');
-- ===== Ninguém consulta o premium de outra pessoa =====
do $$ begin
  assert e_premium('00000000-0000-0000-0000-0000000000e1') = false, 'O não vê premium de A';
  assert e_premium('00000000-0000-0000-0000-0000000000e2') = false, 'O não vê premium de B';
  assert (select count(*) from assinaturas) = 0, 'O não lê assinaturas alheias';
end $$;
reset role;

select tests.como('00000000-0000-0000-0000-0000000000e4');
set local role authenticated;
do $$ begin
  assert e_premium('00000000-0000-0000-0000-0000000000e1') = false, 'Q não vê premium de A';
end $$;
reset role;

-- ===== B não lê assinaturas de A, nem consulta e_premium de A =====
select tests.como('00000000-0000-0000-0000-0000000000e2');
set local role authenticated;
do $$ begin
  assert (select count(*) from assinaturas) = 0, 'B não lê assinaturas de A';
  assert e_premium('00000000-0000-0000-0000-0000000000e1') = false, 'B não consulta premium de A';
end $$;
reset role;

-- ===== Expirada / tolerância (inseridas como superusuário) =====
update assinaturas set valida_ate = now() - interval '1 day' where paciente_id = '00000000-0000-0000-0000-0000000000e1';
select tests.como('00000000-0000-0000-0000-0000000000e1');
set local role authenticated;
do $$ begin assert e_premium(auth.uid()) = false, 'valida_ate no passado: false'; end $$;
reset role;

insert into assinaturas (paciente_id, plano, origem, status, valida_ate)
  values ('00000000-0000-0000-0000-0000000000e1', 'mensal', 'gateway', 'tolerancia', now() + interval '2 days');
select tests.como('00000000-0000-0000-0000-0000000000e1');
set local role authenticated;
do $$ begin assert e_premium(auth.uid()) = true, 'tolerância válida: true'; end $$;
reset role;

update assinaturas set status = 'cancelada' where status = 'tolerancia';
select tests.como('00000000-0000-0000-0000-0000000000e1');
set local role authenticated;
do $$ begin assert e_premium(auth.uid()) = false, 'cancelada: false'; end $$;
reset role;

-- ===== Assinatura paga exige plano =====
select tests.espera_erro($q$insert into assinaturas (paciente_id, origem, status, valida_ate)
  values ('00000000-0000-0000-0000-0000000000e2', 'gateway', 'ativa', now() + interval '1 day')$q$, 'check');

rollback;
