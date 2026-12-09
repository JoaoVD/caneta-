begin;

-- Foto do prato: tabela de alimentos da TACO, limite de fotos do gratuito e
-- cálculo da proteína dos itens reconhecidos.

select tests.criar_usuario('bbbbbbbb-0000-0000-0000-000000000001', 'premium@x.com', 'paciente', 'Pri');
select tests.criar_usuario('bbbbbbbb-0000-0000-0000-000000000002', 'gratis@x.com', 'paciente', 'Gil');
select tests.criar_usuario('bbbbbbbb-0000-0000-0000-000000000003', 'sem@x.com', 'paciente', 'Sem cadastro');
insert into public.pacientes (id, data_nascimento, sexo, altura_cm) values
  ('bbbbbbbb-0000-0000-0000-000000000001', '1985-05-03', 'feminino', 165),
  ('bbbbbbbb-0000-0000-0000-000000000002', '1985-05-03', 'masculino', 175);

-- ===== alimentos: referência da TACO, leitura para quem está logado =====
do $$ begin
  assert (select count(*) from public.alimentos) = 41, 'os 41 alimentos da TACO usados nas receitas';
  assert (select proteina_100g from public.alimentos where codigo = 'frango') = 32.0;
  assert (select nome from public.alimentos where codigo = 'carioca') = 'feijão carioca cozido';
  assert (select item_taco from public.alimentos where codigo = 'arroz') = 3;
  assert (select valor from public.parametros where chave = 'fotos_prato_semana_gratis') = 3;
end $$;

select tests.como('bbbbbbbb-0000-0000-0000-000000000002');
set local role authenticated;
do $$ begin assert (select count(*) from public.alimentos) = 41, 'logado lê a tabela'; end $$;
select tests.espera_erro($q$update public.alimentos set proteina_100g = 99$q$, 'permission denied');
select tests.espera_erro($q$insert into public.analises_prato (paciente_id) values (auth.uid())$q$, 'permission denied');
reset role;
set local role anon;
select tests.espera_erro($q$select count(*) from public.alimentos$q$, 'permission denied');
reset role;

-- ===== proteína dos itens =====
select tests.como('bbbbbbbb-0000-0000-0000-000000000002');
set local role authenticated;
do $$
declare r jsonb;
begin
  r := public.proteina_dos_itens('[
    {"codigo": "frango", "nome": "Frango grelhado", "gramas": 120, "proteina_g_ia": 20},
    {"codigo": "arroz", "nome": "Arroz", "gramas": 150, "proteina_g_ia": 9},
    {"codigo": null, "nome": "Farofa", "gramas": 30, "proteina_g_ia": 1.5},
    {"codigo": "nao-existe", "nome": "Molho", "gramas": 20, "proteina_g_ia": 0.4}
  ]'::jsonb);
  -- conhecido: gramas x proteína por 100 g da TACO
  assert r -> 0 ->> 'fonte' = 'taco' and (r -> 0 ->> 'proteina_g')::numeric = 38.4, r -> 0;
  assert (r -> 0 ->> 'proteina_100g')::numeric = 32.0;
  assert (r -> 1 ->> 'proteina_g')::numeric = 3.8, r -> 1;
  -- desconhecido: vale a estimativa da IA, como estimativa
  assert r -> 2 ->> 'fonte' = 'ia' and (r -> 2 ->> 'proteina_g')::numeric = 1.5, r -> 2;
  assert (r -> 2 ->> 'proteina_100g')::numeric = 5.0, r -> 2;
  assert r -> 3 ->> 'fonte' = 'ia' and r -> 3 ->> 'codigo' is null, r -> 3;
  -- nome e gramas seguem
  assert r -> 2 ->> 'nome' = 'Farofa' and (r -> 2 ->> 'gramas')::numeric = 30;
end $$;
-- valores fora do razoável viram erro
select tests.espera_erro($q$select public.proteina_dos_itens('[{"nome": "x", "gramas": 5000, "proteina_g_ia": 1}]')$q$, 'itens inválidos');
select tests.espera_erro($q$select public.proteina_dos_itens('[{"nome": "x", "gramas": -1, "proteina_g_ia": 1}]')$q$, 'itens inválidos');
select tests.espera_erro($q$select public.proteina_dos_itens('{"nome": "x"}')$q$, 'itens inválidos');
reset role;

