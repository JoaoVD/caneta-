-- Detalhes informados pelo paciente, separados da ficha de treino sugerida.
create function public.series_treino_validas(p_series jsonb) returns boolean
language plpgsql immutable strict
set search_path = public, extensions, pg_temp
as $$
declare
  v_item jsonb;
  v_chave text;
  v_vistas text[] := '{}';
  v_serie numeric;
  v_repeticoes numeric;
  v_carga numeric;
begin
  if jsonb_typeof(p_series) <> 'array' then return false; end if;
  if jsonb_array_length(p_series) > 200 then return false; end if;

  for v_item in select value from jsonb_array_elements(p_series) loop
    if jsonb_typeof(v_item) <> 'object'
       or jsonb_typeof(v_item->'exercicio') is distinct from 'string'
       or jsonb_typeof(v_item->'nome') is distinct from 'string'
       or jsonb_typeof(v_item->'serie') is distinct from 'number'
       or jsonb_typeof(v_item->'repeticoes') is distinct from 'number'
       or not (v_item ? 'carga_kg') then
      return false;
    end if;
    if (v_item - array['exercicio', 'nome', 'serie', 'repeticoes', 'carga_kg']) <> '{}'::jsonb
       or char_length(v_item->>'exercicio') not between 1 and 120
       or (v_item->>'exercicio') !~ '^[a-z0-9_-]+$'
       or char_length(btrim(v_item->>'nome')) not between 1 and 120 then
      return false;
    end if;

    v_serie := (v_item->>'serie')::numeric;
    v_repeticoes := (v_item->>'repeticoes')::numeric;
    if v_serie not between 1 and 20 or trunc(v_serie) <> v_serie
       or v_repeticoes not between 1 and 999 or trunc(v_repeticoes) <> v_repeticoes then
      return false;
    end if;
    if jsonb_typeof(v_item->'carga_kg') = 'number' then
      v_carga := (v_item->>'carga_kg')::numeric;
      if v_carga not between 0 and 9999.99 or round(v_carga, 2) <> v_carga then
        return false;
      end if;
    elsif jsonb_typeof(v_item->'carga_kg') <> 'null' then
      return false;
    end if;

    v_chave := (v_item->>'exercicio') || ':' || trunc(v_serie)::text;
    if v_chave = any(v_vistas) then return false; end if;
    v_vistas := array_append(v_vistas, v_chave);
  end loop;
  return true;
end;
$$;

revoke execute on function public.series_treino_validas(jsonb) from public, anon;
grant execute on function public.series_treino_validas(jsonb) to authenticated, service_role;

alter table public.registros_treino
  add column series_realizadas jsonb not null default '[]'::jsonb
    constraint treino_series_realizadas_validas check (public.series_treino_validas(series_realizadas));
