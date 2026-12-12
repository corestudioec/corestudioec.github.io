-- ═══════════════════════════════════════════════════════════════
-- CORE STUDIO · 22 · Fotos de progreso: solo admin (y la propia alumna)
-- Ejecutar después de 21_revisar_avisos.sql (SQL Editor > New query > Run)
-- ═══════════════════════════════════════════════════════════════
create or replace function public.cs_mycore(p_token text) returns json
language plpgsql stable security definer set search_path = public as $$
declare t tarjetas; rol text := cs_rol(); asis int; falt int; r json; dias int := cs_asis_dias();
  ve boolean := coalesce(cs_rol(), '') = 'admin' or cs_es_duena(p_token);
begin
  if rol is null and not cs_es_duena(p_token) then raise exception 'No autorizado'; end if;
  select * into t from tarjetas where token::text = p_token;
  if not found then raise exception 'No encontramos esa tarjeta.'; end if;
  select count(*) filter (where rv.estado = 'asistio'), count(*) filter (where rv.estado = 'falta')
    into asis, falt
  from reservas rv join clases c on c.id = rv.clase_id
  where rv.tarjeta_id = t.id and c.inicio < now() and c.inicio > now() - make_interval(days => dias);
  select json_build_object(
    'foto_perfil', t.foto_perfil, 'nacimiento', t.nacimiento, 'sede', t.sede,
    'plan', t.plan, 'plan_vence', t.plan_vence, 'horario_fijo', t.horario_fijo,
    'asistidas_90', asis, 'faltas_90', falt, 'asis_dias', dias, 'archivada', t.archivada,
    'pct_asistencia', case when asis + falt > 0 then round(100.0 * asis / (asis + falt)) end,
    'reservas', coalesce((select json_agg(json_build_object('inicio', c.inicio, 'tipo', c.tipo, 'coach', c.coach, 'sede', c.sede, 'estado', rv.estado) order by c.inicio)
        from reservas rv join clases c on c.id = rv.clase_id
        where rv.tarjeta_id = t.id and rv.estado in ('confirmada','espera') and c.inicio > now() and not c.cancelada), '[]'::json),
    've_fotos', ve,
    'edita_datos', rol in ('recepcion','admin'),
    'fotos', case when ve then coalesce((
        select json_agg(json_build_object('id', f.id, 'path', f.path, 'nota', f.nota, 'creado', f.creado) order by f.creado desc)
        from fotos_progreso f where f.tarjeta_id = t.id), '[]'::json) end
  ) into r;
  return r;
end $$;
