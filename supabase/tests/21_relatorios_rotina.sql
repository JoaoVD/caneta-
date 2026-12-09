begin;
select tests.criar_usuario('cccccccc-0000-0000-0000-000000000001', 'paciente@teste.com', 'paciente', 'Paciente');
select tests.criar_usuario('cccccccc-0000-0000-0000-000000000002', 'outra@teste.com', 'paciente', 'Outra Conta');
insert into public.pacientes (id, data_nascimento, sexo, altura_cm)
values ('cccccccc-0000-0000-0000-000000000001', '1985-05-03', 'feminino', 165);
select set_config('t.dia', ((now() at time zone 'America/Sao_Paulo')::date)::text, true);

select tests.como('cccccccc-0000-0000-0000-000000000001');
set local role authenticated;
select tests.espera_erro($q$select public.relatorio_mensal(auth.uid(), current_setting('t.dia')::date)$q$,
  'relatório disponível no plano premium');
select public.iniciar_teste_gratis();
insert into public.registros_refeicao (paciente_id, dia, momento, resultado, proteina_g, meta_g, atualizado_em)
values (auth.uid(), current_setting('t.dia')::date, 'almoco', 'outra', 54, 50, now());
do $$
begin
  assert public.relatorio_diario(auth.uid(), current_setting('t.dia')::date) #>> '{habitos,proteina,media_g}' = '54';
  assert public.relatorio_mensal(auth.uid(), current_setting('t.dia')::date) #>> '{habitos,proteina,dias_na_meta}' = '1';
  assert not (public.relatorio_diario(auth.uid(), current_setting('t.dia')::date)->'habitos' ? 'treinos');
end $$;
reset role;

-- outra conta nunca lê os relatórios nem os hábitos de outra pessoa
select tests.como('cccccccc-0000-0000-0000-000000000002');
set local role authenticated;
select tests.espera_erro($q$select public.relatorio_diario('cccccccc-0000-0000-0000-000000000001', current_setting('t.dia')::date)$q$,
  'relatório não encontrado');
select tests.espera_erro($q$select public.relatorio_mensal('cccccccc-0000-0000-0000-000000000001', current_setting('t.dia')::date)$q$,
  'relatório não encontrado');
reset role;
rollback;
