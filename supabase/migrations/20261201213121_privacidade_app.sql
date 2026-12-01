create function public.baixar_meus_dados() returns jsonb
language sql stable security definer
set search_path = public, extensions, pg_temp
as $$
  select public.exportar_meus_dados() || jsonb_build_object(
    'email', (select email from auth.users where id = (select auth.uid())),
    'refeicoes', (select coalesce(jsonb_agg(to_jsonb(r) order by dia, momento), '[]')
      from public.registros_refeicao r where paciente_id = (select auth.uid())),
    'treinos', (select coalesce(jsonb_agg(to_jsonb(t) order by dia), '[]')
      from public.registros_treino t where paciente_id = (select auth.uid()))
  )
$$;
revoke execute on function public.baixar_meus_dados() from public, anon;
grant execute on function public.baixar_meus_dados() to authenticated;

create function public.bloquear_perfil_em_exclusao() returns trigger
language plpgsql security definer
set search_path = public, extensions, pg_temp
as $$
begin
  if exists (select 1 from public.exclusoes_pendentes where usuario_id = new.id) then
    raise exception 'conta em exclusão';
  end if;
  return new;
end;
$$;
create trigger perfis_bloquear_recriacao_em_exclusao before insert on public.perfis
  for each row execute function public.bloquear_perfil_em_exclusao();
revoke execute on function public.bloquear_perfil_em_exclusao() from public, anon, authenticated;
