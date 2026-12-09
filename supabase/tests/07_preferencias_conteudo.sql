begin;

-- ===== Setup: pacientes A (e1) e B (e2), conta O (e3) sem cadastro de paciente, admin e5 =====
select tests.criar_usuario('00000000-0000-0000-0000-0000000000e1', 'a@x.com', 'paciente', 'Paula');
select tests.criar_usuario('00000000-0000-0000-0000-0000000000e2', 'b@x.com', 'paciente', 'Pedro');
select tests.criar_usuario('00000000-0000-0000-0000-0000000000e3', 'o@x.com', 'paciente', 'Outra Conta');
select tests.criar_usuario('00000000-0000-0000-0000-0000000000e4', 'o2@x.com', 'paciente', 'Mais Uma');
select tests.criar_usuario('00000000-0000-0000-0000-0000000000e5', 'adm@x.com', 'paciente', 'Admin');
update perfis set papel = 'admin' where id = '00000000-0000-0000-0000-0000000000e5';

select tests.como('00000000-0000-0000-0000-0000000000e1');
set local role authenticated;
insert into pacientes (id, data_nascimento, sexo, altura_cm) values (auth.uid(), '1990-01-01', 'feminino', 165);
reset role;
select tests.como('00000000-0000-0000-0000-0000000000e2');
set local role authenticated;
insert into pacientes (id, data_nascimento, sexo, altura_cm) values (auth.uid(), '1985-01-01', 'masculino', 175);
reset role;

-- ===== Paciente grava e lê as próprias preferências =====
select tests.como('00000000-0000-0000-0000-0000000000e1');
set local role authenticated;
insert into preferencias (paciente_id, padrao_alimentar, restricoes, orcamento, refeicoes_por_dia)
values (auth.uid(), 'vegetariano', '{lactose,gluten}', 'economico', 4);
do $$ begin
  assert (select count(*) from preferencias) = 1, 'A lê a própria preferência';
  assert (select restricoes from preferencias) = '{lactose,gluten}', 'restrições fazem round-trip';
end $$;
update preferencias set orcamento = 'livre', restricoes = '{}', atualizado_em = now() where paciente_id = auth.uid();
do $$ begin
  assert (select orcamento::text from preferencias) = 'livre', 'A atualiza a própria preferência';
  assert (select restricoes from preferencias) = '{}', 'restrições vazias aceitas';
end $$;
-- defaults de arrays
reset role;

-- B grava a dele e não vê a de A
select tests.como('00000000-0000-0000-0000-0000000000e2');
set local role authenticated;
insert into preferencias (paciente_id, padrao_alimentar, orcamento, refeicoes_por_dia)
values (auth.uid(), 'onivoro', 'livre', 3);
do $$ begin
  assert (select count(*) from preferencias) = 1, 'B vê só a própria preferência';
  assert (select restricoes from preferencias) = '{}', 'restrições padrão vazias';
end $$;
-- B não grava em nome de A, não move a dele para A, não mexe na de A
select tests.espera_erro($q$insert into preferencias (paciente_id, padrao_alimentar, orcamento, refeicoes_por_dia)
  values ('00000000-0000-0000-0000-0000000000e1', 'vegano', 'livre', 3)$q$, 'row-level security');
select tests.espera_erro($q$update preferencias set paciente_id = '00000000-0000-0000-0000-0000000000e1'$q$, 'row-level security');
update preferencias set orcamento = 'economico' where paciente_id = '00000000-0000-0000-0000-0000000000e1';
delete from preferencias where paciente_id = '00000000-0000-0000-0000-0000000000e1';
reset role;
do $$ begin
  assert (select orcamento::text from preferencias where paciente_id = '00000000-0000-0000-0000-0000000000e1') = 'livre', 'B não altera preferência de A';
  assert (select count(*) from preferencias) = 2, 'B não apaga preferência de A';
end $$;

