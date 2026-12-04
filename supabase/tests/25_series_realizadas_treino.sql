begin;

select tests.criar_usuario('dddddddd-0000-0000-0000-000000000001', 'series@teste.com');
select tests.criar_usuario('dddddddd-0000-0000-0000-000000000002', 'outra-serie@teste.com');
insert into public.pacientes (id, data_nascimento, sexo, altura_cm)
values
  ('dddddddd-0000-0000-0000-000000000001', '1985-05-03', 'feminino', 165),
  ('dddddddd-0000-0000-0000-000000000002', '1985-05-03', 'feminino', 165);

select tests.como('dddddddd-0000-0000-0000-000000000001');
set local role authenticated;

insert into public.registros_treino (paciente_id, dia, resultado)
values (auth.uid(), current_date - 1, 'feito');

insert into public.registros_treino (paciente_id, dia, resultado, series_realizadas)
values (
  auth.uid(), current_date - 2, 'parcial',
  '[{"exercicio":"remada","nome":"Remada","serie":1,"repeticoes":12,"carga_kg":12.5},
    {"exercicio":"remada","nome":"Remada","serie":2,"repeticoes":10,"carga_kg":null}]'
);
do $$
begin
  assert (select series_realizadas from public.registros_treino where dia = current_date - 1) = '[]'::jsonb,
    'registro legado deve continuar disponível';
  assert (select jsonb_array_length(series_realizadas) from public.registros_treino where dia = current_date - 2) = 2,
    'a série sem carga e a série com carga decimal devem ser aceitas';
end;
$$;

select tests.espera_erro($q$
  insert into public.registros_treino (paciente_id, dia, resultado, series_realizadas)
  values (auth.uid(), current_date - 3, 'feito',
    '[{"exercicio":"remada","nome":"Remada","serie":1,"repeticoes":12,"carga_kg":-2}]')
$q$, 'treino_series_realizadas_validas');

select tests.espera_erro($q$
  insert into public.registros_treino (paciente_id, dia, resultado, series_realizadas)
  values (auth.uid(), current_date - 3, 'feito',
    '[{"exercicio":"remada","nome":"Remada","serie":1,"repeticoes":12,"carga_kg":2},
      {"exercicio":"remada","nome":"Remada","serie":1,"repeticoes":10,"carga_kg":null}]')
$q$, 'treino_series_realizadas_validas');

reset role;
select tests.como('dddddddd-0000-0000-0000-000000000002');
set local role authenticated;

do $$
begin
  assert (select count(*) from public.registros_treino) = 0,
    'outro paciente não deve consultar as cargas';
end;
$$;

rollback;
