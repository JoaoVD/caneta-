begin;

-- ===== Setup: pacientes A (e1) e B (e2); médicos M (e3) e D (e4); admin e5 =====
select tests.criar_usuario('00000000-0000-0000-0000-0000000000e1', 'a@x.com', 'paciente', 'Paula');
select tests.criar_usuario('00000000-0000-0000-0000-0000000000e2', 'b@x.com', 'paciente', 'Pedro');
select tests.criar_usuario('00000000-0000-0000-0000-0000000000e3', 'm@x.com', 'medico', 'Ana Ribeiro');
select tests.criar_usuario('00000000-0000-0000-0000-0000000000e4', 'd@x.com', 'medico', 'Bruno Lima');
select tests.criar_usuario('00000000-0000-0000-0000-0000000000e5', 'adm@x.com', 'paciente', 'Admin');
update perfis set papel = 'admin' where id = '00000000-0000-0000-0000-0000000000e5';

do $$
declare p uuid; i int := 0;
begin
  for p in select unnest(array['00000000-0000-0000-0000-0000000000e1','00000000-0000-0000-0000-0000000000e2']::uuid[]) loop
    perform set_config('request.jwt.claim.sub', p::text, true);
    set local role authenticated;
    insert into pacientes (id, data_nascimento, sexo, altura_cm) values (p, '1990-01-01', 'feminino', 165);
    reset role;
  end loop;
  for p in select unnest(array['00000000-0000-0000-0000-0000000000e3','00000000-0000-0000-0000-0000000000e4']::uuid[]) loop
    i := i + 1;
    perform set_config('request.jwt.claim.sub', p::text, true);
    set local role authenticated;
    insert into medicos (id, crm, uf, especialidade) values (p, '5000' || i, 'SP', 'Endocrinologia');
    reset role;
  end loop;
end $$;

select tests.como('00000000-0000-0000-0000-0000000000e5');
set local role authenticated;
select admin_verificar_medico(id, true) from medicos;
reset role;

select set_config('t.cod_m', (select codigo from medicos where id = '00000000-0000-0000-0000-0000000000e3'), false);
select set_config('t.cod_d', (select codigo from medicos where id = '00000000-0000-0000-0000-0000000000e4'), false);

-- Conta as linhas de um titular em todas as tabelas com dado dele (como superusuário).
create function tests.linhas_do_titular(p_id uuid) returns bigint language sql as $$
  select (select count(*) from public.pacientes where id = p_id)
       + (select count(*) from public.tratamentos where paciente_id = p_id)
       + (select count(*) from public.preferencias where paciente_id = p_id)
       + (select count(*) from public.aplicacoes where paciente_id = p_id)
       + (select count(*) from public.sintomas where paciente_id = p_id)
       + (select count(*) from public.pesos where paciente_id = p_id)
       + (select count(*) from public.agua where paciente_id = p_id)
       + (select count(*) from public.vinculos where paciente_id = p_id or medico_id = p_id)
       + (select count(*) from public.alertas where paciente_id = p_id)
       + (select count(*) from public.medicos where id = p_id)
       + (select count(*) from public.perfis where id = p_id)
$$;

-- A: consentimento de uso, vínculo com M, teste grátis
select tests.como('00000000-0000-0000-0000-0000000000e1');
set local role authenticated;
select registrar_consentimento('uso_app', 'v1');
select vincular_medico(current_setting('t.cod_m'), 'v1');
select iniciar_teste_gratis();
reset role;
-- B vincula D e M
select tests.como('00000000-0000-0000-0000-0000000000e2');
set local role authenticated;
select registrar_consentimento('uso_app', 'v1');
select vincular_medico(current_setting('t.cod_d'), 'v1');
select vincular_medico(current_setting('t.cod_m'), 'v1');
select iniciar_teste_gratis();
reset role;
-- D (médico) registra consentimento de uso
select tests.como('00000000-0000-0000-0000-0000000000e4');
set local role authenticated;
select registrar_consentimento('uso_app', 'v1');
reset role;

