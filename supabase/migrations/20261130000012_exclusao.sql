-- Exclusão de conta com retenção legal (LGPD, spec 10.1): consentimentos e
-- assinaturas sobrevivem à conta, sem dono, identificados só pelo titular_hash.

-- FKs de retenção: o dono vira null em vez de apagar a linha.
alter table public.consentimentos drop constraint consentimentos_usuario_id_fkey;
alter table public.consentimentos alter column usuario_id drop not null;
alter table public.consentimentos
  add constraint consentimentos_usuario_id_fkey
  foreign key (usuario_id) references public.perfis (id) on delete set null;

alter table public.assinaturas drop constraint assinaturas_paciente_id_fkey;
alter table public.assinaturas alter column paciente_id drop not null;
alter table public.assinaturas
  add constraint assinaturas_paciente_id_fkey
  foreign key (paciente_id) references public.pacientes (id) on delete set null;

-- Hash do titular: prova de quem era o dono mesmo depois de apagado.
alter table public.consentimentos add column titular_hash text;
alter table public.assinaturas add column titular_hash text;
update public.consentimentos set titular_hash = public.hash_titular(usuario_id);
update public.assinaturas set titular_hash = public.hash_titular(paciente_id);
alter table public.consentimentos alter column titular_hash set not null;
alter table public.assinaturas alter column titular_hash set not null;

create function public.preencher_titular_hash_consentimento() returns trigger
language plpgsql
set search_path = public, extensions, pg_temp
as $$
begin
  new.titular_hash := coalesce(new.titular_hash, public.hash_titular(new.usuario_id));
  return new;
end $$;

create function public.preencher_titular_hash_assinatura() returns trigger
language plpgsql
set search_path = public, extensions, pg_temp
as $$
begin
  new.titular_hash := coalesce(new.titular_hash, public.hash_titular(new.paciente_id));
  return new;
end $$;

create trigger consentimentos_titular_hash before insert on public.consentimentos
  for each row execute function public.preencher_titular_hash_consentimento();
create trigger assinaturas_titular_hash before insert on public.assinaturas
  for each row execute function public.preencher_titular_hash_assinatura();

-- Fila de remoção do login: uma Edge Function com service_role apaga auth.users depois.
create table public.exclusoes_pendentes (
  usuario_id uuid primary key,
  solicitado_em timestamptz not null default now()
);
alter table public.exclusoes_pendentes enable row level security;
revoke all on public.exclusoes_pendentes from anon, authenticated;
grant all on public.exclusoes_pendentes to service_role;

create function public.excluir_minha_conta(p_confirmacao text) returns void
language plpgsql security definer
set search_path = public, extensions, pg_temp
as $$
declare
  v_uid uuid := auth.uid();
begin
  if v_uid is null then
    raise exception 'faça login para excluir sua conta';
  end if;
  if p_confirmacao is distinct from 'EXCLUIR' then
    raise exception 'digite EXCLUIR para confirmar';
  end if;
  if public.e_admin() then
    raise exception 'conta de administrador não pode ser excluída por aqui';
  end if;

  -- Consentimentos ficam retidos (sem dono), mas revogados.
  update public.consentimentos
     set revogado_em = now()
   where usuario_id = v_uid and revogado_em is null;

  -- Paciente: a cascata leva tratamentos, preferências, registros, vínculos e alertas;
  -- assinaturas e acessos_medico ficam com dono nulo. Médico: vínculos caem em cascata.
  delete from public.pacientes where id = v_uid;
  delete from public.medicos where id = v_uid;
  delete from public.perfis where id = v_uid;

  insert into public.exclusoes_pendentes (usuario_id) values (v_uid)
  on conflict do nothing;
end $$;

revoke execute on function public.excluir_minha_conta(text) from public, anon;
grant execute on function public.excluir_minha_conta(text) to authenticated;

-- A exportação não expõe o titular_hash (campo interno de retenção).
create or replace function public.exportar_meus_dados() returns jsonb
language plpgsql stable security definer
set search_path = public, extensions, pg_temp
as $$
declare
  v_uid uuid := auth.uid();
  v_perfil public.perfis;
  v_saida jsonb;
