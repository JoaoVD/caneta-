begin;
select tests.criar_usuario('00000000-0000-0000-0000-000000000001', 'a@a.com');
select tests.como('00000000-0000-0000-0000-000000000001');
set local role authenticated;
do $$ begin assert auth.uid() = '00000000-0000-0000-0000-000000000001', 'auth.uid() deve refletir tests.como'; end $$;
reset role;
select tests.espera_erro('select 1/0', 'division by zero');
rollback;