insert into tratamentos (paciente_id, medicamento, dose_texto, frequencia, dia_semana, horario, inicio)
values ('00000000-0000-0000-0000-0000000000e1', 'Caneta X', '0,25 mg', 'semanal', 4, '20:00', '2026-10-01'),
       ('00000000-0000-0000-0000-0000000000e2', 'Caneta B', '1 mg', 'semanal', 2, '08:00', '2026-10-01');
insert into preferencias (paciente_id, padrao_alimentar, orcamento, refeicoes_por_dia, local_treino, nivel_treino, dias_treino, duracao_treino)
values ('00000000-0000-0000-0000-0000000000e1', 'onivoro', 'livre', 4, 'casa_sem_equipamento', 'iniciante', 3, 30);
insert into aplicacoes (paciente_id, aplicada_em, dose_texto, local) values
  ('00000000-0000-0000-0000-0000000000e1', '2026-11-05T23:00:00Z', '0,25 mg', 'coxa_esq'),
  ('00000000-0000-0000-0000-0000000000e2', '2026-11-05T23:00:00Z', '1 mg', 'coxa_esq');
insert into sintomas (paciente_id, dia, nausea) values
  ('00000000-0000-0000-0000-0000000000e1', '2026-11-04', 2),
  ('00000000-0000-0000-0000-0000000000e2', '2026-11-04', 1);
insert into pesos (paciente_id, medido_em, peso_kg) values
  ('00000000-0000-0000-0000-0000000000e1', '2026-11-03', 82.0),
  ('00000000-0000-0000-0000-0000000000e2', '2026-11-03', 99.9);
insert into agua (paciente_id, registrado_em, ml) values
  ('00000000-0000-0000-0000-0000000000e1', '2026-11-03T12:00:00Z', 500),
  ('00000000-0000-0000-0000-0000000000e2', '2026-11-03T12:00:00Z', 300);
insert into alertas (paciente_id, tipo, referencia) values
  ('00000000-0000-0000-0000-0000000000e1', 'sem_registros', '2026-11-10'),
  ('00000000-0000-0000-0000-0000000000e2', 'sem_registros', '2026-11-10');

-- M e D registram acessos
select tests.como('00000000-0000-0000-0000-0000000000e3');
set local role authenticated;
select registrar_acesso('00000000-0000-0000-0000-0000000000e1', 'ficha');
select registrar_acesso('00000000-0000-0000-0000-0000000000e2', 'ficha');
reset role;
select tests.como('00000000-0000-0000-0000-0000000000e4');
set local role authenticated;
select registrar_acesso('00000000-0000-0000-0000-0000000000e2', 'exportacao');
reset role;

-- ===== hash_titular: valor conhecido (SHA-256 de '00000000-0000-0000-0000-000000000001') =====
do $$ begin
  assert public.hash_titular('00000000-0000-0000-0000-000000000001')
    = '7ac1b8d7010bb6cd3a3e84e7f90136b880bbc899e428ece49333372911ab9052', 'hash_titular bate com o SHA-256 conhecido';
end $$;

-- ===== titular_hash preenchido por gatilho em consentimentos e assinaturas =====
do $$ begin
  assert (select count(*) from consentimentos) = 6, 'seis consentimentos no setup';
  assert not exists (select 1 from consentimentos where titular_hash is distinct from public.hash_titular(usuario_id)),
    'consentimentos têm titular_hash do usuário';
  assert (select count(*) from assinaturas) = 2, 'duas assinaturas no setup';
  assert not exists (select 1 from assinaturas where titular_hash is distinct from public.hash_titular(paciente_id)),
    'assinaturas têm titular_hash do paciente';
end $$;

