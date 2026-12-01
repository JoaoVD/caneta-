begin;

select tests.criar_usuario('00000000-0000-0000-0000-000000000081', 'titular@caneta.test', 'paciente', 'Titular');
select tests.como('00000000-0000-0000-0000-000000000081');
set local role authenticated;
insert into public.pacientes (id, data_nascimento, sexo, altura_cm)
values (auth.uid(), '1990-01-01', 'feminino', 165);
select tests.espera_erro($q$
  select public.atualizar_direito_loja(auth.uid(), 'app_store', 'mensal', now() + interval '30 days', now())
$q$, 'permission denied');
reset role;

set local role service_role;
select public.atualizar_direito_loja(auth.uid(), 'app_store', 'mensal', now() + interval '30 days', now());
select public.atualizar_direito_loja(auth.uid(), null, null, null, now() - interval '1 hour');
reset role;

set local role authenticated;
do $$
begin
  if not public.e_premium(auth.uid()) then raise exception 'direito deve permanecer após evento antigo'; end if;
end
$$;
reset role;
set local role service_role;
select public.atualizar_direito_loja(auth.uid(), null, null, null, now() + interval '1 hour');
reset role;

set local role authenticated;
do $$
begin
  if public.e_premium(auth.uid()) then raise exception 'direito deve expirar após atualização mais recente'; end if;
end
$$;

rollback;
