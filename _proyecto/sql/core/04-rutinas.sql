-- ═══════════════════════════════════════════════════════════════
-- CORE STUDIO · 04 · Rutinas semanales (plantillas + asignación + conversación)
-- Ejecutar después de 03_recordatorios.sql
-- ═══════════════════════════════════════════════════════════════
insert into public.actividades values ('rutina', 'Rutina semanal cumplida', 2, null, 7, false)
on conflict (clave) do update set estrellas = 2, nombre = excluded.nombre;

create table if not exists public.plantillas (
  id bigint generated always as identity primary key,
  nombre text not null,
  descripcion text,
  bloques jsonb not null default '[]',        -- [{nombre:'Rutina A', texto:'Ejercicio 3×15\n...'}]
  activa boolean not null default true,
  creado_por uuid references auth.users on delete set null,
  creado timestamptz not null default now()
);

create table if not exists public.rutinas (
  id bigint generated always as identity primary key,
  tarjeta_id bigint not null references public.tarjetas on delete cascade,
  semana date not null,                        -- lunes de la semana
  plantilla_id bigint references public.plantillas on delete set null,
  titulo text not null,
  bloques jsonb not null default '[]',
  nota text,
  estado text not null default 'asignada' check (estado in ('asignada','cumplida')),
  coach_id uuid references auth.users on delete set null,
  coach_nombre text,
  confirmada_en timestamptz,
  movimiento_id bigint references public.movimientos on delete set null,
  creado timestamptz not null default now(),
  unique (tarjeta_id, semana)
);

create table if not exists public.rutina_mensajes (
  id bigint generated always as identity primary key,
  rutina_id bigint not null references public.rutinas on delete cascade,
  autor text not null check (autor in ('alumna','coach')),
  staff_id uuid references auth.users on delete set null,
  autor_nombre text,
  texto text not null,
  creado timestamptz not null default now()
);

alter table public.plantillas enable row level security;
alter table public.rutinas enable row level security;
alter table public.rutina_mensajes enable row level security;

create or replace function public.cs_es_ca() returns boolean
language sql stable security definer set search_path = public as $$
  select coalesce(cs_rol(), '') in ('coach','admin') $$;

create or replace function public.cs_lunes(d date) returns date language sql immutable as $$
  select date_trunc('week', d)::date $$;

create or replace function public.cs_json_rutinas(p_t bigint) returns json
language sql stable security definer set search_path = public as $$
  select coalesce(json_agg(json_build_object('id', r.id, 'semana', r.semana, 'titulo', r.titulo, 'bloques', r.bloques, 'nota', r.nota,
      'estado', r.estado, 'coach', r.coach_nombre, 'plantilla_id', r.plantilla_id,
      'mensajes', coalesce((select json_agg(json_build_object('id', m.id, 'autor', m.autor, 'nombre', m.autor_nombre, 'texto', m.texto, 'creado', m.creado) order by m.creado)
                            from rutina_mensajes m where m.rutina_id = r.id), '[]'::json)) order by r.semana desc), '[]'::json)
  from (select * from rutinas where tarjeta_id = p_t order by semana desc limit 12) r $$;

-- ─── Plantillas (coach / admin) ───────────────────────────────
create or replace function public.cs_plantillas() returns json
language plpgsql stable security definer set search_path = public as $$
declare r json;
begin
  if not cs_es_ca() then raise exception 'No autorizado'; end if;
  select coalesce(json_agg(json_build_object('id', id, 'nombre', nombre, 'descripcion', descripcion, 'bloques', bloques) order by nombre), '[]'::json)
  into r from plantillas where activa;
  return r;
end $$;

