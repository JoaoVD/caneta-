-- Helpers de teste. SO PARA TESTES LOCAIS.
create schema tests;
grant usage on schema tests to anon, authenticated, service_role;

create function tests.criar_usuario(
  p_id uuid, p_email text, p_papel text default 'paciente', p_nome text default 'Teste'
) returns uuid language plpgsql as $$
begin
  insert into auth.users (id, email, raw_user_meta_data)
  values (p_id, p_email, jsonb_build_object('papel', p_papel, 'nome', p_nome));
  return p_id;
end $$;

create function tests.como(p_id uuid) returns void language sql as $$
  select set_config('request.jwt.claim.sub', p_id::text, true);
$$;

create function tests.espera_erro(p_sql text, p_trecho text) returns void
language plpgsql as $$
begin
  begin
    execute p_sql;
  exception when others then
    if position(p_trecho in sqlerrm) = 0 then
      raise exception 'erro esperado contendo "%", mas foi: %', p_trecho, sqlerrm;
    end if;
    return;
  end;
  raise exception 'esperava erro contendo "%", mas nao houve erro', p_trecho;
end $$;
