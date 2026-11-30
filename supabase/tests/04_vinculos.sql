begin;
select tests.criar_usuario('00000000-0000-0000-0000-0000000000d1', 'p1@x.com', 'paciente', 'Paula');
select tests.criar_usuario('00000000-0000-0000-0000-0000000000d2', 'p2@x.com', 'paciente', 'Pedro');
select tests.criar_usuario('00000000-0000-0000-0000-0000000000d3', 'm1@x.com', 'medico', 'Ana Ribeiro');
select tests.criar_usuario('00000000-0000-0000-0000-0000000000d4', 'm2@x.com', 'medico', 'Bruno Lima');
select tests.criar_usuario('00000000-0000-0000-0000-0000000000d5', 'm3@x.com', 'medico', 'Carla Dias');
select tests.criar_usuario('00000000-0000-0000-0000-0000000000d6', 'm4@x.com', 'medico', 'Davi Souza');
select tests.criar_usuario('00000000-0000-0000-0000-0000000000d7', 'adm@x.com', 'paciente', 'Admin');
select tests.criar_usuario('00000000-0000-0000-0000-0000000000d8', 'p3@x.com', 'paciente', 'SemCadastro');
update perfis set papel = 'admin' where id = '00000000-0000-0000-0000-0000000000d7';

-- pacientes com cadastro (d1, d2); d8 fica sem linha em pacientes
select tests.como('00000000-0000-0000-0000-0000000000d1');
set local role authenticated;
insert into pacientes (id, data_nascimento, sexo, altura_cm) values (auth.uid(), '1990-01-01', 'feminino', 165);
reset role;
select tests.como('00000000-0000-0000-0000-0000000000d2');
set local role authenticated;
insert into pacientes (id, data_nascimento, sexo, altura_cm) values (auth.uid(), '1985-01-01', 'masculino', 175);
reset role;

-- médicos se cadastram (pendentes)
do $$
declare i int := 0; m uuid;
begin
  for m in select unnest(array[
    '00000000-0000-0000-0000-0000000000d3','00000000-0000-0000-0000-0000000000d4',
    '00000000-0000-0000-0000-0000000000d5','00000000-0000-0000-0000-0000000000d6']::uuid[]) loop
    i := i + 1;
    perform set_config('request.jwt.claim.sub', m::text, true);
    set local role authenticated;
    insert into medicos (id, crm, uf, especialidade) values (m, '1000' || i, 'SP', 'Endocrinologia');
    reset role;
  end loop;
end $$;

-- código de médico pendente é inválido
select set_config('t.cod1', (select codigo from medicos where id='00000000-0000-0000-0000-0000000000d3'), false);
select tests.como('00000000-0000-0000-0000-0000000000d1');
set local role authenticated;
select tests.espera_erro(format($q$select vincular_medico(%L, 'v1')$q$, current_setting('t.cod1')),
  'código inválido ou médico não verificado');
select tests.espera_erro($q$select vincular_medico('DR-NAOEXISTE-0000', 'v1')$q$,
  'código inválido ou médico não verificado');
reset role;

-- admin verifica os 4 médicos
select tests.como('00000000-0000-0000-0000-0000000000d7');
set local role authenticated;
select admin_verificar_medico(id, true) from (values
 ('00000000-0000-0000-0000-0000000000d3'::uuid),('00000000-0000-0000-0000-0000000000d4'),
 ('00000000-0000-0000-0000-0000000000d5'),('00000000-0000-0000-0000-0000000000d6')) v(id);
reset role;

-- médico não vincula; perfil paciente sem cadastro também não
select tests.como('00000000-0000-0000-0000-0000000000d4');
set local role authenticated;
select tests.espera_erro(format($q$select vincular_medico(%L, 'v1')$q$, current_setting('t.cod1')),
  'apenas pacientes vinculam médicos');
reset role;
select tests.como('00000000-0000-0000-0000-0000000000d8');
set local role authenticated;
select tests.espera_erro(format($q$select vincular_medico(%L, 'v1')$q$, current_setting('t.cod1')),
  'apenas pacientes vinculam médicos');
