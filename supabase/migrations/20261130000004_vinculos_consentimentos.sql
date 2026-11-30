create type public.finalidade_consentimento as enum ('uso_app', 'compartilhar_medico');

create table public.consentimentos (
  id uuid primary key default gen_random_uuid(),
  usuario_id uuid not null references public.perfis (id) on delete cascade,
  finalidade public.finalidade_consentimento not null,
  versao_texto text not null,
  medico_id uuid references public.medicos (id) on delete set null,
  aceito_em timestamptz not null default now(),
  revogado_em timestamptz
);

create table public.vinculos (
  id uuid primary key default gen_random_uuid(),
  paciente_id uuid not null references public.pacientes (id) on delete cascade,
  medico_id uuid not null references public.medicos (id) on delete cascade,
  ativo boolean not null default true,
  criado_em timestamptz not null default now(),
  revogado_em timestamptz,
  proximo_retorno date
);

create unique index vinculos_um_ativo on public.vinculos (paciente_id, medico_id) where ativo;
create index vinculos_medico on public.vinculos (medico_id) where ativo;
create index consentimentos_usuario on public.consentimentos (usuario_id);

alter table public.vinculos enable row level security;
alter table public.consentimentos enable row level security;

-- Helpers security definer: evitam recursão de RLS entre perfis/medicos/vinculos.
create function public.medico_ve_paciente(p_paciente uuid) returns boolean
language sql stable security definer
set search_path = public, extensions, pg_temp
as $$
  select exists (
    select 1 from public.vinculos v
      join public.medicos m on m.id = v.medico_id
     where v.paciente_id = p_paciente and v.medico_id = auth.uid() and v.ativo
       and m.status = 'verificado'
  )
$$;

create function public.paciente_ve_medico(p_medico uuid) returns boolean
language sql stable security definer
set search_path = public, extensions, pg_temp
as $$
  select exists (
    select 1 from public.vinculos
     where medico_id = p_medico and paciente_id = auth.uid() and ativo
  )
$$;

-- Escrita só pelas funções: sem policies de insert/update/delete.
create policy vinculos_select on public.vinculos
  for select to authenticated
  using (paciente_id = auth.uid() or (medico_id = auth.uid() and ativo));

create policy consentimentos_select on public.consentimentos
  for select to authenticated using (usuario_id = auth.uid());

create policy medicos_select_paciente on public.medicos
  for select to authenticated using (public.paciente_ve_medico(id));

create policy perfis_select_vinculados on public.perfis
  for select to authenticated
  using (public.medico_ve_paciente(id) or public.paciente_ve_medico(id));

-- Médico vinculado e verificado lê o cadastro e o tratamento do paciente (somente leitura).
create policy pacientes_select_medico on public.pacientes
  for select to authenticated using (public.medico_ve_paciente(id));
create policy tratamentos_select_medico on public.tratamentos
  for select to authenticated using (public.medico_ve_paciente(paciente_id));

create function public.registrar_consentimento(
  p_finalidade public.finalidade_consentimento, p_versao text
) returns uuid
language plpgsql security definer
set search_path = public, extensions, pg_temp
as $$
declare
  v_id uuid;
begin
  if auth.uid() is null then
    raise exception 'não autenticado';
  end if;
  if p_finalidade <> 'uso_app' then
    raise exception 'use vincular_medico para compartilhar com médico';
  end if;
  if nullif(btrim(p_versao), '') is null then
    raise exception 'versão do consentimento obrigatória';
  end if;
  insert into public.consentimentos (usuario_id, finalidade, versao_texto)
  values (auth.uid(), p_finalidade, p_versao)
  returning id into v_id;
  return v_id;
end $$;

create function public.vincular_medico(p_codigo text, p_versao_consentimento text) returns uuid
language plpgsql security definer
set search_path = public, extensions, pg_temp
as $$
declare
  v_paciente uuid;
  v_medico uuid;
  v_id uuid;
begin
  if nullif(btrim(p_versao_consentimento), '') is null then
    raise exception 'versão do consentimento obrigatória';
  end if;
  -- trava a linha do paciente: chamadas concorrentes se serializam e o limite vale
  select id into v_paciente from public.pacientes where id = auth.uid() for update;
  if v_paciente is null then
    raise exception 'apenas pacientes vinculam médicos';
  end if;

  select id into v_medico from public.medicos
   where codigo = upper(btrim(p_codigo)) and status = 'verificado';
  if v_medico is null then
    raise exception 'código inválido ou médico não verificado';
  end if;

  if exists (select 1 from public.vinculos
              where paciente_id = v_paciente and medico_id = v_medico and ativo) then
    raise exception 'médico já vinculado';
  end if;
  if (select count(*) from public.vinculos where paciente_id = v_paciente and ativo) >= 3 then
    raise exception 'limite de 3 médicos';
  end if;

  insert into public.consentimentos (usuario_id, finalidade, versao_texto, medico_id)
  values (v_paciente, 'compartilhar_medico', p_versao_consentimento, v_medico);

  insert into public.vinculos (paciente_id, medico_id)
  values (v_paciente, v_medico)
  returning id into v_id;
  return v_id;
end $$;

create function public.desvincular_medico(p_medico uuid) returns void
language plpgsql security definer
set search_path = public, extensions, pg_temp
as $$
declare
  v_paciente uuid;
begin
  select id into v_paciente from public.pacientes where id = auth.uid() for update;
  if v_paciente is null then
    raise exception 'apenas pacientes desvinculam médicos';
  end if;

  update public.vinculos
     set ativo = false, revogado_em = now()
   where paciente_id = v_paciente and medico_id = p_medico and ativo;
  if not found then
    raise exception 'vínculo não encontrado';
  end if;

  update public.consentimentos
     set revogado_em = now()
   where usuario_id = v_paciente and medico_id = p_medico
     and finalidade = 'compartilhar_medico' and revogado_em is null;
end $$;

create function public.definir_retorno(p_paciente uuid, p_data date) returns void
language plpgsql security definer
set search_path = public, extensions, pg_temp
as $$
begin
  update public.vinculos v
     set proximo_retorno = p_data
   where v.paciente_id = p_paciente and v.medico_id = auth.uid() and v.ativo
     and exists (select 1 from public.medicos m
                  where m.id = v.medico_id and m.status = 'verificado');
  if not found then
    raise exception 'sem vínculo ativo com o paciente';
  end if;
end $$;

-- Funções públicas só para usuários autenticados.
revoke execute on function
  public.registrar_consentimento(public.finalidade_consentimento, text),
  public.vincular_medico(text, text),
  public.desvincular_medico(uuid),
  public.definir_retorno(uuid, date),
  public.medico_ve_paciente(uuid),
  public.paciente_ve_medico(uuid)
  from public, anon;
grant execute on function
  public.registrar_consentimento(public.finalidade_consentimento, text),
  public.vincular_medico(text, text),
  public.desvincular_medico(uuid),
  public.definir_retorno(uuid, date),
  public.medico_ve_paciente(uuid),
  public.paciente_ve_medico(uuid)
  to authenticated;
