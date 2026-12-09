-- Foto do prato: a IA reconhece os itens e estima os gramas; a proteína dos
-- itens conhecidos sai da TACO (tabela `alimentos`). A foto nunca é guardada:
-- `analises_prato` registra só quem analisou e quando, para o limite do gratuito.

create table public.alimentos (
  codigo text primary key,
  nome text not null,
  item_taco smallint not null,
  proteina_100g numeric(5, 1) not null check (proteina_100g between 0 and 100)
);
comment on table public.alimentos is
  'TACO/NEPA-Unicamp, 4ª edição, Tabela 1. Mesma fonte de supabase/conteudo/catalogos/ingredientes_taco.py.';

alter table public.alimentos enable row level security;
create policy alimentos_select on public.alimentos for select to authenticated using (true);
revoke all on public.alimentos from anon, authenticated;
grant select on public.alimentos to authenticated;

insert into public.alimentos (codigo, nome, item_taco, proteina_100g) values
  ('arroz', 'arroz branco cozido', 3, 2.5),
  ('integral', 'arroz integral cozido', 1, 2.6),
  ('aveia', 'aveia em flocos', 7, 13.9),
  ('pao', 'pão integral de trigo', 52, 9.4),
  ('abobora', 'abóbora cabotiá cozida', 64, 1.4),
  ('abobrinha', 'abobrinha cozida', 70, 1.1),
  ('batata', 'batata inglesa cozida', 91, 1.2),
  ('doce', 'batata-doce cozida', 88, 0.6),
  ('beterraba', 'beterraba cozida', 97, 1.3),
  ('brocolis', 'brócolis cozido', 100, 2.1),
  ('cenoura', 'cenoura cozida', 109, 0.8),
  ('chuchu', 'chuchu cozido', 112, 0.4),
  ('couveflor', 'couve-flor cozida', 118, 1.9),
  ('mandioca', 'mandioca cozida', 129, 0.6),
  ('abacaxi', 'abacaxi', 164, 0.9),
  ('banana', 'banana-prata', 182, 1.3),
  ('goiaba', 'goiaba vermelha', 200, 1.1),
  ('laranja', 'laranja-pera', 214, 1.0),
  ('maca', 'maçã Fuji com casca', 222, 0.3),
  ('mamao', 'mamão Formosa', 225, 0.8),
  ('manga', 'manga Palmer', 229, 0.4),
  ('melancia', 'melancia', 235, 0.9),
  ('melao', 'melão', 236, 0.7),
  ('morango', 'morango', 239, 0.9),
  ('pera', 'pera Williams', 243, 0.6),
  ('uva', 'uva Itália', 256, 0.7),
  ('atum', 'atum em conserva em óleo', 277, 26.2),
  ('sardinha', 'sardinha em conserva em óleo', 319, 15.9),
  ('patinho', 'patinho bovino grelhado', 377, 35.9),
  ('frango', 'peito de frango grelhado', 410, 32.0),
  ('iogurte', 'iogurte natural integral', 448, 4.1),
  ('ricota', 'ricota', 469, 12.6),
  ('ovo', 'ovo de galinha cozido', 488, 13.3),
  ('cuscuz', 'cuscuz de milho cozido', 533, 2.2),
  ('amendoim', 'amendoim torrado', 558, 22.5),
  ('carioca', 'feijão carioca cozido', 561, 4.8),
  ('fradinho', 'feijão-fradinho cozido', 563, 5.1),
  ('preto', 'feijão preto cozido', 567, 4.5),
  ('lentilha', 'lentilha cozida', 577, 6.3),
  ('tofu', 'tofu', 584, 6.6),
  ('caju', 'castanha-de-caju torrada', 588, 18.5);

create table public.analises_prato (
  id uuid primary key default gen_random_uuid(),
  paciente_id uuid not null references public.pacientes (id) on delete cascade,
  criado_em timestamptz not null default now()
);
create index analises_prato_paciente_data on public.analises_prato (paciente_id, criado_em);

alter table public.analises_prato enable row level security;
create policy analises_prato_select_proprio on public.analises_prato
  for select to authenticated using (paciente_id = (select auth.uid()));
