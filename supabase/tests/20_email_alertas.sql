begin;
select tests.criar_usuario('cccccccc-0000-0000-0000-000000000001', 'paciente@teste.com', 'paciente', 'Paciente');
select tests.criar_usuario('cccccccc-0000-0000-0000-000000000002', 'medico@teste.com', 'medico', 'Médico');
insert into public.pacientes (id, data_nascimento, sexo, altura_cm)
values ('cccccccc-0000-0000-0000-000000000001', '1985-05-03', 'feminino', 165);
insert into public.medicos (id, crm, uf, especialidade, status)
values ('cccccccc-0000-0000-0000-000000000002', '12345', 'SP', 'Clínica', 'verificado');
insert into public.vinculos (paciente_id, medico_id)
values ('cccccccc-0000-0000-0000-000000000001', 'cccccccc-0000-0000-0000-000000000002');
insert into public.alertas (paciente_id, tipo, referencia, criado_em) values
  ('cccccccc-0000-0000-0000-000000000001', 'sem_registros', current_date - 1,
   (((now() at time zone 'America/Sao_Paulo')::date - 1) + time '12:00') at time zone 'America/Sao_Paulo');

select tests.como('cccccccc-0000-0000-0000-000000000002');
set local role authenticated;
select tests.espera_erro($q$select public.resumos_alertas_pendentes()$q$, 'permission denied');
reset role;
set local role service_role;
do $$
declare
  resumo record;
begin
  select * into strict resumo from public.resumos_alertas_pendentes();
  assert resumo.email = 'medico@teste.com', 'o único destinatário é o médico';
  perform public.registrar_resumo_alertas_enviado(resumo.medico_id, resumo.dia);
  perform public.registrar_resumo_alertas_enviado(resumo.medico_id, resumo.dia);
  assert (select count(*) from public.resumos_alertas_pendentes()) = 0, 'resumo já enviado não retorna';
end $$;
rollback;
