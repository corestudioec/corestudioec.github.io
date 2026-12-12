-- ═══════════════════════════════════════════════════════════════
-- CORE STUDIO · 10 · MY CORE para la alumna (app "Mis estrellas")
-- La alumna entra con su token (sin cuenta), igual que su tarjeta.
-- Puede ver su perfil, editar foto, nacimiento, sede, objetivos y
-- salud, y subir/borrar sus fotos de progreso (privadas).
-- Si cambia sus patologías/lesiones, queda una nota para las coaches.
-- Ejecutar DESPUÉS de 09_my_core.sql
-- ═══════════════════════════════════════════════════════════════

-- Storage: la app manda su token en el header x-cs-token; solo accede a su carpeta
create or replace function public.cs_header_token() returns text
language sql stable as $$
  select nullif(current_setting('request.headers', true)::json->>'x-cs-token', '') $$;

drop policy if exists "mycore alumna ver" on storage.objects;
drop policy if exists "mycore alumna subir" on storage.objects;
drop policy if exists "mycore alumna borrar" on storage.objects;
create policy "mycore alumna ver" on storage.objects for select to anon using (
  bucket_id = 'mycore' and (storage.foldername(name))[1] = public.cs_header_token()
  and exists (select 1 from public.tarjetas where token::text = public.cs_header_token()));
create policy "mycore alumna subir" on storage.objects for insert to anon with check (
  bucket_id = 'mycore' and (storage.foldername(name))[1] = public.cs_header_token()
  and (storage.foldername(name))[2] in ('perfil','progreso')
  and exists (select 1 from public.tarjetas where token::text = public.cs_header_token()));
create policy "mycore alumna borrar" on storage.objects for delete to anon using (
  bucket_id = 'mycore' and (storage.foldername(name))[1] = public.cs_header_token()
  and exists (select 1 from public.tarjetas where token::text = public.cs_header_token()));

-- Borrar foto: ya no toca storage desde SQL (Supabase no lo permite); devuelve la ruta
drop function if exists public.cs_foto_progreso_borrar(bigint);
create or replace function public.cs_foto_progreso_borrar(p_id bigint) returns json
language plpgsql security definer set search_path = public as $$
declare f fotos_progreso; tk text; r json;
begin
  select * into f from fotos_progreso where id = p_id;
  if not found then raise exception 'Foto no encontrada.'; end if;
  select token::text into tk from tarjetas where id = f.tarjeta_id;
  if coalesce(cs_rol(), '') not in ('coach','admin') and not cs_es_duena(tk) then raise exception 'No autorizado'; end if;
  delete from fotos_progreso where id = p_id;
  r := cs_mycore(tk);
  return (r::jsonb || jsonb_build_object('borrada', f.path))::json;
end $$;

-- Perfil de la alumna (por token)
create or replace function public.cs_mi_core(p_token text) returns json
language plpgsql stable security definer set search_path = public as $$
declare t tarjetas; asis int; falt int;
begin
  select * into t from tarjetas where token::text = p_token;
  if not found then return null; end if;
  select count(*) filter (where rv.estado = 'asistio'), count(*) filter (where rv.estado = 'falta') into asis, falt
  from reservas rv join clases c on c.id = rv.clase_id
  where rv.tarjeta_id = t.id and c.inicio < now() and c.inicio > now() - interval '90 days';
  return json_build_object(
    'nombre', t.nombre, 'foto_perfil', t.foto_perfil, 'nacimiento', t.nacimiento, 'sede', t.sede,
    'objetivo', t.objetivo, 'lesiones', t.lesiones, 'plan', t.plan, 'plan_vence', t.plan_vence, 'horario_fijo', t.horario_fijo,
    'asistidas_90', asis, 'faltas_90', falt,
    'pct_asistencia', case when asis + falt > 0 then round(100.0 * asis / (asis + falt)) end,
    'fotos', coalesce((select json_agg(json_build_object('id', f.id, 'path', f.path, 'creado', f.creado) order by f.creado desc)
              from fotos_progreso f where f.tarjeta_id = t.id), '[]'::json));
end $$;

create or replace function public.cs_mi_core_guardar(p_token text, p_nacimiento date, p_sede text, p_objetivo text, p_lesiones text) returns json
language plpgsql security definer set search_path = public as $$
declare t tarjetas; nueva text := nullif(trim(coalesce(p_lesiones, '')), '');
begin
  select * into t from tarjetas where token::text = p_token;
  if not found then raise exception 'Tarjeta no válida.'; end if;
  if p_nacimiento is not null and (p_nacimiento > current_date or p_nacimiento < date '1930-01-01') then raise exception 'Revisa tu fecha de nacimiento.'; end if;
  update tarjetas set nacimiento = p_nacimiento, sede = nullif(trim(p_sede), ''),
    objetivo = nullif(trim(p_objetivo), ''), lesiones = nueva where id = t.id;
  if nueva is distinct from t.lesiones then
    insert into notas (tarjeta_id, staff_id, texto)
    values (t.id, null, 'La alumna actualizó sus patologías / lesiones desde su app: ' || coalesce(nueva, '(las borró)'));
  end if;
  return cs_mi_core(p_token);
end $$;

create or replace function public.cs_mi_foto(p_token text, p_tipo text, p_path text) returns json
language plpgsql security definer set search_path = public as $$
declare t bigint;
begin
  select id into t from tarjetas where token::text = p_token;
  if t is null then raise exception 'Tarjeta no válida.'; end if;
  if p_tipo not in ('perfil','progreso') or p_path not like p_token || '/' || p_tipo || '/%' then raise exception 'Ruta no válida.'; end if;
  if p_tipo = 'perfil' then update tarjetas set foto_perfil = p_path where id = t;
  else insert into fotos_progreso (tarjeta_id, path) values (t, p_path); end if;
  return cs_mi_core(p_token);
end $$;

create or replace function public.cs_mi_foto_borrar(p_token text, p_id bigint) returns json
language plpgsql security definer set search_path = public as $$
declare t bigint; pth text;
begin
  select id into t from tarjetas where token::text = p_token;
  delete from fotos_progreso where id = p_id and tarjeta_id = t returning path into pth;
  if pth is null then raise exception 'Foto no encontrada.'; end if;
  return (cs_mi_core(p_token)::jsonb || jsonb_build_object('borrada', pth))::json;
end $$;