-- ===== consentimento próprio para enviar a foto =====
select tests.como('bbbbbbbb-0000-0000-0000-000000000002');
set local role authenticated;
select tests.espera_erro($q$select public.reservar_analise_prato()$q$, 'aceite o envio da foto');
select public.registrar_consentimento('analise_foto', 'foto-2026-12-09');
do $$ begin
  assert (select count(*) from public.consentimentos where finalidade = 'analise_foto' and revogado_em is null) = 1;
end $$;
reset role;

-- ===== limite do gratuito: 3 por 7 dias =====
select tests.como('bbbbbbbb-0000-0000-0000-000000000002');
set local role authenticated;
do $$
declare r jsonb;
begin
  r := public.reservar_analise_prato();
  assert (r ->> 'permitido')::boolean and (r ->> 'restantes')::int = 2 and not (r ->> 'premium')::boolean, r;
  r := public.reservar_analise_prato();
  assert (r ->> 'restantes')::int = 1, r;
  r := public.reservar_analise_prato();
  assert (r ->> 'permitido')::boolean and (r ->> 'restantes')::int = 0, r;
  r := public.reservar_analise_prato();
  assert not (r ->> 'permitido')::boolean and (r ->> 'restantes')::int = 0, r;
  -- recusada não conta
  assert (select count(*) from public.analises_prato) = 3, 'a pessoa vê as próprias análises';
  -- uma semana depois, libera de novo
  r := public.reservar_analise_prato(now() + interval '7 days 1 minute');
  assert (r ->> 'permitido')::boolean, r;
end $$;
-- só datas: nada de foto ou resultado guardado
do $$ begin
  assert (select array_agg(column_name::text order by column_name) from information_schema.columns
           where table_schema = 'public' and table_name = 'analises_prato')
         = '{criado_em,id,paciente_id}', 'analises_prato guarda só quem e quando';
end $$;
reset role;

-- ===== premium: sem limite =====
select tests.como('bbbbbbbb-0000-0000-0000-000000000001');
set local role authenticated;
select public.iniciar_teste_gratis();
select public.registrar_consentimento('analise_foto', 'foto-2026-12-09');
do $$
declare r jsonb;
begin
  for i in 1..5 loop
    r := public.reservar_analise_prato();
  end loop;
  assert (r ->> 'permitido')::boolean and (r ->> 'premium')::boolean and r ->> 'restantes' is null, r;
  -- e não vê as análises do gratuito
  assert (select count(*) from public.analises_prato) = 5;
end $$;
reset role;

-- ===== consentimento revogado bloqueia de novo =====
update public.consentimentos set revogado_em = now()
 where usuario_id = 'bbbbbbbb-0000-0000-0000-000000000001' and finalidade = 'analise_foto';
select tests.como('bbbbbbbb-0000-0000-0000-000000000001');
set local role authenticated;
select tests.espera_erro($q$select public.reservar_analise_prato()$q$, 'aceite o envio da foto');
reset role;

-- ===== sem cadastro, sem login, anônimo =====
select tests.como('bbbbbbbb-0000-0000-0000-000000000003');
set local role authenticated;
select tests.espera_erro($q$select public.reservar_analise_prato()$q$, 'conclua seu cadastro');
reset role;
select set_config('request.jwt.claim.sub', '', true);
set local role authenticated;
select tests.espera_erro($q$select public.reservar_analise_prato()$q$, 'faça login para continuar');
reset role;
set local role anon;
select tests.espera_erro($q$select public.reservar_analise_prato()$q$, 'permission denied');
select tests.espera_erro($q$select public.proteina_dos_itens('[]')$q$, 'permission denied');
reset role;

-- ===== exclusão de conta leva as análises =====
select tests.como('bbbbbbbb-0000-0000-0000-000000000002');
set local role authenticated;
select public.excluir_minha_conta('EXCLUIR');
reset role;
do $$ begin
  assert (select count(*) from public.analises_prato
           where paciente_id = 'bbbbbbbb-0000-0000-0000-000000000002') = 0;
end $$;

rollback;