-- ===== Permissões =====
-- exclusoes_pendentes: só service_role
set local role authenticated;
select tests.espera_erro($q$select * from exclusoes_pendentes$q$, 'permission denied');
select tests.espera_erro($q$insert into exclusoes_pendentes (usuario_id) values (gen_random_uuid())$q$, 'permission denied');
reset role;
set local role anon;
select tests.espera_erro($q$select * from exclusoes_pendentes$q$, 'permission denied');
select tests.espera_erro($q$select excluir_minha_conta('EXCLUIR')$q$, 'permission denied');
reset role;
-- ===== Erros: nada muda =====
-- sem login
select set_config('request.jwt.claim.sub', '', true);
set local role authenticated;
select tests.espera_erro($q$select excluir_minha_conta('EXCLUIR')$q$, 'faça login para excluir sua conta');
reset role;

select tests.como('00000000-0000-0000-0000-0000000000e1');
set local role authenticated;
select tests.espera_erro($q$select excluir_minha_conta('excluir')$q$, 'digite EXCLUIR para confirmar');
select tests.espera_erro($q$select excluir_minha_conta('')$q$, 'digite EXCLUIR para confirmar');
select tests.espera_erro($q$select excluir_minha_conta(null)$q$, 'digite EXCLUIR para confirmar');
reset role;

select tests.como('00000000-0000-0000-0000-0000000000e5');
set local role authenticated;
select tests.espera_erro($q$select excluir_minha_conta('EXCLUIR')$q$, 'conta de administrador não pode ser excluída por aqui');
reset role;

do $$ begin
  assert tests.linhas_do_titular('00000000-0000-0000-0000-0000000000e1') = 10, 'erros não apagam nada de A';
  assert (select count(*) from perfis where id = '00000000-0000-0000-0000-0000000000e5') = 1, 'admin continua';
  assert (select count(*) from exclusoes_pendentes) = 0, 'erros não marcam exclusão';
  assert (select count(*) from consentimentos where revogado_em is not null) = 0, 'erros não revogam consentimentos';
end $$;

-- ===== Atomicidade: falha no meio desfaz tudo =====
create function tests.falha_pesos() returns trigger language plpgsql as $$
begin raise exception 'falha forçada no meio'; end $$;
create trigger falha_pesos before delete on public.pesos
  for each row execute function tests.falha_pesos();

select tests.como('00000000-0000-0000-0000-0000000000e1');
set local role authenticated;
select tests.espera_erro($q$select excluir_minha_conta('EXCLUIR')$q$, 'falha forçada no meio');
reset role;

do $$ begin
  assert tests.linhas_do_titular('00000000-0000-0000-0000-0000000000e1') = 10, 'falha no meio não apaga nenhuma tabela de A';
  assert (select count(*) from pesos where paciente_id = '00000000-0000-0000-0000-0000000000e1') = 1, 'peso de A continua';
  assert (select count(*) from consentimentos
           where usuario_id = '00000000-0000-0000-0000-0000000000e1' and revogado_em is null) = 2,
    'consentimentos de A continuam abertos e com dono';
  assert (select count(*) from assinaturas where paciente_id = '00000000-0000-0000-0000-0000000000e1') = 1, 'assinatura de A continua com dono';
  assert (select count(*) from acessos_medico where paciente_id = '00000000-0000-0000-0000-0000000000e1') = 1, 'acesso de A continua com paciente_id';
  assert (select count(*) from exclusoes_pendentes) = 0, 'falha não marca exclusão';
end $$;
drop trigger falha_pesos on public.pesos;
drop function tests.falha_pesos();

-- ===== Exclusão de paciente A =====
select tests.como('00000000-0000-0000-0000-0000000000e1');
set local role authenticated;
select excluir_minha_conta('EXCLUIR');
reset role;

