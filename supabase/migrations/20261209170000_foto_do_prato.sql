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
  ('fotos_prato_semana_gratis', 3, 'fotos', 'Fotos do prato por 7 dias no plano gratuito.', 'revisado')
on conflict (chave) do nothing;

-- Reserva uma análise: exige o consentimento `analise_foto`; Premium sem limite;
-- gratuito até o parâmetro por 7 dias. Recusada não grava nada.
create function public.reservar_analise_prato(p_agora timestamptz default now())
returns jsonb
language plpgsql security definer
set search_path = public, extensions, pg_temp
as $$
declare
  v_uid uuid := auth.uid();
  v_limite integer;
  v_usadas integer;
begin
  if v_uid is null then
    raise exception 'faça login para continuar';
  end if;
  if not exists (select 1 from public.pacientes where id = v_uid) then
    raise exception 'conclua seu cadastro para analisar fotos';
  end if;
  if not exists (
    select 1 from public.consentimentos
     where usuario_id = v_uid and finalidade = 'analise_foto' and revogado_em is null
  ) then
    raise exception 'aceite o envio da foto para analisar';
  end if;

  -- uma reserva por vez para a mesma pessoa
  perform pg_advisory_xact_lock(hashtext('analise_prato:' || v_uid::text));

  if public.e_premium(v_uid) then
    insert into public.analises_prato (paciente_id, criado_em) values (v_uid, p_agora);
    return jsonb_build_object('permitido', true, 'premium', true, 'restantes', null);
  end if;

  v_limite := public.parametro('fotos_prato_semana_gratis');
  select count(*) into v_usadas from public.analises_prato
   where paciente_id = v_uid and criado_em > p_agora - interval '7 days' and criado_em <= p_agora;
  if v_usadas >= v_limite then
    return jsonb_build_object('permitido', false, 'premium', false, 'restantes', 0);
  end if;
  insert into public.analises_prato (paciente_id, criado_em) values (v_uid, p_agora);
  return jsonb_build_object('permitido', true, 'premium', false,
                            'restantes', v_limite - v_usadas - 1);
end $$;
revoke execute on function public.reservar_analise_prato(timestamptz) from public, anon;
grant execute on function public.reservar_analise_prato(timestamptz) to authenticated;

-- Proteína de cada item reconhecido. Com `codigo` da tabela `alimentos`:
-- gramas x proteína por 100 g da TACO (fonte 'taco'). Sem código conhecido:
-- a estimativa da IA (fonte 'ia').
create function public.proteina_dos_itens(p_itens jsonb)
returns jsonb
language plpgsql stable security definer
set search_path = public, extensions, pg_temp
as $$
declare
  v_item jsonb;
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
    if v_gramas is null or v_gramas < 0 or v_gramas > 2000 or v_ia < 0 or v_ia > 300
       or coalesce(btrim(v_item ->> 'nome'), '') = '' then
      raise exception 'itens inválidos';
    end if;

    select * into v_alimento from public.alimentos where codigo = v_item ->> 'codigo';
    if found then
      v_proteina := round(v_gramas * v_alimento.proteina_100g / 100, 1);
      v_saida := v_saida || jsonb_build_object(
        'codigo', v_alimento.codigo, 'nome', v_item ->> 'nome', 'gramas', v_gramas,
        'proteina_g', v_proteina, 'proteina_100g', v_alimento.proteina_100g, 'fonte', 'taco');
    else
      v_proteina := round(v_ia, 1);
      v_saida := v_saida || jsonb_build_object(
        'codigo', null, 'nome', v_item ->> 'nome', 'gramas', v_gramas,
        'proteina_g', v_proteina,
        'proteina_100g', case when v_gramas > 0 then round(v_proteina * 100 / v_gramas, 1) else 0 end,
        'fonte', 'ia');
    end if;
  end loop;
  return v_saida;
end $$;
revoke execute on function public.proteina_dos_itens(jsonb) from public, anon;
grant execute on function public.proteina_dos_itens(jsonb) to authenticated;
