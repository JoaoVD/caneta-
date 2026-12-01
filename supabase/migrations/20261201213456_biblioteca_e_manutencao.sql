create table public.artigos (
  codigo text primary key,
  titulo text not null,
  corpo text not null,
  status public.status_conteudo not null default 'rascunho'
);
alter table public.artigos enable row level security;
revoke all on public.artigos from public, anon, authenticated;
grant select on public.artigos to authenticated;
grant all on public.artigos to service_role;
create policy artigos_publicados on public.artigos for select to authenticated
  using (status = 'revisado');

insert into public.artigos (codigo, titulo, corpo) values
  ('preparar-retorno', 'Como se preparar para o retorno', 'Separe suas dúvidas e confira as datas das aplicações que você registrou. Leve ao retorno as observações que gostaria de conversar com o médico.'),
  ('anotar-sintomas', 'Como anotar sintomas', 'Abra o registro de sintomas em Hoje. Anote o que você sentiu, quando começou e o que gostaria de contar ao médico.'),
  ('rotina-agua', 'Seu registro de água', 'Em Hoje, toque em Água para conferir o que você registrou. Use os atalhos de volume quando quiser adicionar um copo.'),
  ('rotina-alimentacao', 'Como usar seu cardápio', 'Abra Comer para consultar as sugestões e a lista de compras. Você pode trocar uma refeição e registrar o que realmente comeu.'),
  ('rotina-treino', 'Como registrar um treino', 'Abra Treino para ver a ficha. Ao terminar, indique se você fez a sessão completa, parcial ou se ela ficou para outro dia.'),
  ('depois-tratamento', 'Seu acompanhamento depois da caneta', 'Se você já encerrou o tratamento, pode registrar essa informação no Caneta+. Os lembretes de aplicação param e seus registros continuam disponíveis.');

create function public.encerrar_tratamento_registrado(p_id uuid) returns date
language plpgsql
set search_path = public, extensions, pg_temp
as $$
declare
  v_dia date := (now() at time zone 'America/Sao_Paulo')::date;
  v_registrado date;
begin
  if auth.uid() is null then raise exception 'faça login para continuar'; end if;
  update public.tratamentos set encerrado_em = v_dia
    where id = p_id and paciente_id = auth.uid() and encerrado_em is null and inicio <= v_dia
    returning encerrado_em into v_registrado;
  if found then return v_registrado; end if;
  select encerrado_em into v_registrado from public.tratamentos
    where id = p_id and paciente_id = auth.uid();
  if v_registrado is null then raise exception 'tratamento não encontrado'; end if;
  return v_registrado;
end;
$$;
revoke execute on function public.encerrar_tratamento_registrado(uuid) from public, anon;
grant execute on function public.encerrar_tratamento_registrado(uuid) to authenticated;

create table public.revisoes_conteudo (
  id bigint generated always as identity primary key,
  revisor uuid references public.perfis(id) on delete set null,
  categoria text not null,
  codigo text not null,
  publicado boolean not null,
  revisado_em timestamptz not null default now()
);
alter table public.revisoes_conteudo enable row level security;
revoke all on public.revisoes_conteudo from public, anon, authenticated;
grant select on public.revisoes_conteudo to service_role;

create function public.admin_catalogo(p_tabela text) returns jsonb
language plpgsql stable security definer
set search_path = public, extensions, pg_temp
as $$
declare v_saida jsonb;
begin
  if not public.e_admin() then raise exception 'apenas admin'; end if;
  if p_tabela is null or p_tabela not in ('receitas','exercicios','artigos','parametros','sinais_alarme') then
    raise exception 'categoria inválida';
  end if;
  execute format(
    'select coalesce(jsonb_agg(to_jsonb(item)), ''[]'') from (select * from public.%I order by 1 limit 1000) item',
    p_tabela) into v_saida;
  return v_saida;
end;
$$;

create function public.admin_publicar_conteudo(p_tabela text, p_codigo text, p_publicar boolean) returns void
language plpgsql security definer
set search_path = public, extensions, pg_temp
as $$
declare
  v_coluna text := case when p_tabela = 'parametros' then 'chave' else 'codigo' end;
  v_mudados integer;
  v_status public.status_conteudo := case when p_publicar then 'revisado' else 'rascunho' end;
begin
  if not public.e_admin() then raise exception 'apenas admin'; end if;
  if p_tabela is null or p_tabela not in ('receitas','exercicios','artigos','parametros','sinais_alarme')
     or p_publicar is null then raise exception 'categoria inválida'; end if;
  if p_publicar and p_tabela = 'exercicios' and exists (
    select 1 from public.exercicios where codigo = p_codigo and ilustracao_url is null
  ) then raise exception 'cadastre a ilustração licenciada antes de publicar'; end if;
  execute format('update public.%I set status = $1 where %I = $2 and status <> $1', p_tabela, v_coluna)
    using v_status, p_codigo;
  get diagnostics v_mudados = row_count;
  if v_mudados > 0 then
    insert into public.revisoes_conteudo (revisor, categoria, codigo, publicado)
      values (auth.uid(), p_tabela, p_codigo, p_publicar);
  end if;
end;
$$;
revoke execute on function public.admin_catalogo(text), public.admin_publicar_conteudo(text,text,boolean) from public, anon;
grant execute on function public.admin_catalogo(text), public.admin_publicar_conteudo(text,text,boolean) to authenticated;
