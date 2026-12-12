-- ═══════════════════════════════════════════════════════════════
-- CORE STUDIO · 05 · Lista de alumnas (Fichas 360)
-- Ejecutar después de 04_rutinas.sql
-- ═══════════════════════════════════════════════════════════════
create or replace function public.cs_alumnas() returns json
language plpgsql stable security definer set search_path = public as $$
declare r json;
begin
  if not cs_es_staff() then raise exception 'No autorizado'; end if;
  select coalesce(json_agg(x order by x.nombre), '[]'::json) into r from (
    select t.token, t.nombre, t.codigo, t.plan, t.objetivo, (t.lesiones is not null) as lesion,
      cs_total(t.id) as estrellas,
      cs_nivel(cs_total(t.id))->'actual'->>'nombre' as nivel,
      (select count(*) from movimientos m where m.tarjeta_id = t.id and m.actividad = 'clase' and not m.anulado
         and date_trunc('month', m.creado at time zone 'America/Guayaquil') = date_trunc('month', now() at time zone 'America/Guayaquil')) as clases_mes,
      (select max(creado) from movimientos m where m.tarjeta_id = t.id and m.actividad = 'clase' and not m.anulado) as ultima,
      (select estado from rutinas ru where ru.tarjeta_id = t.id and ru.semana = cs_lunes(cs_hoy_ec())) as rutina,
      t.creado
    from tarjetas t) x;
  return r;
end $$;
