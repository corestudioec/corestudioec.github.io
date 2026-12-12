-- ═══════════════════════════════════════════════════════════════
-- CORE STUDIO · 19 · Archivar/eliminar alumnas · días de asistencia editables · rutinas en foto
-- Ejecutar después de 18_notificaciones.sql (SQL Editor > New query > Run)
-- ═══════════════════════════════════════════════════════════════

alter table public.tarjetas add column if not exists archivada boolean not null default false;

-- 1 · Configuración general (la edita admin)
create table if not exists public.cs_config (clave text primary key, valor text not null);
alter table public.cs_config enable row level security;
insert into public.cs_config (clave, valor) values ('asistencia_dias', '90') on conflict (clave) do nothing;

create or replace function public.cs_asis_dias() returns int
language sql stable security definer set search_path = public as $$
  select coalesce((select valor::int from cs_config where clave = 'asistencia_dias'), 90) $$;

create or replace function public.cs_config_asistencia(p_dias int) returns int
language plpgsql security definer set search_path = public as $$
begin
  if coalesce(cs_rol(), '') <> 'admin' then raise exception 'Solo admin puede cambiar esto.'; end if;
  if p_dias is null or p_dias < 7 or p_dias > 730 then raise exception 'Elige entre 7 y 730 días.'; end if;
  insert into cs_config (clave, valor) values ('asistencia_dias', p_dias::text)
  on conflict (clave) do update set valor = excluded.valor;
  return p_dias;
end $$;
grant execute on function public.cs_config_asistencia(int) to authenticated;

-- Ficha MY CORE del panel con la ventana configurable
create or replace function public.cs_mycore(p_token text) returns json
language plpgsql stable security definer set search_path = public as $$
declare t tarjetas; rol text := cs_rol(); asis int; falt int; r json; dias int := cs_asis_dias();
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
    'reservas', coalesce((select json_agg(json_build_object('inicio', c.inicio, 'tipo', c.tipo, 'coach', c.coach, 'estado', rv.estado) order by c.inicio)
        from reservas rv join clases c on c.id = rv.clase_id
        where rv.tarjeta_id = t.id and rv.estado in ('confirmada','espera') and c.inicio > now() and not c.cancelada), '[]'::json),
    've_fotos', rol in ('coach','admin') or cs_es_duena(p_token),
    'edita_datos', rol in ('recepcion','admin'),
    'fotos', case when rol in ('coach','admin') or cs_es_duena(p_token) then coalesce((
        select json_agg(json_build_object('id', f.id, 'path', f.path, 'nota', f.nota, 'creado', f.creado) order by f.creado desc)
        from fotos_progreso f where f.tarjeta_id = t.id), '[]'::json) end
  ) into r;
  return r;
end $$;

-- Perfil que ve la alumna en su Core Card (misma ventana)
create or replace function public.cs_mi_core(p_token text) returns json
language plpgsql stable security definer set search_path = public as $$
declare t tarjetas; asis int; falt int; dias int := cs_asis_dias();
begin
  select * into t from tarjetas where token::text = p_token;
  if not found then return null; end if;
  select count(*) filter (where rv.estado = 'asistio'), count(*) filter (where rv.estado = 'falta') into asis, falt
  from reservas rv join clases c on c.id = rv.clase_id
  where rv.tarjeta_id = t.id and c.inicio < now() and c.inicio > now() - make_interval(days => dias);
  return json_build_object(
    'nombre', t.nombre, 'foto_perfil', t.foto_perfil, 'nacimiento', t.nacimiento, 'sede', t.sede,
    'objetivo', t.objetivo, 'lesiones', t.lesiones, 'plan', t.plan, 'plan_vence', t.plan_vence, 'horario_fijo', t.horario_fijo,
    'asistidas_90', asis, 'faltas_90', falt, 'asis_dias', dias,
    'pct_asistencia', case when asis + falt > 0 then round(100.0 * asis / (asis + falt)) end,
    'fotos', coalesce((select json_agg(json_build_object('id', f.id, 'path', f.path, 'creado', f.creado) order by f.creado desc)
              from fotos_progreso f where f.tarjeta_id = t.id), '[]'::json));
end $$;

-- 2 · Archivar / eliminar alumnas (solo admin)
create or replace function public.cs_alumna_archivar(p_token text, p_archivar boolean) returns boolean
language plpgsql security definer set search_path = public as $$
declare t bigint;
begin
  if coalesce(cs_rol(), '') <> 'admin' then raise exception 'Solo admin puede archivar alumnas.'; end if;
  update tarjetas set archivada = coalesce(p_archivar, true) where token::text = p_token returning id into t;
  if t is null then raise exception 'No encontramos esa tarjeta.'; end if;
  if p_archivar then
    delete from horario_fijo where tarjeta_id = t;
    delete from cs_push where tarjeta_id = t;
    update reservas rv set estado = 'cancelada' from clases c
     where c.id = rv.clase_id and rv.tarjeta_id = t and rv.estado in ('confirmada','espera') and c.inicio > now();
  end if;
  return p_archivar;
end $$;

create or replace function public.cs_alumna_borrar(p_token text) returns json
language plpgsql security definer set search_path = public as $$
declare t bigint; fotos text[];
begin
  if coalesce(cs_rol(), '') <> 'admin' then raise exception 'Solo admin puede eliminar alumnas.'; end if;
  select id into t from tarjetas where token::text = p_token;
  if t is null then raise exception 'No encontramos esa tarjeta.'; end if;
  select array_agg(path) into fotos from fotos_progreso where tarjeta_id = t;
  delete from tarjetas where id = t;
  return json_build_object('fotos', coalesce(fotos, '{}'));
end $$;
grant execute on function public.cs_alumna_archivar(text, boolean) to authenticated;
grant execute on function public.cs_alumna_borrar(text) to authenticated;

-- Lista 360 con la marca de archivada
create or replace function public.cs_alumnas() returns json
language plpgsql stable security definer set search_path = public as $$
declare r json;
begin
  if not cs_es_staff() then raise exception 'No autorizado'; end if;
  select coalesce(json_agg(x order by x.nombre), '[]'::json) into r from (
    select t.token, t.nombre, t.codigo, t.plan, t.objetivo, (t.lesiones is not null) as lesion, t.archivada,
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

-- La búsqueda rápida no muestra archivadas
create or replace function public.cs_buscar(p_q text) returns json
language plpgsql stable security definer set search_path = public as $$
declare d text := ltrim(regexp_replace(coalesce(p_q, ''), '\D', '', 'g'), '0'); r json;
begin
  if not cs_es_staff() then raise exception 'No autorizado'; end if;
  select coalesce(json_agg(x), '[]'::json) into r from (
    select token, codigo, nombre, telefono, cs_total(id) estrellas from tarjetas
    where not archivada and (nombre ilike '%' || trim(p_q) || '%' or upper(codigo) = upper(trim(p_q))
       or (length(d) >= 4 and telefono like '%' || d || '%'))
    order by nombre limit 20) x;
  return r;
end $$;

-- 3 · Rutinas: además de PDF, se aceptan fotos (JPG/PNG/WEBP)
update storage.buckets set allowed_mime_types = array['application/pdf','image/jpeg','image/png','image/webp'] where id = 'rutinas';
