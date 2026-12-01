begin;
select tests.criar_usuario('cccccccc-0000-0000-0000-000000000001', 'paciente@teste.com', 'paciente', 'Paciente');
select tests.criar_usuario('cccccccc-0000-0000-0000-000000000002', 'medico@teste.com', 'medico', 'Médico');
insert into public.pacientes (id, data_nascimento, sexo, altura_cm)
values ('cccccccc-0000-0000-0000-000000000001', '1985-05-03', 'feminino', 165);
insert into public.medicos (id, crm, uf, especialidade, status)
values ('cccccccc-0000-0000-0000-000000000002', '12345', 'SP', 'Clínica', 'verificado');
insert into public.vinculos (paciente_id, medico_id)
values ('cccccccc-0000-0000-0000-000000000001', 'cccccccc-0000-0000-0000-000000000002');
insert into public.pesos (paciente_id, peso_kg, medido_em)
values ('cccccccc-0000-0000-0000-000000000001', 78, current_date);

select tests.como('cccccccc-0000-0000-0000-000000000002');
set local role authenticated;
do $$
declare
  lista jsonb := public.painel_pacientes();
  ficha jsonb := public.painel_ficha('cccccccc-0000-0000-0000-000000000001');
begin
  assert jsonb_array_length(lista) = 1, 'lista só com o vínculo ativo';
  assert ficha #>> '{pesos,0,peso_kg}' = '78.0', 'ficha traz o peso';
  assert ficha->>'premium' = 'false' and ficha->>'agua' is null, 'aba gratuita';
  assert (select count(*) from public.acessos_medico) = 2, 'lista e ficha auditadas';
  assert (select count(*) from public.pesos) = 0, 'não há leitura fora da auditoria';
end $$;

reset role;
update public.medicos set status = 'recusado' where id = 'cccccccc-0000-0000-0000-000000000002';
set local role authenticated;
select tests.espera_erro($q$select public.painel_pacientes()$q$, 'médico ainda não verificado');
select tests.espera_erro($q$select public.painel_ficha('cccccccc-0000-0000-0000-000000000001')$q$, 'sem vínculo ativo');
rollback;
