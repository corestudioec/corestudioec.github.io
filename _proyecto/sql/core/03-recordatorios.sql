-- ═══════════════════════════════════════════════════════════════
-- CORE STUDIO · 03 · Clases por día + teléfono para recordatorios
-- Ejecutar después de 02_coach.sql
-- ═══════════════════════════════════════════════════════════════
create or replace function public.cs_clases_dia(p_dia date default null) returns json
language plpgsql stable security definer set search_path = public as $$
declare r json; d date := coalesce(p_dia, cs_hoy_ec()); ver_tel boolean := coalesce(cs_rol(), '') in ('admin','recepcion');
begin
  if not cs_es_staff() then raise exception 'No autorizado'; end if;
  select coalesce(json_agg(json_build_object(
      'id', c.id, 'tipo', c.tipo, 'coach', c.coach, 'inicio', c.inicio, 'cupos', c.cupos, 'ocupados', c.ocupados,
      'alumnas', coalesce((
        select json_agg(json_build_object('token', t.token, 'nombre', t.nombre, 'objetivo', t.objetivo, 'lesiones', t.lesiones,
                 'estado', rv.estado, 'telefono', case when ver_tel then t.telefono end)
               order by (rv.estado = 'espera'), t.nombre)
        from reservas rv join tarjetas t on t.id = rv.tarjeta_id
        where rv.clase_id = c.id and rv.estado in ('confirmada','asistio','espera')), '[]'::json))
    order by c.inicio), '[]'::json) into r
  from clases c
  where not c.cancelada and (c.inicio at time zone 'America/Guayaquil')::date = d;
  return r;
end $$;