create or replace function public.cs_plantilla_guardar(p_id bigint, p_nombre text, p_descripcion text, p_bloques jsonb) returns json
language plpgsql security definer set search_path = public as $$
begin
  if not cs_es_ca() then raise exception 'No autorizado'; end if;
  if length(trim(coalesce(p_nombre, ''))) < 2 then raise exception 'Ponle nombre a la plantilla.'; end if;
  if p_id is null then
    insert into plantillas (nombre, descripcion, bloques, creado_por) values (trim(p_nombre), nullif(trim(p_descripcion), ''), coalesce(p_bloques, '[]'), auth.uid());
  else
    update plantillas set nombre = trim(p_nombre), descripcion = nullif(trim(p_descripcion), ''), bloques = coalesce(p_bloques, '[]') where id = p_id;
  end if;
  return cs_plantillas();
end $$;

create or replace function public.cs_plantilla_borrar(p_id bigint) returns json
language plpgsql security definer set search_path = public as $$
begin
  if not cs_es_ca() then raise exception 'No autorizado'; end if;
  update plantillas set activa = false where id = p_id;
  return cs_plantillas();
end $$;

-- ─── Rutinas por alumna (Panel) ───────────────────────────────
create or replace function public.cs_rutinas_alumna(p_token text) returns json
language plpgsql stable security definer set search_path = public as $$
declare t bigint;
begin
  if not cs_es_staff() then raise exception 'No autorizado'; end if;
  select id into t from tarjetas where token::text = p_token;
  if t is null then raise exception 'No encontramos esa tarjeta.'; end if;
  return cs_json_rutinas(t);
end $$;

create or replace function public.cs_rutina_asignar(p_token text, p_semana date, p_plantilla bigint, p_titulo text, p_bloques jsonb, p_nota text) returns json
language plpgsql security definer set search_path = public as $$
declare t bigint; sem date := cs_lunes(coalesce(p_semana, cs_hoy_ec())); nom text;
begin
  if not cs_es_ca() then raise exception 'Solo coaches o admin pueden asignar rutinas.'; end if;
  select id into t from tarjetas where token::text = p_token;
  if t is null then raise exception 'No encontramos esa tarjeta.'; end if;
  if length(trim(coalesce(p_titulo, ''))) < 2 then raise exception 'Ponle un título a la rutina.'; end if;
  select nombre into nom from staff where user_id = auth.uid();
  insert into rutinas (tarjeta_id, semana, plantilla_id, titulo, bloques, nota, coach_id, coach_nombre)
  values (t, sem, p_plantilla, trim(p_titulo), coalesce(p_bloques, '[]'), nullif(trim(p_nota), ''), auth.uid(), nom)
  on conflict (tarjeta_id, semana) do update set plantilla_id = excluded.plantilla_id, titulo = excluded.titulo, bloques = excluded.bloques,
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
  if not found then raise exception 'Plantilla no encontrada.'; end if;
  select nombre into nom from staff where user_id = auth.uid();
  insert into rutinas (tarjeta_id, semana, plantilla_id, titulo, bloques, coach_id, coach_nombre)
  select t.id, sem, p.id, p.nombre, p.bloques, auth.uid(), nom from tarjetas t where t.token::text = any(p_tokens)
  on conflict (tarjeta_id, semana) do update set plantilla_id = excluded.plantilla_id, titulo = excluded.titulo, bloques = excluded.bloques,
    coach_id = excluded.coach_id, coach_nombre = excluded.coach_nombre
  where rutinas.estado = 'asignada';
  get diagnostics n = row_count;
  return n;
end $$;

-- La coach confirma que la cumplió: +2 ★
create or replace function public.cs_rutina_confirmar(p_rutina bigint) returns json
language plpgsql security definer set search_path = public as $$
declare r rutinas; a actividades; mid bigint;
begin
  if not cs_es_ca() then raise exception 'Solo coaches o admin pueden confirmar rutinas.'; end if;
  select * into r from rutinas where id = p_rutina for update;
  if not found then raise exception 'Rutina no encontrada.'; end if;
  if r.estado = 'cumplida' then raise exception 'Esta semana ya está confirmada.'; end if;
  select * into a from actividades where clave = 'rutina';
  insert into movimientos (tarjeta_id, actividad, titulo, estrellas, staff_id)
  values (r.tarjeta_id, 'rutina', a.nombre, a.estrellas, auth.uid()) returning id into mid;
  update rutinas set estado = 'cumplida', confirmada_en = now(), movimiento_id = mid where id = r.id;
  return cs_json_rutinas(r.tarjeta_id);