-- ===== Constraints =====
select tests.como('00000000-0000-0000-0000-0000000000e1');
set local role authenticated;
select tests.espera_erro($q$update preferencias set refeicoes_por_dia = 2$q$, 'check constraint');
select tests.espera_erro($q$update preferencias set refeicoes_por_dia = 7$q$, 'check constraint');
select tests.espera_erro($q$update preferencias set padrao_alimentar = 'carnivoro'$q$, 'invalid input value for enum');
update preferencias set refeicoes_por_dia = 6;
reset role;

-- ===== Outra conta logada (O) não lê nem escreve =====
select tests.como('00000000-0000-0000-0000-0000000000e3');
set local role authenticated;
do $$ begin
  assert (select count(*) from preferencias) = 0, 'registro direto restrito ao titular';
  assert (select count(*) from preferencias where paciente_id = '00000000-0000-0000-0000-0000000000e2') = 0, 'O não vê a de B';
end $$;
select tests.espera_erro($q$insert into preferencias (paciente_id, padrao_alimentar, orcamento, refeicoes_por_dia)
  values ('00000000-0000-0000-0000-0000000000e1', 'vegano', 'livre', 3)$q$, 'row-level security');
update preferencias set orcamento = 'economico';
delete from preferencias;
reset role;
do $$ begin
  assert (select count(*) from preferencias) = 2, 'delete de O afeta 0 linhas';
  assert (select orcamento::text from preferencias where paciente_id = '00000000-0000-0000-0000-0000000000e1') = 'livre', 'update de O afeta 0 linhas';
end $$;

-- ===== Anônimo não lê nada =====
set local role anon;
select set_config('request.jwt.claim.sub', '', true);
select tests.espera_erro($q$select count(*) from preferencias$q$, 'permission denied');
select tests.espera_erro($q$select count(*) from parametros$q$, 'permission denied');
select tests.espera_erro($q$select count(*) from sinais_alarme$q$, 'permission denied');
reset role;

-- ===== parametros e sinais_alarme: leitura por paciente, escrita barrada =====
select tests.como('00000000-0000-0000-0000-0000000000e1');
set local role authenticated;
do $$ begin
  assert (select count(*) from parametros where chave like 'agua\_%') = 3, 'três parâmetros';
  assert (select valor from parametros where chave = 'agua_ml_por_kg') = 35, 'agua_ml_por_kg = 35';
  assert (select unidade from parametros where chave = 'agua_ml_por_kg') = 'ml/kg', 'unidade ml/kg';
  assert (select descricao from parametros where chave = 'agua_ml_por_kg') = 'Meta diária de água por kg de peso', 'descrição kg';
  assert (select valor from parametros where chave = 'agua_ml_min') = 1500, 'agua_ml_min = 1500';
  assert (select descricao from parametros where chave = 'agua_ml_min') = 'Meta mínima de água', 'descrição min';
  assert (select valor from parametros where chave = 'agua_ml_max') = 3500, 'agua_ml_max = 3500';
  assert (select descricao from parametros where chave = 'agua_ml_max') = 'Meta máxima de água', 'descrição max';
  assert (select count(*) from parametros where unidade in ('ml/kg','ml') and status = 'rascunho') = 3, 'parâmetros em rascunho';
  assert (select count(*) from sinais_alarme) = 3, 'três sinais de alarme';
  assert (select texto from sinais_alarme where codigo = 'dor_abdominal_forte') = 'Dor forte na barriga que não passa', 'texto sinal 1';
  assert (select ordem from sinais_alarme where codigo = 'dor_abdominal_forte') = 1, 'ordem 1';
  assert (select texto from sinais_alarme where codigo = 'vomitos_sem_hidratar') = 'Vômitos que impedem beber líquidos', 'texto sinal 2';
  assert (select ordem from sinais_alarme where codigo = 'vomitos_sem_hidratar') = 2, 'ordem 2';
  assert (select texto from sinais_alarme where codigo = 'dor_febre_ictericia') = 'Dor forte com febre ou pele amarelada', 'texto sinal 3';
  assert (select ordem from sinais_alarme where codigo = 'dor_febre_ictericia') = 3, 'ordem 3';
  assert (select count(*) from sinais_alarme where status = 'rascunho') = 3, 'sinais em rascunho';
