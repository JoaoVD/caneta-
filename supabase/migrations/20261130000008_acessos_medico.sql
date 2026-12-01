create type public.recurso_acesso as enum ('ficha', 'relatorio_mensal', 'relatorio_diario', 'exportacao');

create table public.acessos_medico (
  id bigint generated always as identity primary key,
  medico_id uuid references public.medicos (id) on delete set null,
  paciente_id uuid references public.pacientes (id) on delete set null,
  titular_hash text not null,
  recurso public.recurso_acesso not null,
  acessado_em timestamptz not null default now()
);

create index acessos_medico_paciente on public.acessos_medico (paciente_id, acessado_em desc);
create index acessos_medico_medico on public.acessos_medico (medico_id, acessado_em desc);

alter table public.acessos_medico enable row level security;

-- Escrita só pela função registrar_acesso: sem policies de escrita e sem grant.
revoke all on public.acessos_medico from anon;
revoke insert, update, delete, truncate on public.acessos_medico from authenticated;

create policy acessos_medico_select_paciente on public.acessos_medico
  for select to authenticated using (paciente_id = auth.uid());
create policy acessos_medico_select_medico on public.acessos_medico
  for select to authenticated using (medico_id = auth.uid());
create policy acessos_medico_select_admin on public.acessos_medico
  for select to authenticated using (public.e_admin());

-- Hash estável do titular: permite provar o acesso mesmo depois de o paciente apagar a conta.
create function public.hash_titular(p_id uuid) returns text
language sql immutable
set search_path = public, extensions, pg_temp
as $$
  select encode(extensions.digest(p_id::text, 'sha256'), 'hex')
$$;

create function public.registrar_acesso(p_paciente uuid, p_recurso public.recurso_acesso) returns void
language plpgsql security definer
set search_path = public, extensions, pg_temp
as $$
begin
  if not public.medico_ve_paciente(p_paciente) then
    raise exception 'sem vínculo ativo com o paciente';
  end if;
  insert into public.acessos_medico (medico_id, paciente_id, titular_hash, recurso)
  values (auth.uid(), p_paciente, public.hash_titular(p_paciente), p_recurso);
end $$;

revoke execute on function public.registrar_acesso(uuid, public.recurso_acesso) from public, anon;
grant execute on function public.registrar_acesso(uuid, public.recurso_acesso) to authenticated;