do $$ begin
  assert tests.linhas_do_titular('00000000-0000-0000-0000-0000000000e1') = 0,
    'zero linhas de A em pacientes, tratamentos, preferencias, aplicacoes, sintomas, pesos, agua, vinculos, alertas, perfis';
  -- consentimentos retidos
  assert (select count(*) from consentimentos where titular_hash = public.hash_titular('00000000-0000-0000-0000-0000000000e1')) = 2,
    'consentimentos de A retidos pelo hash';
  assert not exists (select 1 from consentimentos where titular_hash = public.hash_titular('00000000-0000-0000-0000-0000000000e1')
                       and (usuario_id is not null or revogado_em is null)),
    'consentimentos de A: usuario_id nulo e revogado_em preenchido';
  -- assinaturas retidas
  assert (select count(*) from assinaturas where titular_hash = public.hash_titular('00000000-0000-0000-0000-0000000000e1')
                                              and paciente_id is null) = 1,
    'assinatura de A retida com paciente_id nulo';
  -- acessos preservados
  assert (select count(*) from acessos_medico where titular_hash = public.hash_titular('00000000-0000-0000-0000-0000000000e1')
                                                 and paciente_id is null
                                                 and medico_id = '00000000-0000-0000-0000-0000000000e3') = 1,
    'acesso de M a A preservado com titular_hash e paciente_id nulo';
  -- marcado para remoção do login
  assert (select count(*) from exclusoes_pendentes where usuario_id = '00000000-0000-0000-0000-0000000000e1') = 1,
    'A marcada em exclusoes_pendentes';
  -- B intacta
  assert tests.linhas_do_titular('00000000-0000-0000-0000-0000000000e2') = 10, 'B intacta (inclui dois vínculos)';
  assert (select count(*) from consentimentos where usuario_id = '00000000-0000-0000-0000-0000000000e2') = 3, 'consentimentos de B intactos';
  assert (select count(*) from assinaturas where paciente_id = '00000000-0000-0000-0000-0000000000e2') = 1, 'assinatura de B intacta';
end $$;

-- service_role enxerga a fila de remoção do login
set local role service_role;
do $$ begin
  assert (select count(*) from exclusoes_pendentes where usuario_id = '00000000-0000-0000-0000-0000000000e1') = 1,
    'service_role lê exclusoes_pendentes';
end $$;
reset role;

-- M (antes vinculado) não vê mais nada de A; vê B
select tests.como('00000000-0000-0000-0000-0000000000e3');
set local role authenticated;
do $$ begin
  assert (select count(*) from pacientes where id = '00000000-0000-0000-0000-0000000000e1') = 0, 'M vê 0 de A (pacientes)';
  assert (select count(*) from perfis where id = '00000000-0000-0000-0000-0000000000e1') = 0, 'M vê 0 de A (perfis)';
  assert (select count(*) from pesos where paciente_id = '00000000-0000-0000-0000-0000000000e1') = 0, 'M vê 0 de A (pesos)';
  assert (select count(*) from pacientes where id = '00000000-0000-0000-0000-0000000000e2') = 1, 'M continua vendo B';
end $$;
select tests.espera_erro($q$select registrar_acesso('00000000-0000-0000-0000-0000000000e1', 'ficha')$q$, 'sem vínculo ativo com o paciente');
reset role;

-- A não consegue mais nada; e_premium de B segue funcionando
select tests.como('00000000-0000-0000-0000-0000000000e1');
set local role authenticated;
do $$ begin
  assert (select count(*) from consentimentos) = 0, 'A não vê consentimentos retidos';
  assert (select count(*) from assinaturas) = 0, 'A não vê assinaturas retidas';
  assert not public.e_premium('00000000-0000-0000-0000-0000000000e1'), 'A não é premium';
end $$;
reset role;
select tests.como('00000000-0000-0000-0000-0000000000e2');
set local role authenticated;
do $$ begin
  assert public.e_premium('00000000-0000-0000-0000-0000000000e2') is true, 'B segue premium';
end $$;
reset role;

-- Repetir a exclusão não duplica nem falha (idempotente em exclusoes_pendentes)
select tests.como('00000000-0000-0000-0000-0000000000e1');
set local role authenticated;
select excluir_minha_conta('EXCLUIR');
reset role;
do $$ begin
  assert (select count(*) from exclusoes_pendentes where usuario_id = '00000000-0000-0000-0000-0000000000e1') = 1, 'sem duplicata';