end $$;
select tests.espera_erro($q$update parametros set valor = 1$q$, 'permission denied');
select tests.espera_erro($q$delete from parametros$q$, 'permission denied');
select tests.espera_erro($q$insert into parametros values ('x', 1, 'ml', 'x')$q$, 'permission denied');
select tests.espera_erro($q$update sinais_alarme set texto = 'adulterado'$q$, 'permission denied');
select tests.espera_erro($q$delete from sinais_alarme$q$, 'permission denied');
select tests.espera_erro($q$insert into sinais_alarme (codigo, texto, ordem) values ('x', 'x', 9)$q$, 'permission denied');
reset role;
-- outra conta logada também lê o conteúdo, mas não escreve
select tests.como('00000000-0000-0000-0000-0000000000e3');
set local role authenticated;
do $$ begin
  assert (select count(*) from parametros where chave like 'agua\_%') = 3 and (select count(*) from sinais_alarme) = 3, 'O lê o conteúdo';
end $$;
select tests.espera_erro($q$update parametros set valor = 1$q$, 'permission denied');
reset role;
-- service_role escreve
set local role service_role;
update parametros set valor = 36 where chave = 'agua_ml_por_kg';
reset role;
do $$ begin
  assert (select valor from parametros where chave = 'agua_ml_por_kg') = 36, 'service_role altera parâmetros';
end $$;

-- ===== Gatilho: alarmes de sintomas precisam existir em sinais_alarme =====
select tests.como('00000000-0000-0000-0000-0000000000e1');
set local role authenticated;
select tests.espera_erro($q$insert into sintomas (paciente_id, dia, alarmes) values (auth.uid(), date '2026-11-10', '{inexistente}')$q$, 'sinal de alarme desconhecido');
select tests.espera_erro($q$insert into sintomas (paciente_id, dia, alarmes) values (auth.uid(), date '2026-11-10', '{dor_abdominal_forte,inexistente}')$q$, 'sinal de alarme desconhecido');
insert into sintomas (paciente_id, dia, alarmes) values (auth.uid(), date '2026-11-11', '{dor_abdominal_forte}');
insert into sintomas (paciente_id, dia, alarmes) values (auth.uid(), date '2026-11-12', '{dor_abdominal_forte,vomitos_sem_hidratar}');
insert into sintomas (paciente_id, dia, alarmes) values (auth.uid(), date '2026-11-13', '{}');
insert into sintomas (paciente_id, dia) values (auth.uid(), date '2026-11-14');
select tests.espera_erro($q$insert into sintomas (paciente_id, dia, alarmes) values (auth.uid(), date '2026-11-10', array[null]::text[])$q$, 'sinal de alarme desconhecido');
-- update com código desconhecido é barrado; com código válido passa
select tests.espera_erro($q$update sintomas set alarmes = '{inexistente}' where dia = date '2026-11-13'$q$, 'sinal de alarme desconhecido');
select tests.espera_erro($q$update sintomas set alarmes = alarmes || '{inexistente}' where dia = date '2026-11-11'$q$, 'sinal de alarme desconhecido');
update sintomas set alarmes = '{dor_febre_ictericia}' where dia = date '2026-11-13';
do $$ begin
  assert (select alarmes from sintomas where dia = date '2026-11-13') = '{dor_febre_ictericia}', 'update válido aceito';
  assert (select alarmes from sintomas where dia = date '2026-11-11') = '{dor_abdominal_forte}', 'update inválido não gravou';
  assert (select alarmes from sintomas where dia = date '2026-11-14') = '{}', 'alarmes padrão vazio aceito';
end $$;
reset role;

rollback;
