begin;

select tests.criar_usuario('00000000-0000-0000-0000-000000000071', 'titular@caneta.test', 'paciente', 'Titular');
select tests.criar_usuario('00000000-0000-0000-0000-000000000072', 'revisor@caneta.test', 'paciente', 'Revisor');
update public.perfis set papel = 'admin' where id = '00000000-0000-0000-0000-000000000072';

select tests.como('00000000-0000-0000-0000-000000000071');
set local role authenticated;
insert into public.pacientes (id, data_nascimento, sexo, altura_cm)
values (auth.uid(), '1990-01-01', 'feminino', 165);
insert into public.tratamentos (id, paciente_id, medicamento, dose_texto, frequencia, dia_semana, horario, inicio)
values ('00000000-0000-0000-0000-000000000073', auth.uid(), 'Caneta X', 'Texto da receita', 'semanal', 2, '12:00', current_date - 2);
do $$
begin
  if public.baixar_meus_dados() ->> 'email' <> 'titular@caneta.test' then
    raise exception 'a exportação deve incluir apenas o email próprio';
  end if;
  if public.baixar_meus_dados() ? 'treinos' then
    raise exception 'o backup não tem mais treinos';
  end if;
  if exists (select from public.artigos) then
    raise exception 'paciente não pode ler rascunhos';
  end if;
end
$$;
select tests.espera_erro($q$select public.admin_catalogo('artigos')$q$, 'apenas admin');
select public.encerrar_tratamento_registrado('00000000-0000-0000-0000-000000000073');
select public.encerrar_tratamento_registrado('00000000-0000-0000-0000-000000000073');
reset role;

do $$
begin
  if (select encerrado_em from public.tratamentos where id = '00000000-0000-0000-0000-000000000073')
     is distinct from (now() at time zone 'America/Sao_Paulo')::date then
    raise exception 'encerrar tratamento deve registrar a data uma vez';
  end if;
end
$$;

select tests.como('00000000-0000-0000-0000-000000000072');
set local role authenticated;
select public.admin_publicar_conteudo('artigos', 'preparar-retorno', true);
reset role;

select tests.como('00000000-0000-0000-0000-000000000071');
set local role authenticated;
do $$
begin
  if (select count(*) from public.artigos) <> 1 then
    raise exception 'somente o artigo revisado deve ficar visível';
  end if;
end
$$;
select public.excluir_minha_conta('EXCLUIR');
reset role;
select tests.espera_erro($q$
  insert into public.perfis (id, papel, nome)
  values ('00000000-0000-0000-0000-000000000071', 'paciente', 'Titular')
$q$, 'conta em exclusão');

rollback;
