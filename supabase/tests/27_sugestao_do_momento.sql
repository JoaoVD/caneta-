begin;

-- sugestao_do_momento(p_estado, p_agora): uma ideia de refeição para agora,
-- conforme como a pessoa está, a hora e as preferências dela.

-- Hoje (data local de São Paulo) às [hora]h, para não depender do relógio.
create function tests.hoje_as(p_hora int) returns timestamptz language sql as $$
  select ((now() at time zone 'America/Sao_Paulo')::date + make_interval(hours => p_hora))
         at time zone 'America/Sao_Paulo'
$$;
grant execute on function tests.hoje_as(int) to authenticated;

insert into public.receitas
  (codigo, nome, momentos, padroes, alergenos, economica, leve, porcao, ingredientes, preparo, minutos, proteina_g, status)
values
  ('frango', 'Frango, arroz e feijão', '{almoco,jantar}', '{onivoro}', '{}', true, false, '1 prato', '["Frango"]', 'Preparo', 20, 32, 'revisado'),
  ('omelete', 'Omelete com queijo', '{cafe,lanche,jantar}', '{onivoro,vegetariano}', '{ovo,leite,lactose}', true, false, '1 porção', '["Ovos"]', 'Preparo', 10, 18, 'revisado'),
  ('vitamina', 'Vitamina com pasta de amendoim', '{cafe,lanche}', '{onivoro,vegetariano}', '{amendoim}', true, true, '1 copo', '["Banana"]', 'Preparo', 5, 12, 'revisado'),
  ('iogurte', 'Iogurte natural com aveia', '{cafe,lanche}', '{onivoro,vegetariano}', '{leite,lactose}', true, true, '1 pote', '["Iogurte"]', 'Preparo', 3, 9, 'revisado'),
  ('tapioca', 'Tapioca com ovo', '{cafe}', '{onivoro,vegetariano}', '{ovo}', true, false, '1 unidade', '["Goma"]', 'Preparo', 10, 6, 'revisado'),
  ('sopa', 'Sopa de legumes com frango', '{almoco,jantar}', '{onivoro}', '{}', true, true, '1 tigela', '["Frango"]', 'Preparo', 30, 15, 'revisado'),
  ('caro', 'Salmão grelhado', '{almoco}', '{onivoro}', '{peixe}', false, false, '1 prato', '["Salmão"]', 'Preparo', 25, 40, 'revisado'),
  ('rascunho', 'Ainda em revisão', '{almoco,cafe}', '{onivoro}', '{}', true, true, '1 prato', '["X"]', 'Preparo', 5, 50, 'rascunho');

-- A: premium, onívora, orçamento econômico. B: gratuito, orçamento livre.
-- C: sem preferências. O: conta sem cadastro de paciente.
select tests.criar_usuario('aaaaaaaa-0000-0000-0000-000000000001', 'a@x.com', 'paciente', 'Ana');
select tests.criar_usuario('aaaaaaaa-0000-0000-0000-000000000002', 'b@x.com', 'paciente', 'Bia');
select tests.criar_usuario('aaaaaaaa-0000-0000-0000-000000000003', 'c@x.com', 'paciente', 'Caio');
select tests.criar_usuario('aaaaaaaa-0000-0000-0000-000000000004', 'o@x.com', 'paciente', 'Outra');
insert into public.pacientes (id, data_nascimento, sexo, altura_cm) values
  ('aaaaaaaa-0000-0000-0000-000000000001', '1985-05-03', 'feminino', 165),
  ('aaaaaaaa-0000-0000-0000-000000000002', '1985-05-03', 'feminino', 165),
  ('aaaaaaaa-0000-0000-0000-000000000003', '1985-05-03', 'masculino', 175);
insert into public.preferencias (paciente_id, padrao_alimentar, orcamento, refeicoes_por_dia) values
  ('aaaaaaaa-0000-0000-0000-000000000001', 'onivoro', 'economico', 4),
  ('aaaaaaaa-0000-0000-0000-000000000002', 'onivoro', 'livre', 4);

create function tests.codigos(p jsonb) returns text[] language sql as $$
  select coalesce(array_agg(e ->> 'codigo' order by n), '{}')
    from jsonb_array_elements(p -> 'sugestoes') with ordinality x(e, n)
$$;
grant execute on function tests.codigos(jsonb) to authenticated;

-- ===== A (premium) =====
select tests.como('aaaaaaaa-0000-0000-0000-000000000001');
set local role authenticated;
select public.iniciar_teste_gratis();

