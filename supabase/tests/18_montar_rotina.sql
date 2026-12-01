begin;
select tests.criar_usuario('cccccccc-0000-0000-0000-000000000001', 'rotina@teste.com', 'paciente', 'Paciente');
insert into public.pacientes (id, data_nascimento, sexo, altura_cm)
values ('cccccccc-0000-0000-0000-000000000001', '1985-05-03', 'feminino', 165);
insert into public.preferencias values (
  'cccccccc-0000-0000-0000-000000000001', 'vegano', '{sem_gluten}', 'economico', 4,
  'casa_sem_equipamento', '60_mais', 3, 20, '{joelho}', now()
);
insert into public.receitas
  (codigo, nome, momentos, padroes, alergenos, economica, leve, porcao, ingredientes, preparo, minutos, proteina_g, status)
values
  ('permitida', 'Revisada', '{almoco,lanche}', '{vegano}', '{}', true, true, '1 porção', '["Feijão"]', 'Preparação', 20, 12, 'revisado'),
  ('com-gluten', 'Com glúten', '{almoco}', '{vegano}', '{gluten}', true, false, '1 porção', '["Trigo"]', 'Preparação', 20, 12, 'revisado'),
  ('com-ovo', 'Com ovo', '{almoco}', '{vegetariano}', '{ovo}', true, false, '1 porção', '["Ovo"]', 'Preparação', 20, 12, 'revisado'),
  ('cara', 'Cara', '{almoco}', '{vegano}', '{}', false, false, '1 porção', '["Lentilha"]', 'Preparação', 20, 12, 'revisado');
insert into public.exercicios
  (codigo, nome, grupo, descricao, locais, niveis, contraindicacoes, series, repeticoes, descanso_s, status)
values
  ('seguro', 'Exercício de teste', 'forca', 'Texto', '{casa_sem_equipamento}', '{60_mais}', '{}', 2, '8', 60, 'revisado'),
  ('joelho', 'Exercício de teste', 'forca', 'Texto', '{casa_sem_equipamento}', '{60_mais}', '{joelho}', 2, '8', 60, 'revisado'),
  ('academia', 'Exercício de teste', 'forca', 'Texto', '{academia}', '{60_mais}', '{}', 2, '8', 60, 'revisado');
select tests.como('cccccccc-0000-0000-0000-000000000001');
set local role authenticated;
select public.iniciar_teste_gratis();

do $$
declare
  r jsonb := public.rotina_semanal(current_date);
begin
  if jsonb_array_length(r #> '{cardapio,dias}') <> 7
     or jsonb_array_length(r #> '{cardapio,dias,0,refeicoes}') <> 4
     or jsonb_array_length(r #> '{cardapio,receitas}') <> 1
     or r #>> '{cardapio,receitas,0,codigo}' <> 'permitida'
     or jsonb_array_length(r #> '{treinos}') <> 3
     or jsonb_array_length(r #> '{treinos,0,exercicios}') <> 1
     or r #>> '{treinos,0,exercicios,0,codigo}' <> 'seguro'
     or (r ->> 'meta_proteina') is not null then
    raise exception 'filtros e configuração não respeitados: %', r;
  end if;
  if (select count(*) from jsonb_path_query(r, '$.cardapio.dias[*].refeicoes[*] ? (@.receita == "permitida")')) <> 2 then
    raise exception 'limite semanal por receita não respeitado';
  end if;
  if r #>> '{cardapio,dias,0,refeicoes,1,leve}' <> 'permitida' then
    raise exception 'faltou opção leve elegível';
  end if;
end $$;

update public.preferencias set restricoes = '{alergia:fruta desconhecida}' where paciente_id = auth.uid();
do $$
begin
  if jsonb_array_length(public.rotina_semanal(current_date) #> '{cardapio,receitas}') <> 0 then
    raise exception 'sugeriu refeição para alergia sem cobertura';
  end if;
end $$;

insert into public.registros_treino (paciente_id, dia, resultado, atualizado_em)
values (auth.uid(), current_date - 1, 'feito', now());
insert into public.registros_treino (paciente_id, dia, resultado, atualizado_em)
values (auth.uid(), current_date - 1, 'nao_feito', now() - interval '1 minute')
on conflict (paciente_id, dia) do update set resultado = excluded.resultado, atualizado_em = excluded.atualizado_em;
do $$
begin
  if (select resultado from public.registros_treino) <> 'feito' then
    raise exception 'um reenvio antigo sobrescreveu o registro';
  end if;
end $$;
rollback;
