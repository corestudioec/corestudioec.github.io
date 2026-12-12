-- ═══════════════════════════════════════════════════════════════
-- CORE STUDIO · 28 · Rutinas generales (todo lo cargado en la sección Rutinas lo ven todas las alumnas)
-- Ejecutar después de 27_una_clase_por_dia.sql (SQL Editor > New query > Run)
-- ═══════════════════════════════════════════════════════════════
create or replace function public.cs_rutinas_generales(p_token text) returns json
language plpgsql stable security definer set search_path = public as $$
begin
  if not exists (select 1 from tarjetas where token::text = p_token) then return '[]'::json; end if;
  return (select coalesce(json_agg(json_build_object('id', id, 'nombre', nombre, 'descripcion', descripcion, 'pdf', pdf) order by id desc), '[]'::json)
          from plantillas where activa and coalesce(pdf, '') <> '');
end $$;

grant execute on function public.cs_rutinas_generales(text) to anon, authenticated;
