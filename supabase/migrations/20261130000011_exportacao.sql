-- Exportação dos dados do titular (LGPD): cada pessoa recebe só o que é seu.
-- Somente leitura: não grava nada (nem acessos_medico).
create function public.exportar_meus_dados() returns jsonb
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
      'consentimentos', coalesce((select jsonb_agg(to_jsonb(c) order by c.aceito_em, c.id)
                                    from public.consentimentos c where c.usuario_id = v_uid), '[]'::jsonb),
      'assinaturas', coalesce((select jsonb_agg(to_jsonb(s) order by s.valida_ate, s.id)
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
      'consentimentos', coalesce((select jsonb_agg(to_jsonb(c) order by c.aceito_em, c.id)
                                    from public.consentimentos c where c.usuario_id = v_uid), '[]'::jsonb)
    );
  end if;

  return v_saida || jsonb_build_object('gerado_em', now());
end $$;

revoke execute on function public.exportar_meus_dados() from public, anon;
grant execute on function public.exportar_meus_dados() to authenticated;
