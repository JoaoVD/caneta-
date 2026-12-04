begin;

select tests.criar_usuario('ffffffff-0000-0000-0000-000000000001', 'alimentacao@teste.com');
insert into public.pacientes (id, data_nascimento, sexo, altura_cm)
values ('ffffffff-0000-0000-0000-000000000001', '1985-05-03', 'feminino', 165);

select tests.como('ffffffff-0000-0000-0000-000000000001');
set local role authenticated;
insert into public.preferencias (paciente_id, padrao_alimentar, orcamento, refeicoes_por_dia)
values (auth.uid(), 'vegetariano', 'economico', 4);
select public.iniciar_teste_gratis();
insert into public.registros_treino (paciente_id, dia, resultado)
values (auth.uid(), (now() at time zone 'America/Sao_Paulo')::date - 1, 'feito');

do $$
declare rotina jsonb := public.rotina_semanal((now() at time zone 'America/Sao_Paulo')::date - 1);
begin
  assert rotina->'preferencias'->>'padrao_alimentar' = 'vegetariano';
  assert rotina->'treinos' = '[]'::jsonb and rotina->'registros_treino' = '[]'::jsonb;
  assert jsonb_array_length(public.baixar_meus_dados()->'treinos') = 1;
end $$;

rollback;
