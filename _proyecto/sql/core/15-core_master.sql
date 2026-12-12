-- 15 · Usuario master (dueño) y gestión del equipo desde el Panel
-- ANTES DE CORRER: cambia el correo y la contraseña en el bloque del final (PASO 2).

-- PASO 1 · Estructura y funciones
alter table public.staff add column if not exists master boolean not null default false;

create or replace function public.cs_es_master() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from staff where user_id = auth.uid() and master) $$;

create or replace function public.cs_yo() returns json
language sql stable security definer set search_path = public as $$
  select json_build_object('nombre', nombre, 'rol', rol, 'master', master) from staff where user_id = auth.uid() $$;

-- Crea (o encuentra) un usuario de Supabase Auth ya confirmado. Uso interno.
create or replace function public.cs_crear_auth(p_email text, p_pass text) returns uuid
language plpgsql security definer set search_path = public, auth, extensions as $$
declare u uuid; em text := lower(trim(coalesce(p_email, '')));
begin
  if em !~ '^[^@\s]+@[^@\s]+\.[^@\s]+$' then raise exception 'Escribe un correo válido.'; end if;
  select id into u from auth.users where lower(email) = em;
  if u is not null then return u; end if;
  if length(coalesce(p_pass, '')) < 8 then raise exception 'La contraseña debe tener al menos 8 caracteres.'; end if;
  u := gen_random_uuid();
  insert into auth.users (instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
    raw_app_meta_data, raw_user_meta_data, created_at, updated_at, confirmation_token, recovery_token, email_change_token_new, email_change)
  values ('00000000-0000-0000-0000-000000000000', u, 'authenticated', 'authenticated', em, crypt(p_pass, gen_salt('bf')), now(),
    '{"provider":"email","providers":["email"]}', '{}', now(), now(), '', '', '', '');
  insert into auth.identities (id, user_id, provider_id, identity_data, provider, last_sign_in_at, created_at, updated_at)
  values (gen_random_uuid(), u, u::text, json_build_object('sub', u::text, 'email', em, 'email_verified', true)::jsonb, 'email', now(), now(), now());
  return u;
end $$;

create or replace function public.cs_equipo() returns json
language plpgsql stable security definer set search_path = public, auth as $$
declare r json;
begin
  if not cs_es_master() then raise exception 'Solo el usuario master.'; end if;
  select coalesce(json_agg(json_build_object('user_id', s.user_id, 'nombre', s.nombre, 'rol', s.rol, 'master', s.master,
    'email', u.email, 'yo', s.user_id = auth.uid(), 'ultimo', u.last_sign_in_at) order by s.master desc, s.nombre), '[]'::json)
  into r from staff s join auth.users u on u.id = s.user_id;
  return r;
end $$;

create or replace function public.cs_equipo_guardar(p_email text, p_nombre text, p_rol text, p_pass text default null) returns json
language plpgsql security definer set search_path = public, auth as $$
declare u uuid; nuevo boolean;
begin
  if not cs_es_master() then raise exception 'Solo el usuario master.'; end if;
  if p_rol not in ('admin','recepcion','coach') then raise exception 'Rol no válido.'; end if;
  if length(trim(coalesce(p_nombre, ''))) < 2 then raise exception 'Escribe el nombre.'; end if;
  nuevo := not exists (select 1 from auth.users where lower(email) = lower(trim(p_email)));
  if nuevo and length(coalesce(p_pass, '')) < 8 then raise exception 'Ponle una contraseña de al menos 8 caracteres.'; end if;
  u := cs_crear_auth(p_email, p_pass);
  if exists (select 1 from staff where user_id = u and master) then raise exception 'No puedes cambiar el rol del master.'; end if;
  insert into staff (user_id, nombre, rol) values (u, trim(p_nombre), p_rol)
  on conflict (user_id) do update set nombre = excluded.nombre, rol = excluded.rol;
  return cs_equipo();
end $$;

create or replace function public.cs_equipo_clave(p_user uuid, p_pass text) returns json
language plpgsql security definer set search_path = public, auth, extensions as $$
begin
  if not cs_es_master() then raise exception 'Solo el usuario master.'; end if;
  if length(coalesce(p_pass, '')) < 8 then raise exception 'La contraseña debe tener al menos 8 caracteres.'; end if;
  if not exists (select 1 from staff where user_id = p_user) then raise exception 'Usuario no encontrado.'; end if;
  update auth.users set encrypted_password = crypt(p_pass, gen_salt('bf')), updated_at = now() where id = p_user;
  return cs_equipo();
end $$;

create or replace function public.cs_equipo_quitar(p_user uuid) returns json
language plpgsql security definer set search_path = public as $$
begin
  if not cs_es_master() then raise exception 'Solo el usuario master.'; end if;
  if p_user = auth.uid() then raise exception 'No puedes quitarte tu propio acceso.'; end if;
  if exists (select 1 from staff where user_id = p_user and master) then raise exception 'No se puede quitar al master.'; end if;
  delete from staff where user_id = p_user;
  return cs_equipo();
end $$;

revoke execute on function public.cs_crear_auth(text, text) from public, anon, authenticated;

-- PASO 2 · Crear el usuario master «Core Master»
-- Cambia el correo y la contraseña (mínimo 8 caracteres) y corre todo el archivo.
do $$
declare u uuid := public.cs_crear_auth('corestudio.ec@gmail.com', '<<CONTRASEÑA_MASTER · ver _proyecto/negocio/SECRETOS.md>>');
begin
  insert into public.staff (user_id, nombre, rol, master) values (u, 'Core Master', 'admin', true)
  on conflict (user_id) do update set nombre = 'Core Master', rol = 'admin', master = true;
end $$;