revoke all on public.analises_prato from anon, authenticated;
grant select on public.analises_prato to authenticated;

insert into public.parametros (chave, valor, unidade, descricao, status) values
  ('fotos_prato_semana_gratis', 3, 'fotos', 'Fotos do prato por 7 dias no plano gratuito.', 'revisado'),
  ('fotos_prato_dia_premium', 30, 'fotos', 'Teto de fotos do prato por 24 horas no Premium (custo).', 'revisado')
on conflict (chave) do nothing;

-- Versão do texto de consentimento da foto que vale hoje. Mudou o texto (por
-- exemplo, depois da revisão jurídica)? Nova migração com a nova versão: os
-- aceites antigos deixam de valer e o app pede de novo.
create function public.versao_consentimento_foto() returns text
language sql immutable
set search_path = public, extensions, pg_temp
as $$ select 'foto-2026-12-09'::text $$;

-- A pessoa aceitou o envio da foto, na versão atual, e não revogou?
create function public.consentimento_foto_ativo() returns boolean
language sql stable security definer
set search_path = public, extensions, pg_temp
as $$
  select exists (
    select 1 from public.consentimentos
     where usuario_id = auth.uid() and finalidade = 'analise_foto'
       and versao_texto = public.versao_consentimento_foto() and revogado_em is null)
$$;
revoke execute on function public.consentimento_foto_ativo() from public, anon;
grant execute on function public.consentimento_foto_ativo() to authenticated;

-- Retira o consentimento de envio da foto (LGPD, art. 8º, § 5º).
create function public.revogar_consentimento_foto() returns void
language plpgsql security definer
set search_path = public, extensions, pg_temp
as $$
begin
  if auth.uid() is null then
    raise exception 'faça login para continuar';
  end if;
  update public.consentimentos set revogado_em = now()
   where usuario_id = auth.uid() and finalidade = 'analise_foto' and revogado_em is null;
end $$;
revoke execute on function public.revogar_consentimento_foto() from public, anon;
grant execute on function public.revogar_consentimento_foto() to authenticated;

-- Reserva uma análise: exige o consentimento atual; gratuito até
-- `fotos_prato_semana_gratis` por 7 dias; Premium até `fotos_prato_dia_premium`
-- por 24 horas (teto de custo). Recusada não grava nada. A data é sempre a do
-- servidor.
create function public.reservar_analise_prato()
returns jsonb
language plpgsql security definer
set search_path = public, extensions, pg_temp
as $$
declare
  v_uid uuid := auth.uid();
  v_premium boolean;
  v_limite integer;
  v_usadas integer;
  v_id uuid;
begin
  if v_uid is null then
    raise exception 'faça login para continuar';
  end if;
  if not exists (select 1 from public.pacientes where id = v_uid) then
    raise exception 'conclua seu cadastro para analisar fotos';
  end if;
  if not public.consentimento_foto_ativo() then
    raise exception 'aceite o envio da foto para analisar';
  end if;

  -- uma reserva por vez para a mesma pessoa
  perform pg_advisory_xact_lock(hashtext('analise_prato:' || v_uid::text));

  v_premium := public.e_premium(v_uid);
  if v_premium then
    v_limite := public.parametro('fotos_prato_dia_premium');
    select count(*) into v_usadas from public.analises_prato
     where paciente_id = v_uid and criado_em > now() - interval '24 hours';
  else
    v_limite := public.parametro('fotos_prato_semana_gratis');
    select count(*) into v_usadas from public.analises_prato
     where paciente_id = v_uid and criado_em > now() - interval '7 days';
  end if;

  if v_usadas >= v_limite then
    return jsonb_build_object('permitido', false, 'premium', v_premium, 'restantes', 0,
                              'motivo', case when v_premium then 'limite_diario' else 'limite' end);
  end if;
  insert into public.analises_prato (paciente_id) values (v_uid) returning id into v_id;
  return jsonb_build_object('permitido', true, 'premium', v_premium, 'id', v_id,
                            'restantes', case when v_premium then null else v_limite - v_usadas - 1 end);