reset role;
-- anônimo
set local role anon;
select set_config('request.jwt.claim.sub', '', true);
select tests.espera_erro(format($q$select vincular_medico(%L, 'v1')$q$, current_setting('t.cod1')), 'permission denied');
reset role;

-- visibilidade antes do vínculo
select tests.como('00000000-0000-0000-0000-0000000000d1');
set local role authenticated;
do $$ begin
  assert (select count(*) from medicos) = 0, 'paciente não vê médicos sem vínculo';
  assert (select count(*) from perfis) = 1, 'paciente só vê o próprio perfil';
end $$;

-- vincula com código em minúsculas e espaços
select vincular_medico('  ' || lower(current_setting('t.cod1')) || ' ', 'v1');
select tests.espera_erro(format($q$select vincular_medico(%L, 'v1')$q$, current_setting('t.cod1')), 'médico já vinculado');
do $$ begin
  assert (select count(*) from vinculos where medico_id='00000000-0000-0000-0000-0000000000d3' and ativo) = 1;
  assert (select count(*) from consentimentos where finalidade='compartilhar_medico'
          and medico_id='00000000-0000-0000-0000-0000000000d3' and usuario_id = auth.uid()
          and versao_texto='v1' and revogado_em is null) = 1, 'consentimento gravado';
  -- paciente lê o médico vinculado (medicos + perfil), nada além
  assert (select count(*) from medicos) = 1 and (select id from medicos) = '00000000-0000-0000-0000-0000000000d3';
  assert (select nome from perfis where id='00000000-0000-0000-0000-0000000000d3') = 'Ana Ribeiro', 'paciente lê nome do médico';
  assert (select count(*) from perfis) = 2;
end $$;
-- escrita direta proibida
select tests.espera_erro($q$insert into vinculos (paciente_id, medico_id) values (auth.uid(), '00000000-0000-0000-0000-0000000000d4')$q$, 'row-level security');
select tests.espera_erro($q$insert into consentimentos (usuario_id, finalidade, versao_texto) values (auth.uid(), 'uso_app', 'v1')$q$, 'row-level security');
update vinculos set ativo = false;
update consentimentos set revogado_em = now();
delete from vinculos;
delete from consentimentos;
reset role;
do $$ begin
  assert (select count(*) from vinculos where ativo) = 1, 'update/delete diretos não afetam vinculos';
  assert (select count(*) from consentimentos where revogado_em is not null) = 0, 'update/delete diretos não afetam consentimentos';
end $$;

-- limite de 3
select set_config('t.cod2', (select codigo from medicos where id='00000000-0000-0000-0000-0000000000d4'), false),
       set_config('t.cod3', (select codigo from medicos where id='00000000-0000-0000-0000-0000000000d5'), false),
       set_config('t.cod4', (select codigo from medicos where id='00000000-0000-0000-0000-0000000000d6'), false);
select tests.como('00000000-0000-0000-0000-0000000000d1');
set local role authenticated;
select vincular_medico(current_setting('t.cod2'), 'v1');
select vincular_medico(current_setting('t.cod3'), 'v1');
select tests.espera_erro(format($q$select vincular_medico(%L, 'v1')$q$, current_setting('t.cod4')), 'limite de 3 médicos');
reset role;

-- paciente B não vê vínculos/consentimentos de A, nem médicos de A
select tests.como('00000000-0000-0000-0000-0000000000d2');
set local role authenticated;
do $$ begin
  assert (select count(*) from vinculos) = 0, 'B não vê vínculos de A';
  assert (select count(*) from consentimentos) = 0, 'B não vê consentimentos de A';
  assert (select count(*) from medicos) = 0, 'B não vê médicos de A';
end $$;
reset role;

-- médico 1: vê só seus vínculos, o perfil de A; define retorno
select tests.como('00000000-0000-0000-0000-0000000000d3');
set local role authenticated;
do $$ begin
  assert medico_ve_paciente('00000000-0000-0000-0000-0000000000d1') = true;
  assert medico_ve_paciente('00000000-0000-0000-0000-0000000000d2') = false;
  assert (select count(*) from vinculos) = 1, 'médico vê só o próprio vínculo';
  assert (select count(*) from consentimentos) = 0, 'médico não vê consentimentos do paciente';
  assert (select nome from perfis where id='00000000-0000-0000-0000-0000000000d1') = 'Paula', 'médico lê perfil do paciente';
  assert (select count(*) from perfis where id='00000000-0000-0000-0000-0000000000d2') = 0, 'médico não lê perfil de não vinculado';
