-- ═══════════════════════════════════════════════════════════════
-- CORE STUDIO · 25 · El admin puede corregir el nombre de una alumna
-- Ejecutar después de 24_liberar_otra_clase.sql (SQL Editor > New query > Run)
-- ═══════════════════════════════════════════════════════════════

create or replace function public.cs_alumna_nombre(p_token text, p_nombre text) returns json
language plpgsql security definer set search_path = public as $$
declare t bigint; n text;
begin
  if coalesce(cs_rol(), '') <> 'admin' then raise exception 'Solo admin puede cambiar nombres.'; end if;
  n := regexp_replace(trim(coalesce(p_nombre, '')), '\s+', ' ', 'g');
  if length(n) < 2 then raise exception 'Escribe el nombre completo.'; end if;
  update tarjetas set nombre = n where token::text = p_token returning id into t;
  if t is null then raise exception 'No encontramos esa tarjeta.'; end if;
  return cs_json_tarjeta(t, true);
end $$;

grant execute on function public.cs_alumna_nombre(text, text) to authenticated;
