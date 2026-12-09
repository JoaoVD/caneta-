begin;
select tests.criar_usuario('cccccccc-0000-0000-0000-000000000001', 'rotina@teste.com', 'paciente', 'Paciente');
insert into public.pacientes (id, data_nascimento, sexo, altura_cm)
values ('cccccccc-0000-0000-0000-000000000001', '1985-05-03', 'feminino', 165);
insert into public.receitas (codigo, nome, momentos, padroes, porcao, ingredientes, preparo, minutos, proteina_g)
values ('rascunho', 'Rascunho', '{almoco}', '{vegano}', '1 porção', '["Feijão"]', 'Preparação de teste', 20, 12),
       ('revisada', 'Revisada', '{almoco}', '{vegano}', '1 porção', '["Lentilha"]', 'Preparação de teste', 20, 12);
update public.receitas set status = 'revisado' where codigo = 'revisada';

select tests.como('cccccccc-0000-0000-0000-000000000001');
set local role authenticated;

do $$
begin
  if (select count(*) from public.receitas) <> 0 then
    raise exception 'paciente gratuito viu o catálogo';
  end if;
end $$;
select public.iniciar_teste_gratis();
do $$
begin
  if (select array_agg(codigo) from public.receitas) <> '{revisada}'::text[] then
    raise exception 'rascunho exposto ou catálogo revisado ausente';
  end if;
end $$;
select tests.espera_erro(
  $comando$insert into public.registros_refeicao (paciente_id, dia, momento, resultado, proteina_g, atualizado_em)
    values ('cccccccc-0000-0000-0000-000000000002', current_date, 'almoco', 'outra', 20, now())$comando$,
  'row-level security');
rollback;
