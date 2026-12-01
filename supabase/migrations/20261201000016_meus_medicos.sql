-- Médicos do paciente logado (tela Meus médicos): todos os vínculos ATIVOS,
-- com qualquer status do médico, para o paciente sempre poder ver e
-- desvincular quem tem o consentimento dele (inclusive médico que voltou a
-- pendente ao trocar o CRM). Só o nome, a especialidade e o status do médico
-- (nada de CRM, celular ou código). A data de retorno só vale de médico
-- verificado: a de um médico pendente ou recusado volta nula.
create function public.meus_medicos()
returns table (
  medico_id uuid,
  nome text,
  especialidade text,
  status public.status_medico,
  proximo_retorno date,
  vinculado_em timestamptz
)
language sql stable security definer
set search_path = public, extensions, pg_temp
as $$
  select v.medico_id,
         p.nome,
         m.especialidade,
         m.status,
         case when m.status = 'verificado' then v.proximo_retorno end,
         v.criado_em
    from public.vinculos v
    join public.medicos m on m.id = v.medico_id
    join public.perfis p on p.id = v.medico_id
   where v.paciente_id = auth.uid()
     and v.ativo
   order by v.criado_em, v.id
$$;

revoke execute on function public.meus_medicos() from public, anon;
grant execute on function public.meus_medicos() to authenticated;