end $$;

-- Apagar auth.users depois (Edge Function) não falha nem apaga consentimentos/assinaturas/acessos
delete from auth.users where id = '00000000-0000-0000-0000-0000000000e1';
do $$ begin
  assert (select count(*) from auth.users where id = '00000000-0000-0000-0000-0000000000e1') = 0, 'login de A removido';
  assert (select count(*) from consentimentos where titular_hash = public.hash_titular('00000000-0000-0000-0000-0000000000e1')) = 2,
    'consentimentos de A sobrevivem à remoção do login';
  assert (select count(*) from assinaturas where titular_hash = public.hash_titular('00000000-0000-0000-0000-0000000000e1')) = 1,
    'assinatura de A sobrevive à remoção do login';
  assert (select count(*) from acessos_medico where titular_hash = public.hash_titular('00000000-0000-0000-0000-0000000000e1')) = 1,
    'acesso de A sobrevive à remoção do login';
end $$;

-- ===== Exclusão de médico D =====
select tests.como('00000000-0000-0000-0000-0000000000e4');
set local role authenticated;
select excluir_minha_conta('EXCLUIR');
reset role;

do $$ begin
  assert tests.linhas_do_titular('00000000-0000-0000-0000-0000000000e4') = 0, 'zero linhas de D (medicos, vinculos, perfis)';
  assert (select count(*) from vinculos where paciente_id = '00000000-0000-0000-0000-0000000000e2' and ativo) = 1, 'B fica só com o vínculo ativo de M';
  assert (select count(*) from vinculos where paciente_id = '00000000-0000-0000-0000-0000000000e2'
                                          and medico_id is null and not ativo and revogado_em is not null) = 1,
    'vínculo de B com D retido como histórico: inativo, revogado e sem médico';
  assert (select count(*) from consentimentos where usuario_id = '00000000-0000-0000-0000-0000000000e2'
                                                 and finalidade = 'compartilhar_medico' and revogado_em is not null) = 1,
    'consentimento de B com D revogado';
  assert (select count(*) from consentimentos where usuario_id = '00000000-0000-0000-0000-0000000000e2'
                                                 and finalidade = 'compartilhar_medico' and revogado_em is null
                                                 and medico_id = '00000000-0000-0000-0000-0000000000e3') = 1,
    'consentimento de B com M segue aberto';
  assert (select count(*) from consentimentos where titular_hash = public.hash_titular('00000000-0000-0000-0000-0000000000e4')
                                                 and usuario_id is null and revogado_em is not null) = 1,
    'consentimento de D retido, revogado e sem dono';
  assert (select count(*) from consentimentos where usuario_id = '00000000-0000-0000-0000-0000000000e2'
                                                 and finalidade = 'compartilhar_medico' and medico_id is null) = 1,
    'consentimento de B com D fica com medico_id nulo';
  assert (select count(*) from acessos_medico where medico_id is null and recurso = 'exportacao') = 1,
    'acesso de D a B preservado com medico_id nulo';
  assert (select count(*) from exclusoes_pendentes where usuario_id = '00000000-0000-0000-0000-0000000000e4') = 1,
    'D marcado em exclusoes_pendentes';
  assert (select count(*) from pacientes where id = '00000000-0000-0000-0000-0000000000e2') = 1, 'B intacta após excluir D';
end $$;

-- B segue vendo D pelo nome no histórico de acessos (snapshot) e não vê D em vínculos ativos
select tests.como('00000000-0000-0000-0000-0000000000e2');
set local role authenticated;
select set_config('t.exp_b', exportar_meus_dados()::text, false);
reset role;
do $$
declare j jsonb := current_setting('t.exp_b')::jsonb;
begin
  assert exists (select 1 from jsonb_array_elements(j -> 'acessos_medico') e
                  where e ->> 'nome' = 'Bruno Lima' and e ->> 'recurso' = 'exportacao'),
    'export de B nomeia D (snapshot) depois que D exclui a conta';
end $$;

rollback;
