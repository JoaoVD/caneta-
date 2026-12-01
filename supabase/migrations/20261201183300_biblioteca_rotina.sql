create type public.momento_refeicao as enum ('cafe', 'lanche_manha', 'almoco', 'lanche', 'jantar', 'ceia');
create type public.resultado_refeicao as enum ('sugerida', 'outra', 'pulada');
create type public.resultado_treino as enum ('feito', 'parcial', 'nao_feito');

create table public.receitas (
  codigo text primary key,
  nome text not null,
  momentos public.momento_refeicao[] not null check (cardinality(momentos) > 0),
  padroes public.padrao_alimentar[] not null check (cardinality(padroes) > 0),
  alergenos text[] not null default '{}',
  economica boolean not null default true,
  leve boolean not null default false,
  porcao text not null,
  ingredientes jsonb not null check (jsonb_typeof(ingredientes) = 'array'),
  preparo text not null,
  minutos smallint not null check (minutos > 0),
  proteina_g smallint not null check (proteina_g between 0 and 150),
  status public.status_conteudo not null default 'rascunho'
);

create table public.exercicios (
  codigo text primary key,
  nome text not null,
  grupo text not null,
  descricao text not null,
  locais public.local_treino[] not null check (cardinality(locais) > 0),
  niveis public.nivel_treino[] not null check (cardinality(niveis) > 0),
  contraindicacoes text[] not null default '{}',
  series smallint not null check (series > 0),
  repeticoes text not null,
  descanso_s smallint not null check (descanso_s > 0),
  alternativa_codigo text references public.exercicios(codigo),
  ilustracao_url text check (ilustracao_url ~ '^https://'),
  status public.status_conteudo not null default 'rascunho'
);

alter table public.receitas enable row level security;
alter table public.exercicios enable row level security;
revoke all on public.receitas, public.exercicios from public, anon, authenticated;
grant select on public.receitas, public.exercicios to authenticated;
grant all on public.receitas, public.exercicios to service_role;
create policy receitas_revisadas on public.receitas for select to authenticated
  using (status = 'revisado' and (select public.e_premium(auth.uid())));
create policy exercicios_revisados on public.exercicios for select to authenticated
  using (status = 'revisado' and (select public.e_premium(auth.uid())));

create table public.registros_refeicao (
  id uuid primary key default gen_random_uuid(),
  paciente_id uuid not null references public.pacientes (id) on delete cascade,
  dia date not null,
  momento public.momento_refeicao not null,
  resultado public.resultado_refeicao not null,
  receita_codigo text,
  proteina_g smallint not null check (proteina_g between 0 and 150),
  meta_g smallint check (meta_g between 1 and 500),
  atualizado_em timestamptz not null,
  unique (paciente_id, dia, momento),
  check ((resultado = 'sugerida') = (receita_codigo is not null)),
  check (resultado <> 'pulada' or proteina_g = 0)
);

create table public.registros_treino (
  id uuid primary key default gen_random_uuid(),
  paciente_id uuid not null references public.pacientes (id) on delete cascade,
  dia date not null,
  resultado public.resultado_treino not null,
  atualizado_em timestamptz not null default now(),
  unique (paciente_id, dia)
);

alter table public.registros_refeicao enable row level security;
alter table public.registros_treino enable row level security;
revoke all on public.registros_refeicao, public.registros_treino from public, anon, authenticated;
grant select, insert, update on public.registros_refeicao, public.registros_treino to authenticated;
grant all on public.registros_refeicao, public.registros_treino to service_role;

-- O titular mantém acesso aos próprios registros após expirar o Premium.
-- A fila pode enviar registros feitos durante uma assinatura que já expirou.
create policy refeicoes_proprias on public.registros_refeicao for all to authenticated
  using (paciente_id = (select auth.uid()))
  with check (paciente_id = (select auth.uid()));
create policy treinos_proprios on public.registros_treino for all to authenticated
  using (paciente_id = (select auth.uid()))
  with check (paciente_id = (select auth.uid()));

create function public.validar_registro_rotina() returns trigger
language plpgsql
set search_path = public, extensions, pg_temp
as $$
begin
  if tg_op = 'UPDATE' then
    if (new.paciente_id, new.dia) is distinct from (old.paciente_id, old.dia) then
      raise exception 'o registro deve permanecer no mesmo dia';
    end if;
    if new.atualizado_em <= old.atualizado_em then
      return null;
    end if;
  end if;
  if new.dia > (now() at time zone 'America/Sao_Paulo')::date
      or new.atualizado_em > now() + interval '5 minutes' then
    raise exception 'a data do registro está no futuro';
  end if;
  return new;
end;
$$;

create trigger refeicoes_validar before insert or update on public.registros_refeicao
  for each row execute function public.validar_registro_rotina();
create trigger treinos_validar before insert or update on public.registros_treino
  for each row execute function public.validar_registro_rotina();