end $$;
revoke execute on function public.reservar_analise_prato() from public, anon;
grant execute on function public.reservar_analise_prato() to authenticated;

-- Devolve uma reserva cuja análise falhou (o modelo não respondeu), para não
-- contar no limite. Só a própria reserva, feita nos últimos 10 minutos.
create function public.devolver_analise_prato(p_id uuid) returns void
language plpgsql security definer
set search_path = public, extensions, pg_temp
as $$
begin
  if auth.uid() is null then
    raise exception 'faça login para continuar';
  end if;
  delete from public.analises_prato
   where id = p_id and paciente_id = auth.uid() and criado_em > now() - interval '10 minutes';
end $$;
revoke execute on function public.devolver_analise_prato(uuid) from public, anon;
grant execute on function public.devolver_analise_prato(uuid) to authenticated;

-- Proteína de cada item reconhecido. Com `codigo` da tabela `alimentos`:
-- gramas x proteína por 100 g da TACO (fonte 'taco'). Sem código conhecido:
-- a estimativa da IA (fonte 'ia'). Não lê dado de ninguém: security invoker.
create function public.proteina_dos_itens(p_itens jsonb)
returns jsonb
language plpgsql stable
set search_path = public, extensions, pg_temp
as $$
declare
  v_item jsonb;
  v_nome text;
  v_gramas numeric;
  v_ia numeric;
  v_alimento public.alimentos;
  v_proteina numeric;
  v_saida jsonb := '[]';
begin
  if p_itens is null or jsonb_typeof(p_itens) <> 'array' or jsonb_array_length(p_itens) > 20 then
    raise exception 'itens inválidos';
  end if;
  for v_item in select value from jsonb_array_elements(p_itens) loop
    begin
      v_gramas := (v_item ->> 'gramas')::numeric;
      v_ia := coalesce((v_item ->> 'proteina_g_ia')::numeric, 0);
    exception when others then
      raise exception 'itens inválidos';
    end;
    v_nome := left(btrim(coalesce(v_item ->> 'nome', '')), 80);
    if v_gramas is null or v_gramas = 'NaN' or v_gramas < 0 or v_gramas > 2000
       or v_ia = 'NaN' or v_ia < 0 or v_ia > 300 or v_nome = '' then
      raise exception 'itens inválidos';
    end if;

    select * into v_alimento from public.alimentos where codigo = v_item ->> 'codigo';
    if found then
      v_proteina := round(v_gramas * v_alimento.proteina_100g / 100, 1);
      v_saida := v_saida || jsonb_build_object(
        'codigo', v_alimento.codigo, 'nome', v_nome, 'gramas', v_gramas,
        'proteina_g', v_proteina, 'proteina_100g', v_alimento.proteina_100g, 'fonte', 'taco');
    else
      v_proteina := round(v_ia, 1);
      v_saida := v_saida || jsonb_build_object(
        'codigo', null, 'nome', v_nome, 'gramas', v_gramas,
        'proteina_g', v_proteina,
        'proteina_100g', case when v_gramas > 0 then round(v_proteina * 100 / v_gramas, 1) else 0 end,
        'fonte', 'ia');
    end if;
  end loop;
  return v_saida;
end $$;
revoke execute on function public.proteina_dos_itens(jsonb) from public, anon;
grant execute on function public.proteina_dos_itens(jsonb) to authenticated;

-- Exportação de dados pessoais inclui as datas das análises de foto.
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
      'consentimentos', coalesce((select jsonb_agg(to_jsonb(c) - 'titular_hash' order by c.aceito_em, c.id)
                                    from public.consentimentos c where c.usuario_id = v_uid), '[]'::jsonb),
      'assinaturas', coalesce((select jsonb_agg(to_jsonb(s) - 'titular_hash' order by s.valida_ate, s.id)
                                 from public.assinaturas s where s.paciente_id = v_uid), '[]'::jsonb),
      'analises_prato', coalesce((select jsonb_agg(x.criado_em order by x.criado_em)
                                    from public.analises_prato x where x.paciente_id = v_uid), '[]'::jsonb)
    );
  end if;

  return v_saida || jsonb_build_object('gerado_em', now());
end $$;