end $$;
select definir_retorno('00000000-0000-0000-0000-0000000000d1', date '2027-01-15');
do $$ begin assert (select proximo_retorno from vinculos) = date '2027-01-15'; end $$;
select tests.espera_erro($q$select definir_retorno('00000000-0000-0000-0000-0000000000d2', date '2027-01-15')$q$, 'sem vínculo ativo com o paciente');
reset role;

-- médico 4 (sem vínculo) não define retorno em A
select tests.como('00000000-0000-0000-0000-0000000000d6');
set local role authenticated;
select tests.espera_erro($q$select definir_retorno('00000000-0000-0000-0000-0000000000d1', date '2027-01-15')$q$, 'sem vínculo ativo com o paciente');
do $$ begin assert (select count(*) from vinculos) = 0; end $$;
reset role;

-- registrar_consentimento
select tests.como('00000000-0000-0000-0000-0000000000d2');
set local role authenticated;
select registrar_consentimento('uso_app', 'v1');
do $$ begin assert (select count(*) from consentimentos where finalidade='uso_app' and usuario_id=auth.uid()) = 1; end $$;
select tests.espera_erro($q$select registrar_consentimento('compartilhar_medico', 'v1')$q$, 'use vincular_medico para compartilhar com médico');
reset role;
set local role anon;
select set_config('request.jwt.claim.sub', '', true);
select tests.espera_erro($q$select registrar_consentimento('uso_app', 'v1')$q$, 'permission denied');
reset role;

-- médico vinculado lê pacientes/tratamentos do paciente, só leitura
insert into tratamentos (paciente_id, medicamento, dose_texto, frequencia, horario, inicio)
values ('00000000-0000-0000-0000-0000000000d1', 'Mounjaro', '5 mg', 'diaria', '08:00', current_date);
select tests.como('00000000-0000-0000-0000-0000000000d3');
set local role authenticated;
do $$ begin
  assert (select count(*) from pacientes where id='00000000-0000-0000-0000-0000000000d1') = 1, 'médico vinculado lê pacientes';
  assert (select count(*) from tratamentos where paciente_id='00000000-0000-0000-0000-0000000000d1') = 1, 'médico vinculado lê tratamentos';
end $$;
update pacientes set altura_cm = 100 where id='00000000-0000-0000-0000-0000000000d1';
update tratamentos set medicamento = 'X' where paciente_id='00000000-0000-0000-0000-0000000000d1';
reset role;
do $$ begin
  assert (select altura_cm from pacientes where id='00000000-0000-0000-0000-0000000000d1') = 165, 'médico não altera pacientes';
  assert (select medicamento from tratamentos where paciente_id='00000000-0000-0000-0000-0000000000d1') = 'Mounjaro', 'médico não altera tratamentos';
end $$;
select tests.como('00000000-0000-0000-0000-0000000000d6');
set local role authenticated;
do $$ begin
  assert (select count(*) from pacientes where id='00000000-0000-0000-0000-0000000000d1') = 0, 'médico não vinculado não lê pacientes';
  assert (select count(*) from tratamentos where paciente_id='00000000-0000-0000-0000-0000000000d1') = 0, 'médico não vinculado não lê tratamentos';
end $$;
reset role;

-- desvincular
select tests.como('00000000-0000-0000-0000-0000000000d1');
set local role authenticated;
select tests.espera_erro($q$select desvincular_medico('00000000-0000-0000-0000-0000000000d6')$q$, 'vínculo não encontrado');
select desvincular_medico('00000000-0000-0000-0000-0000000000d3');
select tests.espera_erro($q$select desvincular_medico('00000000-0000-0000-0000-0000000000d3')$q$, 'vínculo não encontrado');
do $$ begin
  assert (select revogado_em from consentimentos where medico_id='00000000-0000-0000-0000-0000000000d3') is not null, 'consentimento revogado';
  assert (select count(*) from medicos where id='00000000-0000-0000-0000-0000000000d3') = 0, 'paciente não lê médico após desvincular';
  assert (select count(*) from perfis where id='00000000-0000-0000-0000-0000000000d3') = 0, 'paciente não lê perfil após desvincular';