do $$
declare r jsonb;
begin
  -- com fome ao meio-dia: almoço, mais proteína primeiro; sem o caro (econômico) nem rascunho
  r := public.sugestao_do_momento('com_fome', tests.hoje_as(12));
  assert r ->> 'momento' = 'almoco', r;
  assert (r ->> 'premium')::boolean;
  assert (r ->> 'preferencias')::boolean;
  assert tests.codigos(r) = '{frango,sopa}', tests.codigos(r);
  assert r -> 'sugestoes' -> 0 ->> 'nome' = 'Frango, arroz e feijão';
  assert (r -> 'sugestoes' -> 0 ->> 'proteina_g')::int = 32;
  assert r -> 'sugestoes' -> 0 ? 'porcao' and r -> 'sugestoes' -> 0 ? 'ingredientes'
     and r -> 'sugestoes' -> 0 ? 'preparo' and r -> 'sugestoes' -> 0 ? 'minutos';
  assert not (r -> 'sugestoes' -> 0 ? 'status');

  -- enjoada ao meio-dia: só receitas leves
  r := public.sugestao_do_momento('enjoo', tests.hoje_as(12));
  assert tests.codigos(r) = '{sopa}', tests.codigos(r);

  -- enjoada às 8h: café da manhã leve
  r := public.sugestao_do_momento('enjoo', tests.hoje_as(8));
  assert r ->> 'momento' = 'cafe';
  assert tests.codigos(r) = '{vitamina,iogurte}', tests.codigos(r);

  -- sem fome segue a mesma regra de leveza
  r := public.sugestao_do_momento('sem_fome', tests.hoje_as(8));
  assert tests.codigos(r) = '{vitamina,iogurte}', tests.codigos(r);

  -- bem às 8h: premium recebe todas as opções do café
  r := public.sugestao_do_momento('bem', tests.hoje_as(8));
  assert tests.codigos(r) = '{omelete,vitamina,iogurte,tapioca}', tests.codigos(r);

  -- 23h é ceia, que não tem receita: vai para o momento mais próximo com opção
  r := public.sugestao_do_momento('bem', tests.hoje_as(23));
  assert r ->> 'momento' = 'jantar', r;
  assert tests.codigos(r) = '{frango,omelete,sopa}', tests.codigos(r);

  -- 10h30 é lanche da manhã, também sem receita: vai ao lanche ou ao café
  r := public.sugestao_do_momento('bem', tests.hoje_as(10) + interval '30 minutes');
  assert r ->> 'momento' in ('cafe', 'lanche'), r;
end $$;

-- alergia a amendoim tira a vitamina; restrição desconhecida não sugere nada
update public.preferencias set restricoes = '{alergia:amendoim}' where paciente_id = auth.uid();
do $$ begin
  assert tests.codigos(public.sugestao_do_momento('enjoo', tests.hoje_as(8))) = '{iogurte}';
end $$;
update public.preferencias set restricoes = '{alergia:fruta desconhecida}' where paciente_id = auth.uid();
do $$
declare r jsonb := public.sugestao_do_momento('enjoo', tests.hoje_as(8));
begin
  assert (r ->> 'restricao_desconhecida')::boolean;
  assert jsonb_array_length(r -> 'sugestoes') = 0;
end $$;
update public.preferencias set restricoes = '{}' where paciente_id = auth.uid();

-- o que já comeu como sugerido hoje sai da lista e entra na proteína do dia
insert into public.registros_refeicao (paciente_id, dia, momento, resultado, receita_codigo, proteina_g, atualizado_em)
values (auth.uid(), (now() at time zone 'America/Sao_Paulo')::date, 'cafe', 'sugerida', 'frango', 32, now()),
       (auth.uid(), (now() at time zone 'America/Sao_Paulo')::date, 'lanche', 'outra', null, 10, now());
do $$
declare r jsonb := public.sugestao_do_momento('com_fome', tests.hoje_as(12));
begin
  assert tests.codigos(r) = '{sopa}', tests.codigos(r);
  assert (r ->> 'proteina_hoje')::int = 42, r ->> 'proteina_hoje';
  assert jsonb_array_length(r -> 'registros_hoje') = 2;
  assert r -> 'registros_hoje' -> 0 ? 'momento' and r -> 'registros_hoje' -> 0 ? 'atualizado_em'
     and not (r -> 'registros_hoje' -> 0 ? 'paciente_id');
  assert r ? 'meta_proteina';
end $$;

-- estado inválido
select tests.espera_erro($q$select public.sugestao_do_momento('feliz')$q$, 'estado inválido');
select tests.espera_erro($q$select public.sugestao_do_momento(null)$q$, 'estado inválido');
reset role;

-- ===== B (gratuito): as 3 melhores, nada da proteína de A =====
select tests.como('aaaaaaaa-0000-0000-0000-000000000002');
set local role authenticated;
do $$
declare r jsonb := public.sugestao_do_momento('bem', tests.hoje_as(8));
begin
  assert not (r ->> 'premium')::boolean;
  assert tests.codigos(r) = '{omelete,vitamina,iogurte}', tests.codigos(r);
  assert (r ->> 'proteina_hoje')::int = 0;
  assert jsonb_array_length(r -> 'registros_hoje') = 0;
end $$;
-- B não lê o catálogo direto (continua só Premium)
do $$ begin assert (select count(*) from public.receitas) = 0; end $$;
reset role;

-- ===== C sem preferências =====
select tests.como('aaaaaaaa-0000-0000-0000-000000000003');
set local role authenticated;
do $$
declare r jsonb := public.sugestao_do_momento('bem', tests.hoje_as(12));
begin
  assert not (r ->> 'preferencias')::boolean;
  assert jsonb_array_length(r -> 'sugestoes') = 0;
end $$;
reset role;

-- ===== conta sem cadastro de paciente e anônimo =====
select tests.como('aaaaaaaa-0000-0000-0000-000000000004');
set local role authenticated;
select tests.espera_erro($q$select public.sugestao_do_momento('bem')$q$, 'conclua seu cadastro');
reset role;
select set_config('request.jwt.claim.sub', '', true);
set local role authenticated;
select tests.espera_erro($q$select public.sugestao_do_momento('bem')$q$, 'faça login para continuar');
reset role;
set local role anon;
select tests.espera_erro($q$select public.sugestao_do_momento('bem')$q$, 'permission denied');
reset role;

rollback;
