begin;

-- Códigos de sinais de alarme são estáveis: nunca apagados nem renomeados
-- (registros na fila do app podem trazer qualquer código já publicado), e o
-- código desconhecido em sintomas falha com SQLSTATE 22023 (erro de dado,
-- que o app trata como permanente e não trava a fila).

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

-- ===== Conteúdo: apagar ou renomear código falha (até para o superusuário/service_role) =====
select pg_temp.espera_estado(
  $q$delete from sinais_alarme where codigo = 'dor_abdominal_forte'$q$,
  '22023', 'sinal de alarme não pode ser apagado nem renomeado; altere o status');
select pg_temp.espera_estado(
  $q$update sinais_alarme set codigo = 'dor_barriga' where codigo = 'dor_abdominal_forte'$q$,
  '22023', 'sinal de alarme não pode ser apagado nem renomeado; altere o status');
select pg_temp.espera_estado(
  $q$truncate sinais_alarme$q$,
  '22023', 'sinal de alarme não pode ser apagado nem renomeado; altere o status');

-- Texto, ordem e status continuam editáveis; "update" com o mesmo código passa.
update sinais_alarme set texto = texto, ordem = ordem, status = 'revisado'
 where codigo = 'dor_abdominal_forte';
update sinais_alarme set codigo = codigo where codigo = 'vomitos_sem_hidratar';
-- Novo código pode ser criado.
insert into sinais_alarme (codigo, texto, ordem) values ('novo_sinal', 'Novo sinal', 4);
do $$ begin
  assert (select count(*) from sinais_alarme) = 4, 'nada foi apagado';
  assert (select status::text from sinais_alarme where codigo = 'dor_abdominal_forte') = 'revisado',
    'status alterável';
end $$;

-- ===== Sintomas: código desconhecido → 22023; conhecidos passam =====
select tests.criar_usuario('00000000-0000-0000-0000-0000000000f1', 'f1@x.com', 'paciente', 'Paula');
select tests.como('00000000-0000-0000-0000-0000000000f1');
set local role authenticated;
insert into pacientes (id, data_nascimento, sexo, altura_cm) values (auth.uid(), '1990-01-01', 'feminino', 165);

select pg_temp.espera_estado(
  $q$insert into sintomas (paciente_id, dia, alarmes) values (auth.uid(), date '2026-12-01', '{inexistente}')$q$,
  '22023', 'sinal de alarme desconhecido');
select pg_temp.espera_estado(
  $q$insert into sintomas (paciente_id, dia, alarmes) values (auth.uid(), date '2026-12-01', array[null]::text[])$q$,
  '22023', 'sinal de alarme desconhecido');
insert into sintomas (paciente_id, dia, nausea, alarmes)
values (auth.uid(), date '2026-12-01', 2, '{dor_abdominal_forte,vomitos_sem_hidratar,dor_febre_ictericia}');
insert into sintomas (paciente_id, dia, alarmes) values (auth.uid(), date '2026-12-02', '{novo_sinal}');
select pg_temp.espera_estado(
  $q$update sintomas set alarmes = '{inexistente}' where dia = date '2026-12-02'$q$,
  '22023', 'sinal de alarme desconhecido');
do $$ begin
  assert (select count(*) from sintomas) = 2, 'códigos conhecidos aceitos';
end $$;
reset role;

-- Upsert por (paciente_id, dia) como o app faz, com código desconhecido → 22023.
select tests.como('00000000-0000-0000-0000-0000000000f1');
set local role authenticated;
select pg_temp.espera_estado(
  $q$insert into sintomas (paciente_id, dia, alarmes) values (auth.uid(), date '2026-12-01', '{inexistente}')
     on conflict (paciente_id, dia) do update set alarmes = excluded.alarmes$q$,
  '22023', 'sinal de alarme desconhecido');
reset role;

rollback;
