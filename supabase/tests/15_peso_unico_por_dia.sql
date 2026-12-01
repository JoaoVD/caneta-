begin;

-- Um peso por paciente e dia: a segunda linha do mesmo dia falha (23505) e o
-- upsert por (paciente_id, medido_em) substitui a linha do dia (o app envia
-- assim). Pacientes diferentes podem ter peso no mesmo dia.

create function pg_temp.espera_estado(p_sql text, p_estado text, p_trecho text) returns void
language plpgsql as $$
declare v_estado text; v_msg text;
begin
  begin
    execute p_sql;
  exception when others then
    get stacked diagnostics v_estado = returned_sqlstate, v_msg = message_text;
    if v_estado <> p_estado then
      raise exception 'esperava SQLSTATE %, mas foi % (%)', p_estado, v_estado, v_msg;
    end if;
    if position(p_trecho in v_msg) = 0 then
      raise exception 'erro esperado contendo "%", mas foi: %', p_trecho, v_msg;
    end if;
    return;
  end;
  raise exception 'esperava erro % contendo "%", mas não houve erro', p_estado, p_trecho;
end $$;

select tests.criar_usuario('00000000-0000-0000-0000-0000000000f1', 'a@x.com', 'paciente', 'Paula');
select tests.criar_usuario('00000000-0000-0000-0000-0000000000f2', 'b@x.com', 'paciente', 'Pedro');
select tests.como('00000000-0000-0000-0000-0000000000f1');
set local role authenticated;
insert into pacientes (id, data_nascimento, sexo, altura_cm) values (auth.uid(), '1990-01-01', 'feminino', 165);
reset role;
select tests.como('00000000-0000-0000-0000-0000000000f2');
set local role authenticated;
insert into pacientes (id, data_nascimento, sexo, altura_cm) values (auth.uid(), '1985-01-01', 'masculino', 175);
reset role;

-- ===== A: segunda linha no mesmo dia falha =====
select tests.como('00000000-0000-0000-0000-0000000000f1');
set local role authenticated;
insert into pesos (id, paciente_id, medido_em, peso_kg)
  values ('00000000-0000-0000-0000-00000000a001', auth.uid(), date '2026-12-01', 84.6);
select pg_temp.espera_estado(
  $q$insert into pesos (paciente_id, medido_em, peso_kg) values (auth.uid(), date '2026-12-01', 84.2)$q$,
  '23505', 'pesos_paciente_dia_unico');

-- ===== Upsert por (paciente_id, medido_em) substitui (o mais novo vale) =====
insert into pesos (id, paciente_id, medido_em, peso_kg, cintura_cm)
  values ('00000000-0000-0000-0000-00000000a002', auth.uid(), date '2026-12-01', 84.2, 92)
  on conflict (paciente_id, medido_em) do update
  set id = excluded.id, peso_kg = excluded.peso_kg, cintura_cm = excluded.cintura_cm;
do $$ begin
  assert (select count(*) from pesos where medido_em = date '2026-12-01') = 1, 'um peso no dia';
  assert (select peso_kg from pesos where medido_em = date '2026-12-01') = 84.2, 'o mais novo vale';
  assert (select cintura_cm from pesos where medido_em = date '2026-12-01') = 92, 'cintura nova';
end $$;
-- Outro dia é outra linha.
insert into pesos (paciente_id, medido_em, peso_kg) values (auth.uid(), date '2026-11-30', 85);
reset role;

-- ===== B: mesmo dia de A é permitido; B não substitui o dia de A =====
select tests.como('00000000-0000-0000-0000-0000000000f2');
set local role authenticated;
insert into pesos (paciente_id, medido_em, peso_kg) values (auth.uid(), date '2026-12-01', 70);
select tests.espera_erro($q$insert into pesos (paciente_id, medido_em, peso_kg)
  values ('00000000-0000-0000-0000-0000000000f1', date '2026-12-01', 50)
  on conflict (paciente_id, medido_em) do update set peso_kg = excluded.peso_kg$q$, 'row-level security');
reset role;
do $$ begin
  assert (select count(*) from pesos where paciente_id = '00000000-0000-0000-0000-0000000000f1') = 2, 'A tem 2 dias';
  assert (select peso_kg from pesos where paciente_id = '00000000-0000-0000-0000-0000000000f1'
          and medido_em = date '2026-12-01') = 84.2, 'B não alterou A';
  assert (select count(*) from pesos where paciente_id = '00000000-0000-0000-0000-0000000000f2') = 1, 'B tem o dele';
  assert not exists (select 1 from pg_indexes where indexname = 'pesos_paciente_medido'),
    'índice não único antigo removido';
end $$;

rollback;
