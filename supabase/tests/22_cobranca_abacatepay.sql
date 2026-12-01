begin;
select tests.criar_usuario('cccccccc-0000-0000-0000-000000000001', 'pagante@teste.com', 'paciente', 'Paciente');
insert into public.pacientes (id, data_nascimento, sexo, altura_cm)
values ('cccccccc-0000-0000-0000-000000000001', '1985-05-03', 'feminino', 165);
select tests.como('cccccccc-0000-0000-0000-000000000001');
set local role authenticated;
select tests.espera_erro($q$select public.reservar_checkout_abacate(auth.uid(), 'mensal', 'prod_teste')$q$, 'permission denied');
select tests.espera_erro($q$select * from public.abacate_checkouts$q$, 'permission denied');
reset role;

set local role service_role;
do $$
declare
  v_uid uuid := 'cccccccc-0000-0000-0000-000000000001';
  v_reserva jsonb := public.reservar_checkout_abacate(v_uid, 'mensal', 'prod_teste');
  v_id uuid := (v_reserva->>'id')::uuid;
  v_ate timestamptz := now() + interval '1 month';
begin
  assert (v_reserva->>'novo')::boolean;
  assert public.reservar_checkout_abacate(v_uid, 'anual', 'prod_outro')->>'id' = v_id::text;
  perform public.evento_abacate('p1', v_id, 'bill_1', 'subs_1', 'pago', 'prod_teste', 2990, now(), v_ate);
  perform public.evento_abacate('p1', v_id, 'bill_1', 'subs_1', 'pago', 'prod_teste', 2990, now(), v_ate);
  assert (select count(*) from public.assinaturas where paciente_id = v_uid) = 1;
  assert (select valida_ate from public.assinaturas where paciente_id = v_uid) = v_ate;
  perform public.evento_abacate('f1', v_id, 'bill_1', 'subs_1', 'falha', 'prod_teste', 2990, now() + interval '1 minute');
  perform public.evento_abacate('f2', v_id, 'bill_1', 'subs_1', 'falha', 'prod_teste', 2990, now() + interval '2 minutes');
  assert (select valida_ate from public.assinaturas where paciente_id = v_uid) = v_ate + interval '3 days';
  perform public.evento_abacate('c1', v_id, 'bill_1', 'subs_1', 'cancelado', 'prod_teste', 2990, now() + interval '3 minutes');
  assert (select valida_ate from public.assinaturas where paciente_id = v_uid) = v_ate;
  assert (select encerrado_em from public.abacate_checkouts where id = v_id) is not null;
  perform public.evento_abacate('e1', v_id, 'bill_1', null, 'estornado', 'prod_teste', 2990, now() + interval '4 minutes');
  perform public.evento_abacate('p2', v_id, 'bill_1', 'subs_1', 'pago', 'prod_teste', 2990, now(), v_ate);
  assert (select status from public.assinaturas where paciente_id = v_uid) = 'expirada';
end;
$$;
reset role;

set local role authenticated;
select tests.espera_erro($q$select public.iniciar_teste_gratis()$q$, 'teste grátis disponível antes da compra');
do $$ begin assert public.meu_status_assinatura()->>'valida_ate' is null; end $$;
rollback;