end $$;

create or replace function public.cs_rutina_responder(p_rutina bigint, p_texto text) returns json
language plpgsql security definer set search_path = public as $$
declare t bigint; nom text;
begin
  if not cs_es_ca() then raise exception 'No autorizado'; end if;
  if length(trim(coalesce(p_texto, ''))) < 1 then raise exception 'Escribe tu respuesta.'; end if;
  select tarjeta_id into t from rutinas where id = p_rutina;
  if t is null then raise exception 'Rutina no encontrada.'; end if;
  select nombre into nom from staff where user_id = auth.uid();
  insert into rutina_mensajes (rutina_id, autor, staff_id, autor_nombre, texto) values (p_rutina, 'coach', auth.uid(), nom, left(trim(p_texto), 1000));
  return cs_json_rutinas(t);
end $$;

-- ─── Alumna (desde su tarjeta) ────────────────────────────────
create or replace function public.cs_mis_rutinas(p_token text) returns json
language plpgsql stable security definer set search_path = public as $$
declare t bigint;
begin
  select id into t from tarjetas where token::text = p_token;
  if t is null then return '[]'::json; end if;
  return cs_json_rutinas(t);
end $$;

create or replace function public.cs_rutina_comentar(p_token text, p_rutina bigint, p_texto text) returns json
language plpgsql security definer set search_path = public as $$
declare t tarjetas;
begin
  select * into t from tarjetas where token::text = p_token;
  if not found then raise exception 'Tarjeta no válida.'; end if;
  if not exists (select 1 from rutinas where id = p_rutina and tarjeta_id = t.id) then raise exception 'Rutina no encontrada.'; end if;
  if length(trim(coalesce(p_texto, ''))) < 1 then raise exception 'Escribe tu mensaje.'; end if;
  insert into rutina_mensajes (rutina_id, autor, autor_nombre, texto) values (p_rutina, 'alumna', split_part(t.nombre, ' ', 1), left(trim(p_texto), 1000));
  return cs_json_rutinas(t.id);
end $$;

-- Si se anula la estrella de una rutina en el Panel, la semana vuelve a "asignada"
create or replace function public.cs_anular(p_mov bigint) returns json
language plpgsql security definer set search_path = public as $$
declare m movimientos;
begin
  if not cs_es_staff() then raise exception 'No autorizado'; end if;
  select * into m from movimientos where id = p_mov for update;
  if not found then raise exception 'Movimiento no encontrado.'; end if;
  if m.anulado or m.actividad = 'anulacion' then raise exception 'Ese movimiento ya está anulado.'; end if;
  if not cs_es_admin() and (m.staff_id is distinct from auth.uid() or now() - m.creado > interval '30 minutes') then
    raise exception 'Solo puedes anular tus movimientos de los últimos 30 minutos.';
  end if;
  update movimientos set anulado = true where id = m.id;
  insert into movimientos (tarjeta_id, actividad, titulo, estrellas, staff_id, ref)
  values (m.tarjeta_id, 'anulacion', 'Anulación', -m.estrellas, auth.uid(), m.id);
  if m.actividad = 'reto' then update reto_envios set estado = 'rechazado' where movimiento_id = m.id; end if;
  if m.actividad = 'rutina' then update rutinas set estado = 'asignada', confirmada_en = null, movimiento_id = null where movimiento_id = m.id; end if;
  return cs_json_tarjeta(m.tarjeta_id, true);
end $$;

revoke execute on function public.cs_json_rutinas(bigint) from public, anon, authenticated;
