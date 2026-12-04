begin;
select tests.criar_usuario('cccccccc-0000-0000-0000-000000000001', 'paciente@teste.com', 'paciente', 'Paciente');
select tests.criar_usuario('cccccccc-0000-0000-0000-000000000002', 'medico@teste.com', 'medico', 'Médico');
insert into public.pacientes (id, data_nascimento, sexo, altura_cm)
values ('cccccccc-0000-0000-0000-000000000001', '1985-05-03', 'feminino', 165);
insert into public.medicos (id, crm, uf, especialidade, status)
values ('cccccccc-0000-0000-0000-000000000002', '12345', 'SP', 'Clínica', 'verificado');
insert into public.vinculos (paciente_id, medico_id)
values ('cccccccc-0000-0000-0000-000000000001', 'cccccccc-0000-0000-0000-000000000002');
select set_config('t.dia', ((now() at time zone 'America/Sao_Paulo')::date)::text, true);

select tests.como('cccccccc-0000-0000-0000-000000000001');
set local role authenticated;
select tests.espera_erro($q$select public.relatorio_mensal(auth.uid(), current_setting('t.dia')::date)$q$,
  'relatório disponível no plano premium');
select public.iniciar_teste_gratis();
insert into public.registros_refeicao (paciente_id, dia, momento, resultado, proteina_g, meta_g, atualizado_em)
values (auth.uid(), current_setting('t.dia')::date, 'almoco', 'outra', 54, 50, now());
insert into public.registros_treino (paciente_id, dia, resultado)
values (auth.uid(), current_setting('t.dia')::date, 'parcial');
do $$
begin
  assert public.relatorio_diario(auth.uid(), current_setting('t.dia')::date) #>> '{habitos,proteina,media_g}' = '54';
  assert public.relatorio_mensal(auth.uid(), current_setting('t.dia')::date) #>> '{habitos,proteina,dias_na_meta}' = '1';
end $$;
reset role;

select tests.como('cccccccc-0000-0000-0000-000000000002');
set local role authenticated;
do $$
begin
  assert public.relatorio_diario('cccccccc-0000-0000-0000-000000000001', current_setting('t.dia')::date)->>'habitos' is null;
end $$;
select tests.espera_erro(
  $q$select public.autorizar_habitos_medico('cccccccc-0000-0000-0000-000000000002', true)$q$,
  'vínculo não encontrado');
reset role;

select tests.como('cccccccc-0000-0000-0000-000000000001');
set local role authenticated;
select public.autorizar_habitos_medico('cccccccc-0000-0000-0000-000000000002', true);
select public.autorizar_habitos_medico('cccccccc-0000-0000-0000-000000000002', true);
do $$ begin assert cardinality(public.habitos_medicos_autorizados()) = 1; end $$;
reset role;

select tests.como('cccccccc-0000-0000-0000-000000000002');
set local role authenticated;
do $$
begin
  assert public.relatorio_diario('cccccccc-0000-0000-0000-000000000001', current_setting('t.dia')::date)
    #> '{habitos,treinos,dias}' = '[]'::jsonb;
  assert (select count(*) from public.acessos_medico where recurso = 'relatorio_diario') = 2;
end $$;
reset role;

select tests.como('cccccccc-0000-0000-0000-000000000001');
set local role authenticated;
select public.autorizar_habitos_medico('cccccccc-0000-0000-0000-000000000002', false);
reset role;
select tests.como('cccccccc-0000-0000-0000-000000000002');
set local role authenticated;
do $$
begin
  assert public.painel_ficha('cccccccc-0000-0000-0000-000000000001')->>'habitos' is null;
  assert public.relatorio_mensal('cccccccc-0000-0000-0000-000000000001', current_setting('t.dia')::date)->>'habitos' is null;
end $$;
rollback;