end $$;
reset role;
select tests.como('00000000-0000-0000-0000-0000000000d3');
set local role authenticated;
do $$ begin
  assert medico_ve_paciente('00000000-0000-0000-0000-0000000000d1') = false;
  assert (select count(*) from perfis where id='00000000-0000-0000-0000-0000000000d1') = 0, 'médico não lê perfil após desvínculo';
  assert (select count(*) from pacientes where id='00000000-0000-0000-0000-0000000000d1') = 0, 'médico não lê pacientes após desvínculo';
  assert (select count(*) from tratamentos where paciente_id='00000000-0000-0000-0000-0000000000d1') = 0, 'médico não lê tratamentos após desvínculo';
end $$;
select tests.espera_erro($q$select definir_retorno('00000000-0000-0000-0000-0000000000d1', date '2027-02-01')$q$, 'sem vínculo ativo com o paciente');
reset role;
select tests.como('00000000-0000-0000-0000-0000000000d4');
set local role authenticated;
select tests.espera_erro($q$select desvincular_medico('00000000-0000-0000-0000-0000000000d4')$q$, 'apenas pacientes');
reset role;

-- revincula
select tests.como('00000000-0000-0000-0000-0000000000d1');
set local role authenticated;
select vincular_medico(current_setting('t.cod1'), 'v2');
reset role;
select tests.como('00000000-0000-0000-0000-0000000000d3');
set local role authenticated;
do $$ begin
  assert medico_ve_paciente('00000000-0000-0000-0000-0000000000d1') = true;
  assert (select count(*) from vinculos where ativo) = 1, 'um vínculo ativo';
  assert (select count(*) from vinculos) = 1, 'médico vê só vínculos ativos';
end $$;
reset role;
do $$ begin
  assert (select count(*) from consentimentos where medico_id='00000000-0000-0000-0000-0000000000d3' and revogado_em is null and versao_texto='v2') = 1;
end $$;

-- versão de consentimento vazia
select tests.como('00000000-0000-0000-0000-0000000000d2');
set local role authenticated;
select tests.espera_erro($q$select registrar_consentimento('uso_app', '  ')$q$, 'versão do consentimento obrigatória');
select tests.espera_erro(format($q$select vincular_medico(%L, '')$q$, current_setting('t.cod4')), 'versão do consentimento obrigatória');
reset role;

-- médico que perde a verificação perde o acesso (vínculo permanece)
-- (d1 está vinculada a d3, d4, d5)
select tests.como('00000000-0000-0000-0000-0000000000d7');
set local role authenticated;
select admin_verificar_medico('00000000-0000-0000-0000-0000000000d3', false);
reset role;
select tests.como('00000000-0000-0000-0000-0000000000d3');
set local role authenticated;
do $$ begin
  assert medico_ve_paciente('00000000-0000-0000-0000-0000000000d1') = false, 'recusado não vê paciente';
  assert (select count(*) from perfis where id='00000000-0000-0000-0000-0000000000d1') = 0, 'recusado não lê perfil';
end $$;
select tests.espera_erro($q$select definir_retorno('00000000-0000-0000-0000-0000000000d1', date '2027-03-01')$q$, 'sem vínculo ativo com o paciente');
reset role;
select tests.como('00000000-0000-0000-0000-0000000000d7');
set local role authenticated;
select admin_verificar_medico('00000000-0000-0000-0000-0000000000d3', true);
reset role;
select tests.como('00000000-0000-0000-0000-0000000000d3');
set local role authenticated;
do $$ begin
  assert medico_ve_paciente('00000000-0000-0000-0000-0000000000d1') = true, 'reverificado volta a ver';
end $$;
select definir_retorno('00000000-0000-0000-0000-0000000000d1', date '2027-03-01');
-- editar o próprio CRM volta a pendente
update medicos set crm = '99999' where id = auth.uid();
do $$ begin
  assert medico_ve_paciente('00000000-0000-0000-0000-0000000000d1') = false, 'crm alterado → pendente → sem acesso';
end $$;
reset role;
rollback;
