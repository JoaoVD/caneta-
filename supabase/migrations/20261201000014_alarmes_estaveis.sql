-- Códigos de sinais de alarme são estáveis: o app guarda a lista e enfileira
-- registros offline com esses códigos; apagar ou renomear um código faria o
-- servidor recusar registros já feitos. Para tirar um sinal da lista, mude o
-- status. Erros de dado usam SQLSTATE 22023 (o app trata como permanente e a
-- fila de sincronização segue).

create function public.proteger_codigo_sinal_alarme() returns trigger
language plpgsql
set search_path = public, extensions, pg_temp
as $$
begin
  if tg_op = 'UPDATE' and new.codigo = old.codigo then
    return new;
  end if;
  raise exception 'sinal de alarme não pode ser apagado nem renomeado; altere o status'
    using errcode = '22023';
end $$;

create trigger sinais_alarme_codigo_estavel
  before delete or update of codigo on public.sinais_alarme
  for each row execute function public.proteger_codigo_sinal_alarme();

create trigger sinais_alarme_sem_truncate
  before truncate on public.sinais_alarme
  for each statement execute function public.proteger_codigo_sinal_alarme();

revoke execute on function public.proteger_codigo_sinal_alarme() from public, anon, authenticated;

create or replace function public.validar_alarmes_sintomas() returns trigger
language plpgsql
set search_path = public, extensions, pg_temp
as $$
begin
  if exists (
    select 1 from unnest(new.alarmes) c
     where c is null or c not in (select codigo from public.sinais_alarme)
  ) then
    raise exception 'sinal de alarme desconhecido' using errcode = '22023';
  end if;
  return new;
end $$;