begin
  if v_uid is null then
    raise exception 'faça login para exportar seus dados';
  end if;

  select * into v_perfil from public.perfis where id = v_uid;
  if v_perfil.id is null then
    raise exception 'perfil não encontrado';
  end if;

  v_saida := jsonb_build_object('perfil', to_jsonb(v_perfil));

  if v_perfil.papel = 'paciente' then
    v_saida := v_saida || jsonb_build_object(
      'paciente', (select to_jsonb(p) from public.pacientes p where p.id = v_uid),
      'tratamentos', coalesce((select jsonb_agg(to_jsonb(t) order by t.inicio, t.criado_em, t.id)
                                 from public.tratamentos t where t.paciente_id = v_uid), '[]'::jsonb),
      'preferencias', (select to_jsonb(f) from public.preferencias f where f.paciente_id = v_uid),
      'aplicacoes', coalesce((select jsonb_agg(to_jsonb(a) order by a.aplicada_em, a.id)
                                from public.aplicacoes a where a.paciente_id = v_uid), '[]'::jsonb),
      'sintomas', coalesce((select jsonb_agg(to_jsonb(s) order by s.dia, s.id)
                              from public.sintomas s where s.paciente_id = v_uid), '[]'::jsonb),
      'pesos', coalesce((select jsonb_agg(to_jsonb(w) order by w.medido_em, w.id)
                           from public.pesos w where w.paciente_id = v_uid), '[]'::jsonb),
      'agua', coalesce((select jsonb_agg(to_jsonb(g) order by g.registrado_em, g.id)
                          from public.agua g where g.paciente_id = v_uid), '[]'::jsonb),
      'vinculos', coalesce((
        select jsonb_agg(jsonb_build_object(
                 'medico_id', v.medico_id,
                 'nome', mp.nome,
                 'especialidade', m.especialidade,
                 'ativo', v.ativo,
                 'criado_em', v.criado_em,
                 'revogado_em', v.revogado_em,
                 'proximo_retorno', v.proximo_retorno
               ) order by v.criado_em, v.id)
          from public.vinculos v
          left join public.medicos m on m.id = v.medico_id
          left join public.perfis mp on mp.id = v.medico_id
         where v.paciente_id = v_uid), '[]'::jsonb),
      'consentimentos', coalesce((select jsonb_agg(to_jsonb(c) - 'titular_hash' order by c.aceito_em, c.id)
                                    from public.consentimentos c where c.usuario_id = v_uid), '[]'::jsonb),
      'assinaturas', coalesce((select jsonb_agg(to_jsonb(s) - 'titular_hash' order by s.valida_ate, s.id)
                                 from public.assinaturas s where s.paciente_id = v_uid), '[]'::jsonb),
      'alertas', coalesce((
        select jsonb_agg(jsonb_build_object(
                 'id', al.id,
                 'tipo', al.tipo,
                 'referencia', al.referencia,
                 'detalhe', al.detalhe,
                 'criado_em', al.criado_em
               ) order by al.criado_em, al.id)
          from public.alertas al where al.paciente_id = v_uid), '[]'::jsonb),
      'acessos_medico', coalesce((
        select jsonb_agg(jsonb_build_object(
                 'nome', mp.nome,
                 'recurso', x.recurso,
                 'acessado_em', x.acessado_em
               ) order by x.acessado_em, x.id)
          from public.acessos_medico x
          left join public.perfis mp on mp.id = x.medico_id
         where x.paciente_id = v_uid), '[]'::jsonb)
    );
  elsif v_perfil.papel = 'medico' then
    v_saida := v_saida || jsonb_build_object(
      'medico', (select to_jsonb(m) from public.medicos m where m.id = v_uid),
      'vinculos', coalesce((
        select jsonb_agg(jsonb_build_object(
                 'paciente_id', v.paciente_id,
                 'ativo', v.ativo,
                 'criado_em', v.criado_em,
                 'revogado_em', v.revogado_em,
                 'proximo_retorno', v.proximo_retorno
               ) order by v.criado_em, v.id)
          from public.vinculos v where v.medico_id = v_uid), '[]'::jsonb),
      'consentimentos', coalesce((select jsonb_agg(to_jsonb(c) - 'titular_hash' order by c.aceito_em, c.id)
                                    from public.consentimentos c where c.usuario_id = v_uid), '[]'::jsonb)
    );
  end if;

  return v_saida || jsonb_build_object('gerado_em', now());
end $$;
