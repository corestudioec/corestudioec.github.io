-- ═══════════════════════════════════════════════════════════════
-- CORE STUDIO · 14 · Rutinas en PDF (la coach sube un PDF y lo asigna)
-- Ejecutar después de 13_checkin_reserva.sql (SQL Editor > New query > Run)
-- ═══════════════════════════════════════════════════════════════

alter table public.plantillas add column if not exists pdf text;
alter table public.rutinas add column if not exists pdf text;

-- Bucket público para los PDFs (rutas con nombre aleatorio)
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('rutinas', 'rutinas', true, 15728640, array['application/pdf'])
on conflict (id) do update set public = true, file_size_limit = 15728640, allowed_mime_types = array['application/pdf'];

drop policy if exists "rutinas pdf subir" on storage.objects;
drop policy if exists "rutinas pdf borrar" on storage.objects;
create policy "rutinas pdf subir" on storage.objects for insert to authenticated
  with check (bucket_id = 'rutinas' and public.cs_es_ca());
create policy "rutinas pdf borrar" on storage.objects for delete to authenticated
  using (bucket_id = 'rutinas' and public.cs_es_ca());

-- JSON de rutinas con el PDF
create or replace function public.cs_json_rutinas(p_t bigint) returns json
language sql stable security definer set search_path = public as $$
  select coalesce(json_agg(json_build_object('id', r.id, 'semana', r.semana, 'titulo', r.titulo, 'bloques', r.bloques, 'nota', r.nota, 'pdf', r.pdf,
      'estado', r.estado, 'coach', r.coach_nombre, 'plantilla_id', r.plantilla_id,
      'mensajes', coalesce((select json_agg(json_build_object('id', m.id, 'autor', m.autor, 'nombre', m.autor_nombre, 'texto', m.texto, 'creado', m.creado) order by m.creado)
                            from rutina_mensajes m where m.rutina_id = r.id), '[]'::json)) order by r.semana desc), '[]'::json)
  from (select * from rutinas where tarjeta_id = p_t order by semana desc limit 12) r $$;
revoke execute on function public.cs_json_rutinas(bigint) from public, anon, authenticated;

create or replace function public.cs_plantillas() returns json
language plpgsql stable security definer set search_path = public as $$
declare r json;
begin
  if not cs_es_ca() then raise exception 'No autorizado'; end if;
  select coalesce(json_agg(json_build_object('id', id, 'nombre', nombre, 'descripcion', descripcion, 'bloques', bloques, 'pdf', pdf) order by nombre), '[]'::json)
  into r from plantillas where activa;
  return r;
end $$;

drop function if exists public.cs_plantilla_guardar(bigint, text, text, jsonb);
create or replace function public.cs_plantilla_guardar(p_id bigint, p_nombre text, p_descripcion text, p_pdf text) returns json
language plpgsql security definer set search_path = public as $$
begin
  if not cs_es_ca() then raise exception 'No autorizado'; end if;
  if length(trim(coalesce(p_nombre, ''))) < 2 then raise exception 'Ponle nombre a la rutina.'; end if;
  if coalesce(p_pdf, '') = '' then raise exception 'Sube el PDF de la rutina.'; end if;
  if p_id is null then
    insert into plantillas (nombre, descripcion, bloques, pdf, creado_por) values (trim(p_nombre), nullif(trim(p_descripcion), ''), '[]', p_pdf, auth.uid());
  else
    update plantillas set nombre = trim(p_nombre), descripcion = nullif(trim(p_descripcion), ''), pdf = p_pdf where id = p_id;
  end if;
  return cs_plantillas();
end $$;

drop function if exists public.cs_rutina_asignar(text, date, bigint, text, jsonb, text);
create or replace function public.cs_rutina_asignar(p_token text, p_semana date, p_plantilla bigint, p_titulo text, p_pdf text, p_nota text) returns json
language plpgsql security definer set search_path = public as $$
declare t bigint; sem date := cs_lunes(coalesce(p_semana, cs_hoy_ec())); nom text;
begin
  if not cs_es_ca() then raise exception 'Solo coaches o admin pueden asignar rutinas.'; end if;
  select id into t from tarjetas where token::text = p_token;
  if t is null then raise exception 'No encontramos esa tarjeta.'; end if;
  if coalesce(p_pdf, '') = '' then raise exception 'Elige o sube el PDF de la rutina.'; end if;
  if length(trim(coalesce(p_titulo, ''))) < 2 then raise exception 'Ponle un título a la rutina.'; end if;
  select nombre into nom from staff where user_id = auth.uid();
  insert into rutinas (tarjeta_id, semana, plantilla_id, titulo, bloques, pdf, nota, coach_id, coach_nombre)
  values (t, sem, p_plantilla, trim(p_titulo), '[]', p_pdf, nullif(trim(p_nota), ''), auth.uid(), nom)
  on conflict (tarjeta_id, semana) do update set plantilla_id = excluded.plantilla_id, titulo = excluded.titulo, bloques = '[]', pdf = excluded.pdf,
    nota = excluded.nota, coach_id = excluded.coach_id, coach_nombre = excluded.coach_nombre
  where rutinas.estado = 'asignada';
  if not found then raise exception 'Esa semana ya fue confirmada como cumplida.'; end if;
  return cs_json_rutinas(t);
end $$;

create or replace function public.cs_rutina_asignar_varias(p_plantilla bigint, p_tokens text[], p_semana date) returns int
language plpgsql security definer set search_path = public as $$
declare p plantillas; sem date := cs_lunes(coalesce(p_semana, cs_hoy_ec())); nom text; n int;
begin
  if not cs_es_ca() then raise exception 'Solo coaches o admin pueden asignar rutinas.'; end if;
  select * into p from plantillas where id = p_plantilla and activa;
  if not found then raise exception 'Rutina no encontrada.'; end if;
  select nombre into nom from staff where user_id = auth.uid();
  insert into rutinas (tarjeta_id, semana, plantilla_id, titulo, bloques, pdf, coach_id, coach_nombre)
  select t.id, sem, p.id, p.nombre, '[]', p.pdf, auth.uid(), nom from tarjetas t where t.token::text = any(p_tokens)
  on conflict (tarjeta_id, semana) do update set plantilla_id = excluded.plantilla_id, titulo = excluded.titulo, bloques = '[]', pdf = excluded.pdf,
    coach_id = excluded.coach_id, coach_nombre = excluded.coach_nombre
  where rutinas.estado = 'asignada';
  get diagnostics n = row_count;
  return n;
end $$;

grant execute on function public.cs_plantilla_guardar(bigint, text, text, text) to authenticated;
grant execute on function public.cs_rutina_asignar(text, date, bigint, text, text, text) to authenticated;
