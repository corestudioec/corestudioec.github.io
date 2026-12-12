# CONTEXTO-CLAUDE · Core Studio + Dermabelle
Actualizado: 2026-09-29. Documento de contexto para retomar el proyecto sin el zip completo.

## 1. Qué es
Un solo proyecto con dos productos para dos negocios distintos. Cada uno tiene su landing pública, su tarjeta de fidelidad para la clienta y su panel interno. Todo son páginas HTML estáticas publicadas en GitHub Pages; los datos viven en Supabase y se leen y escriben con funciones RPC (security definer).

- **Core Studio**: estudio de entrenamiento (clases, reservas, coaches, rutinas, retos, estrellas y beneficios). Roles: admin, recepción, coach. Sitio: https://corestudioec.github.io/
- **Dermabelle**: centro de estética (servicios, agenda de citas, tarjeta de fidelidad, recepción). Roles en tabla db_staff (admin, recepción). Sitio: https://dermabelle.github.io/
- **Supabase**: las páginas de ambos productos apuntan a la misma URL, https://jukpaqtriemqvxormrgb.supabase.co. Las tablas y funciones se separan por prefijo: `cs_` para Core y `db_` para Dermabelle.

## 2. Mapa de carpetas y archivos
Fuentes editables (Design Components, un archivo por pantalla):
- `Core Studio · Landing v3.dc.html`: landing pública de Core. Se publica como `index.html`.
- `Core Studio · Mis estrellas.dc.html`: tarjeta de la clienta. Se publica como `estrellas.html`.
- `Core Studio · Beneficios.dc.html`: catálogo de beneficios que se canjean con estrellas. Se publica como `beneficios.html`.
- `Core Studio · Panel.dc.html`: panel interno (admin, recepción y coach). Se publica como `panel.html`.
- `Dermabelle Landing.dc.html`: landing con agendamiento. Se publica como `index.html`.
- `Dermabelle Card.dc.html`: tarjeta de fidelidad. Se publica como `tarjeta.html`.
- `Dermabelle Panel.dc.html`: panel de recepción y admin. Se publica como `panel.html`.
- `Dermabelle SQL.dc.html`: página de ayuda con los pasos para correr el SQL; no se publica.
- `support.js`: runtime de los Design Components; no se edita.

Carpetas:
- `supabase/`: SQL de Core Studio, en orden: `schema.sql`, `02_coach`, `03_recordatorios`, `04_rutinas`, `05_alumnas`, `06_vincular`, `07_reservar_tarjeta`.
- `dermabelle/`: SQL de Dermabelle. `dermabelle_completo.sql` equivale a `08` + `09` juntos; después va `10_agendar_con_tarjeta.sql`.
- `core-subir/`: exportación lista para el repo `corestudioec.github.io` (`index`, `estrellas`, `beneficios`, `panel`, `.nojekyll` y `core/img` con las fotos).
- `dermabelle-subir/`: exportación lista para el repo `dermabelle.github.io`.
- `github/`: copia del repo de Core con íconos PWA (`corecard-*`, `corepanel-*`) y `.webmanifest`.
- `core/img/`: fotos que las páginas de Core cargan en vivo (no van dentro del HTML exportado).
- Raíz: íconos y manifests PWA de Dermabelle (`dermacard-*`, `dermapanel-*`).
- `_ds/`: design system vinculado (Nocturne). No se usa en estas pantallas.
- `uploads/`: capturas que subió la usuaria.

## 3. Decisiones tomadas
- **Publicación**: HTML estático en GitHub Pages. Cada DC se exporta como un HTML autocontenido. Las fotos, los QR y las imágenes de tarjetas se cargan en vivo, así que `core/img` debe quedarse en el repo.
- **Seguridad**: todo el acceso a datos pasa por RPC. Las funciones de staff validan el rol (tablas de staff: `db_staff` en Dermabelle, equivalente en Core). Las clientas se identifican con un código o token de tarjeta, no con login.
- **Dermabelle**:
  - Estética premium crema, café y dorado. Paleta: crema #F7F1EA, rosado #F4E4DE, tarjetas #FFFCF8, café #3B2A22 y dorados de #7A5A30 a #FFF3DC. Fuentes: Cormorant Garamond y DM Sans.
  - Efectos: texto dorado animado, barrido de brillo, destellos ✦, halos, marquee, flotación y aparición al hacer scroll. Solo se anima transform, opacity y background-position, y se respeta prefers-reduced-motion.
  - Quien agenda desde su tarjeta no vuelve a escribir sus datos: `db_agendar_token` la reconoce por su token.
  - Al avanzar en el formulario de agendar, la página hace scroll automático al siguiente paso.
  - Hay versiones v1 guardadas por si hay que revertir.
- **Core Studio**:
  - Paleta oficial: Stalactite #f3f2f2 (fondo), Snowy Peaks #e5e1d6 (superficies), Elm #a69e85 (acentos y estrellas) y texto oscuro neutro #2F2D27.
  - Títulos en Bodoni Moda de forma provisional, hasta tener la fuente oficial Balkind. Falta el logo oficial.
  - En la landing, las 4 tarjetas van en fila de 4 en escritorio y en cuadrícula 2×2 con formato cuadrado en celular.

## 4. Estado actual
- Las dos webs están publicadas y funcionando.
- Core: los 4 HTML con la paleta nueva ya están en `core-subir`. Hay que confirmar que están subidos al repo.
- Dermabelle: Gaby (gaby@dermabelle.com) ya tiene rol admin en `db_staff`, y juanso@gmail.com es admin (Dueña).
- Pendiente:
  - Fuente Balkind y logo de Core.
  - Probar las animaciones doradas en dispositivos reales.
  - Revisar que el panel de Core esté completo.
  - Por separado, se pasó a otro chat un brief de efectos para una landing de joyería.

## 5. Pantallas y conexiones
**Core Studio**
- **Landing** (`index.html`): página pública con clases, reservas, retos y vinculación de cuenta.
  - RPC: cs_vincular, cs_ping, cs_mi_cuenta, reservar, cancelar, cs_subir_reto.
  - Tablas leídas directo: reservas, clases, retos, reto_envios.
- **Mis estrellas** (`estrellas.html`): tarjeta de la clienta con acceso por código, estrellas, QR, agenda, reservar y cancelar clases, y rutinas asignadas con comentarios.
  - RPC: cs_acceder, cs_tarjeta, cs_agenda, cs_reservar_t, cs_cancelar_t, cs_mis_rutinas, cs_rutina_comentar, cs_ping.
- **Beneficios** (`beneficios.html`): catálogo de premios canjeables según las estrellas de la clienta.
  - RPC: cs_catalogo, cs_tarjeta.
- **Panel** (`panel.html`): panel de staff con la vista según rol (cs_yo). Incluye buscar alumna, ficha, sumar o anular estrellas, notas, perfil, registrar alumna, clases del día y de hoy, alumnas, plantillas de rutina y asignación masiva, y progreso.
  - RPC: cs_ping, cs_yo, cs_buscar, cs_ficha, cs_rutinas_alumna, cs_plantillas, cs_alumnas, cs_plantilla_guardar, cs_plantilla_borrar, cs_rutina_asignar_varias, cs_progreso, cs_clases_dia, cs_clases_hoy, cs_sumar, cs_perfil, cs_nota, cs_borrar_nota, cs_anular, cs_registrar, cs_hoy.

**Dermabelle**
- **Landing** (`index.html`): servicios, disponibilidad y agendamiento en pasos. Si la clienta llega con token de tarjeta, agenda sin volver a escribir sus datos.
  - RPC: db_servicios_lista, db_tarjeta, db_disponibilidad, db_agendar, db_agendar_token.
- **Tarjeta** (`tarjeta.html`): acceso por código, sellos y beneficios, próximas citas y cancelación.
  - RPC: db_acceder, db_tarjeta, db_cancelar.
- **Panel** (`panel.html`): login con Supabase Auth y rol en db_staff (db_yo). Incluye pendientes, resumen, agenda, clientas, ficha, cambio de estado de cita, citas creadas por el staff, registrar y anular visitas, y ajustes con el equipo.
  - RPC: db_ping, db_yo, db_pendientes, db_resumen, db_servicios_lista, db_agenda, db_clientas_lista, db_config_admin, db_cita_estado, db_ficha, db_anular, db_disponibilidad, db_cita_staff, db_registrar.

## 6. Objetos de base de datos
**Core**
- Tablas: staff, niveles, actividades, tarjetas, movimientos, plantilla_horario, clases, reservas, retos, reto_envios, merch, notas, plantillas, rutinas, rutina_mensajes
- Funciones: cs_hoy_ec, cs_tel, cs_nuevo_codigo, cs_es_staff, cs_es_admin, cs_total, cs_nivel, cs_json_tarjeta, cs_ping, cs_yo, cs_buscar, cs_ficha, cs_registrar, cs_sumar, cs_anular, cs_hoy, cs_tarjeta, cs_acceder, cs_al_registrarse, generar_clases, recontar_clase, reservar, cancelar, cs_subir_reto, cs_mi_cuenta, cs_catalogo, cs_rol, cs_clases_hoy, cs_progreso, cs_perfil, cs_nota, cs_borrar_nota, cs_clases_dia, cs_es_ca, cs_lunes, cs_json_rutinas, cs_plantillas, cs_plantilla_guardar, cs_plantilla_borrar, cs_rutinas_alumna, cs_rutina_asignar, cs_rutina_asignar_varias, cs_rutina_confirmar, cs_rutina_responder, cs_mis_rutinas, cs_rutina_comentar, cs_alumnas, cs_vincular, cs_agenda, cs_reservar_t, cs_cancelar_t

**Dermabelle**
- Tablas: db_config, db_servicios, db_horario, db_clientas, db_citas, db_sellos, db_staff
- Funciones: db_codigo, db_servicios_lista, db_disponibilidad, db_agendar, db_es_staff, db_es_admin, db_ping, db_yo, db_prog, db_json_clienta, db_ocupadas, db_resumen, db_agenda, db_pendientes, db_cita_estado, db_mover_cita, db_cita_staff, db_buscar, db_ficha, db_registrar, db_sellar, db_canjear, db_anular, db_clientas_lista, db_config_admin, db_servicio_guardar, db_horario_guardar, db_config_guardar, db_equipo_guardar, db_equipo_quitar, db_tarjeta, db_acceder, db_cancelar, db_agendar_token

Acceso del staff de Dermabelle:
```sql
insert into public.db_staff (user_id, nombre, rol) select id,'Nombre','admin' from auth.users where email='correo' on conflict (user_id) do update set rol='admin';
```

## 7. SQL completo · Core Studio (en orden de ejecución)
```sql
-- supabase/schema.sql
create extension if not exists pgcrypto;
create table public.staff (
  user_id uuid primary key references auth.users on delete cascade,
  nombre text not null,
  rol text not null default 'recepcion' check (rol in ('admin','recepcion'))
);
create table public.niveles (
  nombre text primary key,
  desde int not null unique,
  desc_eventos int not null default 0,
  desc_merch int not null default 0,
  prioridad_merch boolean not null default false,
  beneficios text not null default ''
);
insert into niveles values
  ('Core', 0,   0,  0,  false, 'Acumulas estrellas desde tu primera clase.'),
  ('Glow', 30,  10, 10, false, '10% en eventos pagos y 10% en merch.'),
  ('Icon', 100, 20, 15, true,  '20% en eventos pagos, 15% en merch y prioridad en lanzamientos de merch.');
create table public.actividades (
  clave text primary key,
  nombre text not null,
  estrellas int not null,
  por_monto numeric,
  orden int not null default 0,
  en_panel boolean not null default true
);
insert into actividades values
  ('clase',   'Clase',               1, null, 1, true),
  ('evento',  'Evento / aire libre', 3, null, 2, true),
  ('amiga',   'Trajo una amiga',     5, null, 3, true),
  ('merch',   'Compra de merch',     1, 5,    4, true),
  ('renueva', 'Renovó a tiempo',     3, null, 5, true),
  ('reto',    'Reto Fit',            1, null, 6, false);
create table public.tarjetas (
  id bigint generated always as identity primary key,
  token uuid not null unique default gen_random_uuid(),
  codigo text not null unique,
  nombre text not null,
  telefono text not null unique,
  plan text,
  clases_restantes int,
  user_id uuid unique references auth.users on delete set null,
  creado timestamptz not null default now()
);
create table public.movimientos (
  id bigint generated always as identity primary key,
  tarjeta_id bigint not null references tarjetas on delete cascade,
  actividad text not null,
  titulo text not null,
  estrellas int not null,
  monto numeric,
  staff_id uuid references auth.users on delete set null,
  anulado boolean not null default false,
  ref bigint,
  creado timestamptz not null default now()
);
create index on movimientos (tarjeta_id, creado desc);
create index on movimientos (creado);
create or replace function public.cs_hoy_ec() returns date language sql stable as $$
  select (now() at time zone 'America/Guayaquil')::date $$;
create or replace function public.cs_tel(p text) returns text language sql immutable as $$
  select case when d like '593%' then d when d like '0%' then '593' || substr(d, 2) else '593' || d end
  from (select regexp_replace(coalesce(p, ''), '\D', '', 'g') d) x $$;
create or replace function public.cs_nuevo_codigo() returns text
language plpgsql set search_path = public as $$
declare a text := 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789'; c text;
begin
  loop
  c := 'CS-';
  for i in 1..5 loop c := c || substr(a, 1 + floor(random() * length(a))::int, 1); end loop;
  exit when not exists (select 1 from tarjetas where codigo = c);
  end loop;
  return c;
end $$;
create or replace function public.cs_es_staff() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from staff where user_id = auth.uid()) $$;
create or replace function public.cs_es_admin() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from staff where user_id = auth.uid() and rol = 'admin') $$;
create or replace function public.cs_total(p_t bigint) returns int
language sql stable security definer set search_path = public as $$
  select coalesce(sum(estrellas), 0)::int from movimientos where tarjeta_id = p_t $$;
create or replace function public.cs_nivel(p_total int) returns json
language sql stable security definer set search_path = public as $$
  select json_build_object(
  'actual',    (select row_to_json(n) from niveles n where desde <= p_total order by desde desc limit 1),
  'siguiente', (select row_to_json(n) from niveles n where desde >  p_total order by desde limit 1)) $$;
create or replace function public.cs_json_tarjeta(p_t bigint, p_privado boolean) returns json
language sql stable security definer set search_path = public as $$
  select json_build_object(
  'nombre', t.nombre, 'codigo', t.codigo, 'token', t.token, 'plan', t.plan,
  'telefono', case when p_privado then t.telefono end,
  'estrellas', cs_total(t.id),
  'nivel', cs_nivel(cs_total(t.id)),
  'niveles', (select json_agg(row_to_json(n) order by n.desde) from niveles n),
  'actividades', (select json_agg(json_build_object('clave', a.clave, 'nombre', a.nombre, 'estrellas', a.estrellas, 'por_monto', a.por_monto) order by a.orden)
  from actividades a where a.en_panel or not p_privado),
  'clase_hoy', exists (select 1 from movimientos m where m.tarjeta_id = t.id and m.actividad = 'clase' and not m.anulado
  and (m.creado at time zone 'America/Guayaquil')::date = cs_hoy_ec()),
  'movimientos', coalesce((
  select json_agg(json_build_object('id', m.id, 'actividad', m.actividad, 'titulo', m.titulo, 'estrellas', m.estrellas,
  'monto', m.monto, 'creado', m.creado, 'anulado', m.anulado, 'staff', case when p_privado then s.nombre end) order by m.creado desc)
  from (select * from movimientos where tarjeta_id = t.id order by creado desc limit 60) m
  left join staff s on s.user_id = m.staff_id), '[]'::json))
  from tarjetas t where t.id = p_t $$;
create or replace function public.cs_ping() returns boolean language sql as $$ select true $$;
create or replace function public.cs_yo() returns json
language sql stable security definer set search_path = public as $$
  select json_build_object('nombre', nombre, 'rol', rol) from staff where user_id = auth.uid() $$;
create or replace function public.cs_buscar(p_q text) returns json
language plpgsql stable security definer set search_path = public as $$
declare d text := ltrim(regexp_replace(coalesce(p_q, ''), '\D', '', 'g'), '0'); r json;
begin
  if not cs_es_staff() then raise exception 'No autorizado'; end if;
  select coalesce(json_agg(x), '[]'::json) into r from (
  select token, codigo, nombre, telefono, cs_total(id) estrellas from tarjetas
  where nombre ilike '%' || trim(p_q) || '%' or upper(codigo) = upper(trim(p_q))
  or (length(d) >= 4 and telefono like '%' || d || '%')
  order by nombre limit 20) x;
  return r;
end $$;
create or replace function public.cs_ficha(p_ref text) returns json
language plpgsql stable security definer set search_path = public as $$
declare t bigint;
begin
  if not cs_es_staff() then raise exception 'No autorizado'; end if;
  select id into t from tarjetas where token::text = trim(p_ref) or upper(codigo) = upper(trim(p_ref));
  if t is null then raise exception 'No encontramos esa tarjeta.'; end if;
  return cs_json_tarjeta(t, true);
end $$;
create or replace function public.cs_registrar(p_nombre text, p_telefono text, p_plan text default null) returns json
language plpgsql security definer set search_path = public as $$
declare tel text := cs_tel(p_telefono); t bigint;
begin
  if not cs_es_staff() then raise exception 'No autorizado'; end if;
  if length(trim(coalesce(p_nombre, ''))) < 2 then raise exception 'Escribe el nombre.'; end if;
  if length(tel) <> 12 then raise exception 'Escribe un WhatsApp válido (099...).'; end if;
  select id into t from tarjetas where telefono = tel;
  if t is not null then return json_build_object('existente', true, 'ficha', cs_json_tarjeta(t, true)); end if;
  insert into tarjetas (codigo, nombre, telefono, plan) values (cs_nuevo_codigo(), trim(p_nombre), tel, p_plan) returning id into t;
  return json_build_object('existente', false, 'ficha', cs_json_tarjeta(t, true));
end $$;
create or replace function public.cs_sumar(p_token text, p_actividad text, p_monto numeric default null) returns json
language plpgsql security definer set search_path = public as $$
declare t bigint; a actividades; n int; antes int; nv text;
begin
  if not cs_es_staff() then raise exception 'No autorizado'; end if;
  select id into t from tarjetas where token::text = p_token;
  if t is null then raise exception 'No encontramos esa tarjeta.'; end if;
  select * into a from actividades where clave = p_actividad;
  if not found then raise exception 'Actividad no válida.'; end if;
  if a.por_monto is not null then
  n := floor(coalesce(p_monto, 0) / a.por_monto)::int * a.estrellas;
  if n < 1 then raise exception 'La compra debe ser de al menos $%.', a.por_monto; end if;
  else n := a.estrellas; end if;
  if p_actividad = 'clase' and exists (select 1 from movimientos where tarjeta_id = t and actividad = 'clase' and not anulado
  and (creado at time zone 'America/Guayaquil')::date = cs_hoy_ec()) then
  raise exception 'Ya marcó asistencia hoy.';
  end if;
  antes := cs_total(t);
  nv := cs_nivel(antes)->'actual'->>'nombre';
  insert into movimientos (tarjeta_id, actividad, titulo, estrellas, monto, staff_id)
  values (t, a.clave, a.nombre, n, case when a.por_monto is not null then p_monto end, auth.uid());
  if p_actividad = 'clase' then
  update reservas set estado = 'asistio' where id = (
  select r.id from reservas r join clases c on c.id = r.clase_id
  where r.tarjeta_id = t and r.estado = 'confirmada'
  and (c.inicio at time zone 'America/Guayaquil')::date = cs_hoy_ec()
  order by abs(extract(epoch from c.inicio - now())) limit 1);
  end if;
  return json_build_object('sumadas', n, 'antes', antes, 'nivel_antes', nv, 'ficha', cs_json_tarjeta(t, true));
end $$;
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
  return cs_json_tarjeta(m.tarjeta_id, true);
end $$;
create or replace function public.cs_hoy() returns json
language plpgsql stable security definer set search_path = public as $$
declare r json;
begin
  if not cs_es_staff() then raise exception 'No autorizado'; end if;
  select json_build_object(
  'asistencias', count(*) filter (where m.actividad = 'clase' and not m.anulado),
  'estrellas', coalesce(sum(m.estrellas), 0),
  'lista', coalesce(json_agg(json_build_object('alumna', t.nombre, 'actividad', m.actividad, 'titulo', m.titulo, 'estrellas', m.estrellas,
  'monto', m.monto, 'creado', m.creado, 'anulado', m.anulado, 'staff', s.nombre) order by m.creado desc), '[]'::json))
  into r
  from movimientos m join tarjetas t on t.id = m.tarjeta_id left join staff s on s.user_id = m.staff_id
  where (m.creado at time zone 'America/Guayaquil')::date = cs_hoy_ec();
  return r;
end $$;
create or replace function public.cs_tarjeta(p_token text) returns json
language plpgsql stable security definer set search_path = public as $$
declare t bigint;
begin
  select id into t from tarjetas where token::text = p_token;
  if t is null then return null; end if;
  return cs_json_tarjeta(t, false);
end $$;
create or replace function public.cs_acceder(p_codigo text, p_ultimos4 text) returns json
language plpgsql stable security definer set search_path = public as $$
declare tk uuid;
begin
  select token into tk from tarjetas
  where upper(codigo) = upper(trim(p_codigo)) and right(telefono, 4) = regexp_replace(p_ultimos4, '\D', '', 'g');
  if tk is null then raise exception 'Código o números incorrectos.'; end if;
  return json_build_object('token', tk);
end $$;
create or replace function public.cs_al_registrarse() returns trigger
language plpgsql security definer set search_path = public as $$
declare tel text; nom text;
begin
  if new.raw_user_meta_data ? 'celular' then
  tel := cs_tel(new.raw_user_meta_data->>'celular');
  nom := coalesce(nullif(trim(new.raw_user_meta_data->>'nombre'), ''), split_part(new.email, '@', 1));
  update tarjetas set user_id = new.id where telefono = tel and user_id is null;
  if not found and not exists (select 1 from tarjetas where telefono = tel) then
  insert into tarjetas (codigo, nombre, telefono, user_id) values (cs_nuevo_codigo(), nom, tel, new.id);
  end if;
  end if;
  return new;
end $$;
create trigger cs_al_registrarse after insert on auth.users
  for each row execute function public.cs_al_registrarse();
create table public.plantilla_horario (
  id bigint generated always as identity primary key,
  dia_semana int not null check (dia_semana between 1 and 7),
  hora_inicio time not null,
  hora_fin time not null,
  tipo text not null default 'reformer',
  coach text,
  cupos int not null default 25
);
insert into plantilla_horario (dia_semana, hora_inicio, hora_fin, tipo)
select d, h.i, h.f, h.t from generate_series(1, 5) d,
  (values ('07:00'::time, '09:00'::time, 'reformer'), ('09:00', '11:00', 'fuerza'),
  ('15:00', '17:00', 'reformer'), ('17:00', '19:00', 'fuerza'), ('19:00', '21:00', 'reformer')) h(i, f, t)
union all
select 6, h.i, h.f, h.t from (values ('07:00'::time, '09:00'::time, 'reformer'), ('09:00', '11:00', 'fuerza')) h(i, f, t);
create table public.clases (
  id bigint generated always as identity primary key,
  tipo text not null check (tipo in ('reformer','fuerza','aire_libre','evento')),
  coach text,
  inicio timestamptz not null,
  duracion_min int not null default 120,
  cupos int not null default 25 check (cupos > 0),
  ocupados int not null default 0,
  en_espera int not null default 0,
  cancelada boolean not null default false,
  unique (inicio, tipo)
);
create index on clases (inicio);
create or replace function public.generar_clases(p_dias int default 14) returns int
language plpgsql security definer set search_path = public as $$
declare n int;
begin
  insert into clases (tipo, coach, inicio, duracion_min, cupos)
  select p.tipo, p.coach, (d::date + p.hora_inicio) at time zone 'America/Guayaquil',
  extract(epoch from (p.hora_fin - p.hora_inicio))::int / 60, p.cupos
  from generate_series(cs_hoy_ec(), cs_hoy_ec() + p_dias, interval '1 day') d
  join plantilla_horario p on p.dia_semana = extract(isodow from d)
  on conflict (inicio, tipo) do nothing;
  get diagnostics n = row_count;
  return n;
end $$;
select public.generar_clases(14);
create table public.reservas (
  id bigint generated always as identity primary key,
  clase_id bigint not null references clases on delete cascade,
  tarjeta_id bigint not null references tarjetas on delete cascade,
  estado text not null default 'confirmada' check (estado in ('confirmada','espera','cancelada','asistio','falta')),
  creado timestamptz not null default now(),
  unique (clase_id, tarjeta_id)
);
create or replace function public.recontar_clase() returns trigger
language plpgsql security definer set search_path = public as $$
declare cid bigint := coalesce(new.clase_id, old.clase_id);
begin
  update clases set
  ocupados  = (select count(*) from reservas where clase_id = cid and estado in ('confirmada','asistio','falta')),
  en_espera = (select count(*) from reservas where clase_id = cid and estado = 'espera')
  where id = cid;
  return null;
end $$;
create trigger al_cambiar_reserva after insert or update or delete on reservas
  for each row execute function public.recontar_clase();
create or replace function public.reservar(p_clase bigint) returns text
language plpgsql security definer set search_path = public as $$
declare c clases; t tarjetas; est text;
begin
  select * into t from tarjetas where user_id = auth.uid();
  if not found then raise exception 'Tu cuenta aún no tiene tarjeta. Escríbenos por WhatsApp.'; end if;
  select * into c from clases where id = p_clase and not cancelada for update;
  if not found then raise exception 'Clase no disponible.'; end if;
  if c.inicio < now() then raise exception 'La clase ya empezó.'; end if;
  if c.inicio > now() + interval '7 days' then raise exception 'Puedes reservar con hasta 7 días de anticipación.'; end if;
  est := case when c.ocupados < c.cupos then 'confirmada' else 'espera' end;
  if est = 'confirmada' and t.clases_restantes is not null and t.clases_restantes <= 0 then
  raise exception 'No te quedan clases en tu plan.';
  end if;
  insert into reservas (clase_id, tarjeta_id, estado) values (p_clase, t.id, est)
  on conflict (clase_id, tarjeta_id) do update set estado = excluded.estado, creado = now()
  where reservas.estado = 'cancelada';
  if not found then raise exception 'Ya tienes esta clase reservada.'; end if;
  if est = 'confirmada' and t.clases_restantes is not null then
  update tarjetas set clases_restantes = clases_restantes - 1 where id = t.id;
  end if;
  return est;
end $$;
create or replace function public.cancelar(p_reserva bigint) returns void
language plpgsql security definer set search_path = public as $$
declare r reservas; c clases; sig reservas;
begin
  select r2.* into r from reservas r2 join tarjetas t on t.id = r2.tarjeta_id
  where r2.id = p_reserva and t.user_id = auth.uid() for update of r2;
  if not found then raise exception 'Reserva no encontrada.'; end if;
  if r.estado not in ('confirmada','espera') then raise exception 'Esta reserva ya no se puede cancelar.'; end if;
  select * into c from clases where id = r.clase_id for update;
  if c.inicio < now() then raise exception 'La clase ya empezó.'; end if;
  update reservas set estado = 'cancelada' where id = r.id;
  if r.estado = 'confirmada' then
  if c.inicio - now() >= interval '6 hours' then
  update tarjetas set clases_restantes = clases_restantes + 1 where id = r.tarjeta_id and clases_restantes is not null;
  end if;
  select * into sig from reservas where clase_id = c.id and estado = 'espera' order by creado limit 1 for update skip locked;
  if found then
  update reservas set estado = 'confirmada' where id = sig.id;
  update tarjetas set clases_restantes = clases_restantes - 1 where id = sig.tarjeta_id and clases_restantes is not null;
  end if;
  end if;
end $$;
create table public.retos (
  id bigint generated always as identity primary key,
  titulo text not null,
  descripcion text,
  estrellas int not null default 1,
  inicio date not null default current_date,
  fin date not null
);
insert into retos (titulo, descripcion, inicio, fin) values
  ('Sube foto de tu desayuno hoy', 'Muéstranos cómo empiezas tu día. Cada foto suma 1 estrella, una vez al día.', current_date, current_date + 30);
create table public.reto_envios (
  id bigint generated always as identity primary key,
  reto_id bigint references retos on delete set null,
  tarjeta_id bigint not null references tarjetas on delete cascade,
  autor text,
  foto_path text not null,
  dia date not null default (now() at time zone 'America/Guayaquil')::date,
  estado text not null default 'aprobado' check (estado in ('aprobado','rechazado')),
  publico boolean not null default true,
  movimiento_id bigint references movimientos on delete set null,
  creado timestamptz not null default now(),
  unique (tarjeta_id, dia)
);
create or replace function public.cs_subir_reto(p_path text, p_reto bigint default null) returns int
language plpgsql security definer set search_path = public as $$
declare t tarjetas; n int; mid bigint;
begin
  select * into t from tarjetas where user_id = auth.uid();
  if not found then raise exception 'Tu cuenta aún no tiene tarjeta.'; end if;
  if split_part(p_path, '/', 1) <> auth.uid()::text then raise exception 'Ruta de foto no válida.'; end if;
  if exists (select 1 from reto_envios where tarjeta_id = t.id and dia = cs_hoy_ec()) then
  raise exception 'Ya subiste tu foto de hoy. Vuelve mañana.';
  end if;
  select coalesce((select estrellas from retos where id = p_reto), (select estrellas from actividades where clave = 'reto'), 1) into n;
  insert into movimientos (tarjeta_id, actividad, titulo, estrellas) values (t.id, 'reto', 'Reto Fit', n) returning id into mid;
  insert into reto_envios (reto_id, tarjeta_id, autor, foto_path, dia, movimiento_id)
  values (p_reto, t.id, split_part(t.nombre, ' ', 1), p_path, cs_hoy_ec(), mid);
  return cs_total(t.id);
end $$;
create or replace function public.cs_mi_cuenta() returns json
language sql stable security definer set search_path = public as $$
  select json_build_object('nombre', t.nombre, 'codigo', t.codigo, 'token', t.token,
  'estrellas', cs_total(t.id), 'nivel', cs_nivel(cs_total(t.id))->'actual'->>'nombre',
  'clases_restantes', t.clases_restantes,
  'reto_hoy', exists (select 1 from reto_envios e where e.tarjeta_id = t.id and e.dia = cs_hoy_ec()))
  from tarjetas t where t.user_id = auth.uid() $$;
alter table staff enable row level security;
alter table niveles enable row level security;
alter table actividades enable row level security;
alter table tarjetas enable row level security;
alter table movimientos enable row level security;
alter table plantilla_horario enable row level security;
alter table clases enable row level security;
alter table reservas enable row level security;
alter table retos enable row level security;
alter table reto_envios enable row level security;
create policy "niveles públicos" on niveles for select using (true);
create policy "actividades públicas" on actividades for select using (true);
create policy "plantilla pública" on plantilla_horario for select using (true);
create policy "admin plantilla" on plantilla_horario for all using (cs_es_admin()) with check (cs_es_admin());
create policy "clases públicas" on clases for select using (true);
create policy "admin clases" on clases for all using (cs_es_admin()) with check (cs_es_admin());
create policy "retos públicos" on retos for select using (true);
create policy "admin retos" on retos for all using (cs_es_admin()) with check (cs_es_admin());
create policy "mis reservas" on reservas for select
  using (cs_es_staff() or tarjeta_id in (select id from tarjetas where user_id = auth.uid()));
create policy "staff reservas" on reservas for update using (cs_es_staff());
create policy "galería" on reto_envios for select using (publico and estado = 'aprobado');
create policy "staff envíos" on reto_envios for update using (cs_es_staff());
revoke execute on function public.cs_json_tarjeta(bigint, boolean), public.cs_total(bigint), public.cs_nivel(int),
  public.cs_nuevo_codigo(), public.generar_clases(int), public.recontar_clase(), public.cs_al_registrarse()
  from public, anon, authenticated;
insert into storage.buckets (id, name, public) values ('retos', 'retos', true)
on conflict (id) do update set public = true;
create policy "subir foto propia" on storage.objects for insert to authenticated
  with check (bucket_id = 'retos' and (storage.foldername(name))[1] = auth.uid()::text);
create policy "borrar foto propia" on storage.objects for delete to authenticated
  using (bucket_id = 'retos' and (storage.foldername(name))[1] = auth.uid()::text);
alter publication supabase_realtime add table public.clases, public.reto_envios;
create table if not exists public.merch (
  id bigint generated always as identity primary key,
  nombre text not null,
  descripcion text,
  precio numeric not null,
  tallas text,                     -- 'XS,S,M,L' o vacío
  solo_icon boolean not null default false,
  foto_url text,
  activo boolean not null default true,
  orden int not null default 0
);
alter table public.merch enable row level security;
create policy "merch pública" on public.merch for select using (activo);
create policy "admin merch" on public.merch for all using (cs_es_admin()) with check (cs_es_admin());
create or replace function public.cs_catalogo() returns json
language sql stable security definer set search_path = public as $$
  select json_build_object(
  'niveles', (select json_agg(row_to_json(n) order by n.desde) from niveles n),
  'merch', coalesce((select json_agg(json_build_object('id', m.id, 'nombre', m.nombre, 'descripcion', m.descripcion, 'precio', m.precio,
  'tallas', m.tallas, 'solo_icon', m.solo_icon, 'foto_url', m.foto_url) order by m.orden, m.id)
  from merch m where m.activo), '[]'::json)) $$;
-- supabase/02_coach.sql
alter table public.staff drop constraint if exists staff_rol_check;
alter table public.staff add constraint staff_rol_check check (rol in ('admin','recepcion','coach'));
alter table public.tarjetas add column if not exists objetivo text;
alter table public.tarjetas add column if not exists lesiones text;
create table if not exists public.notas (
  id bigint generated always as identity primary key,
  tarjeta_id bigint not null references public.tarjetas on delete cascade,
  staff_id uuid references auth.users on delete set null,
  texto text not null,
  creado timestamptz not null default now()
);
alter table public.notas enable row level security;
update public.plantilla_horario set coach = 'Coach ' || (1 + (id % 4)) where coach is null;
update public.clases set coach = 'Coach ' || (1 + (id % 4)) where coach is null;
create or replace function public.cs_rol() returns text
language sql stable security definer set search_path = public as $$
  select rol from staff where user_id = auth.uid() $$;
create or replace function public.cs_sumar(p_token text, p_actividad text, p_monto numeric default null) returns json
language plpgsql security definer set search_path = public as $$
declare t bigint; a actividades; n int; antes int; nv text;
begin
  if not cs_es_staff() then raise exception 'No autorizado'; end if;
  if cs_rol() = 'coach' and p_actividad <> 'clase' then raise exception 'Las coaches solo pueden marcar asistencia.'; end if;
  select id into t from tarjetas where token::text = p_token;
  if t is null then raise exception 'No encontramos esa tarjeta.'; end if;
  select * into a from actividades where clave = p_actividad;
  if not found then raise exception 'Actividad no válida.'; end if;
  if a.por_monto is not null then
  n := floor(coalesce(p_monto, 0) / a.por_monto)::int * a.estrellas;
  if n < 1 then raise exception 'La compra debe ser de al menos $%.', a.por_monto; end if;
  else n := a.estrellas; end if;
  if p_actividad = 'clase' and exists (select 1 from movimientos where tarjeta_id = t and actividad = 'clase' and not anulado
  and (creado at time zone 'America/Guayaquil')::date = cs_hoy_ec()) then
  raise exception 'Ya marcó asistencia hoy.';
  end if;
  antes := cs_total(t);
  nv := cs_nivel(antes)->'actual'->>'nombre';
  insert into movimientos (tarjeta_id, actividad, titulo, estrellas, monto, staff_id)
  values (t, a.clave, a.nombre, n, case when a.por_monto is not null then p_monto end, auth.uid());
  if p_actividad = 'clase' then
  update reservas set estado = 'asistio' where id = (
  select r.id from reservas r join clases c on c.id = r.clase_id
  where r.tarjeta_id = t and r.estado = 'confirmada'
  and (c.inicio at time zone 'America/Guayaquil')::date = cs_hoy_ec()
  order by abs(extract(epoch from c.inicio - now())) limit 1);
  end if;
  return json_build_object('sumadas', n, 'antes', antes, 'nivel_antes', nv, 'ficha', cs_json_tarjeta(t, true));
end $$;
create or replace function public.cs_registrar(p_nombre text, p_telefono text, p_plan text default null) returns json
language plpgsql security definer set search_path = public as $$
declare tel text := cs_tel(p_telefono); t bigint;
begin
  if not cs_es_staff() or cs_rol() = 'coach' then raise exception 'No autorizado'; end if;
  if length(trim(coalesce(p_nombre, ''))) < 2 then raise exception 'Escribe el nombre.'; end if;
  if length(tel) <> 12 then raise exception 'Escribe un WhatsApp válido (099...).'; end if;
  select id into t from tarjetas where telefono = tel;
  if t is not null then return json_build_object('existente', true, 'ficha', cs_json_tarjeta(t, true)); end if;
  insert into tarjetas (codigo, nombre, telefono, plan) values (cs_nuevo_codigo(), trim(p_nombre), tel, p_plan) returning id into t;
  return json_build_object('existente', false, 'ficha', cs_json_tarjeta(t, true));
end $$;
create or replace function public.cs_clases_hoy() returns json
language plpgsql stable security definer set search_path = public as $$
declare r json;
begin
  if not cs_es_staff() then raise exception 'No autorizado'; end if;
  select coalesce(json_agg(json_build_object(
  'id', c.id, 'tipo', c.tipo, 'coach', c.coach, 'inicio', c.inicio, 'cupos', c.cupos, 'ocupados', c.ocupados,
  'alumnas', coalesce((
  select json_agg(json_build_object('token', t.token, 'nombre', t.nombre, 'objetivo', t.objetivo, 'lesiones', t.lesiones, 'estado', rv.estado)
  order by (rv.estado = 'espera'), t.nombre)
  from reservas rv join tarjetas t on t.id = rv.tarjeta_id
  where rv.clase_id = c.id and rv.estado in ('confirmada','asistio','espera')), '[]'::json))
  order by c.inicio), '[]'::json) into r
  from clases c
  where not c.cancelada and (c.inicio at time zone 'America/Guayaquil')::date = cs_hoy_ec();
  return r;
end $$;
create or replace function public.cs_progreso(p_token text) returns json
language plpgsql stable security definer set search_path = public as $$
declare t tarjetas; rol text := cs_rol(); racha int := 0; w timestamp; r json;
begin
  if rol is null then raise exception 'No autorizado'; end if;
  select * into t from tarjetas where token::text = p_token;
  if not found then raise exception 'No encontramos esa tarjeta.'; end if;
  w := date_trunc('week', now() at time zone 'America/Guayaquil');
  if not exists (select 1 from movimientos where tarjeta_id = t.id and actividad = 'clase' and not anulado
  and date_trunc('week', creado at time zone 'America/Guayaquil') = w) then
  w := w - interval '1 week';
  end if;
  while exists (select 1 from movimientos where tarjeta_id = t.id and actividad = 'clase' and not anulado
  and date_trunc('week', creado at time zone 'America/Guayaquil') = w) loop
  racha := racha + 1; w := w - interval '1 week';
  end loop;
  select json_build_object(
  'objetivo', t.objetivo, 'lesiones', t.lesiones, 'racha', racha,
  'meses', (select json_agg(json_build_object('mes', to_char(m, 'YYYY-MM'),
  'n', (select count(*) from movimientos x where x.tarjeta_id = t.id and x.actividad = 'clase' and not x.anulado
  and date_trunc('month', x.creado at time zone 'America/Guayaquil') = m)) order by m)
  from generate_series(date_trunc('month', now() at time zone 'America/Guayaquil') - interval '5 months',
  date_trunc('month', now() at time zone 'America/Guayaquil'), interval '1 month') m),
  'ultima', (select max(creado) from movimientos where tarjeta_id = t.id and actividad = 'clase' and not anulado),
  'tipos', (select json_object_agg(q.tipo, q.n) from (
  select c.tipo, count(*) n from reservas rv join clases c on c.id = rv.clase_id
  where rv.tarjeta_id = t.id and rv.estado = 'asistio' group by c.tipo) q),
  'retos', (select count(*) from reto_envios where tarjeta_id = t.id and estado = 'aprobado'),
  'fotos', coalesce((select json_agg(f.foto_path) from (select foto_path from reto_envios
  where tarjeta_id = t.id and estado = 'aprobado' order by creado desc limit 6) f), '[]'::json),
  've_notas', rol in ('coach','admin'),
  'edita', rol in ('coach','admin'),
  'notas', case when rol in ('coach','admin') then coalesce((
  select json_agg(json_build_object('id', n.id, 'texto', n.texto, 'creado', n.creado, 'autor', s.nombre,
  'mia', n.staff_id = auth.uid()) order by n.creado desc)
  from notas n left join staff s on s.user_id = n.staff_id where n.tarjeta_id = t.id), '[]'::json) end
  ) into r;
  return r;
end $$;
create or replace function public.cs_perfil(p_token text, p_objetivo text, p_lesiones text) returns json
language plpgsql security definer set search_path = public as $$
begin
  if coalesce(cs_rol(), '') not in ('coach','admin') then raise exception 'Solo coaches o admin pueden editar esto.'; end if;
  update tarjetas set objetivo = nullif(trim(p_objetivo), ''), lesiones = nullif(trim(p_lesiones), '') where token::text = p_token;
  if not found then raise exception 'No encontramos esa tarjeta.'; end if;
  return cs_progreso(p_token);
end $$;
create or replace function public.cs_nota(p_token text, p_texto text) returns json
language plpgsql security definer set search_path = public as $$
declare t bigint;
begin
  if coalesce(cs_rol(), '') not in ('coach','admin') then raise exception 'Solo coaches o admin pueden escribir notas.'; end if;
  if length(trim(coalesce(p_texto, ''))) < 2 then raise exception 'Escribe la nota.'; end if;
  select id into t from tarjetas where token::text = p_token;
  if t is null then raise exception 'No encontramos esa tarjeta.'; end if;
  insert into notas (tarjeta_id, staff_id, texto) values (t, auth.uid(), trim(p_texto));
  return cs_progreso(p_token);
end $$;
create or replace function public.cs_borrar_nota(p_id bigint) returns json
language plpgsql security definer set search_path = public as $$
declare n notas; tk text;
begin
  select * into n from notas where id = p_id;
  if not found then raise exception 'Nota no encontrada.'; end if;
  if n.staff_id is distinct from auth.uid() and coalesce(cs_rol(), '') <> 'admin' then raise exception 'Solo puedes borrar tus notas.'; end if;
  delete from notas where id = p_id;
  select token::text into tk from tarjetas where id = n.tarjeta_id;
  return cs_progreso(tk);
end $$;
-- supabase/03_recordatorios.sql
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
-- supabase/04_rutinas.sql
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
  semana date not null,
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
-- supabase/05_alumnas.sql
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
-- supabase/06_vincular.sql
create or replace function public.cs_vincular(p_nombre text, p_celular text) returns json
language plpgsql security definer set search_path = public as $$
declare tel text := cs_tel(p_celular); t tarjetas;
begin
  if auth.uid() is null then raise exception 'Inicia sesión.'; end if;
  if exists (select 1 from tarjetas where user_id = auth.uid()) then return cs_mi_cuenta(); end if;
  if length(tel) <> 12 then raise exception 'Escribe un celular válido (09...).'; end if;
  select * into t from tarjetas where telefono = tel;
  if found then
  if t.user_id is not null then raise exception 'Ese celular ya está unido a otra cuenta. Entra con ese correo o escríbenos.'; end if;
  update tarjetas set user_id = auth.uid() where id = t.id;
  else
  if length(trim(coalesce(p_nombre, ''))) < 2 then raise exception 'Escribe tu nombre.'; end if;
  insert into tarjetas (codigo, nombre, telefono, user_id) values (cs_nuevo_codigo(), trim(p_nombre), tel, auth.uid());
  end if;
  return cs_mi_cuenta();
end $$;
-- supabase/07_reservar_tarjeta.sql
create or replace function public.cs_agenda(p_token text) returns json
language plpgsql stable security definer set search_path = public as $$
declare t bigint; r json;
begin
  select id into t from tarjetas where token::text = p_token;
  if t is null then return null; end if;
  select json_build_object('clases', coalesce((
  select json_agg(json_build_object('id', c.id, 'tipo', c.tipo, 'coach', c.coach, 'inicio', c.inicio, 'duracion_min', c.duracion_min,
  'cupos', c.cupos, 'ocupados', c.ocupados, 'en_espera', c.en_espera,
  'mi_reserva', (select json_build_object('id', rv.id, 'estado', rv.estado) from reservas rv
  where rv.clase_id = c.id and rv.tarjeta_id = t and rv.estado in ('confirmada','espera','asistio'))) order by c.inicio)
  from clases c
  where not c.cancelada and c.inicio > now() - interval '2 hours' and c.inicio < now() + interval '7 days'), '[]'::json)) into r;
  return r;
end $$;
create or replace function public.cs_reservar_t(p_token text, p_clase bigint) returns text
language plpgsql security definer set search_path = public as $$
declare c clases; t tarjetas; est text;
begin
  select * into t from tarjetas where token::text = p_token;
  if not found then raise exception 'Tarjeta no válida.'; end if;
  select * into c from clases where id = p_clase and not cancelada for update;
  if not found then raise exception 'Clase no disponible.'; end if;
  if c.inicio < now() then raise exception 'La clase ya empezó.'; end if;
  if c.inicio > now() + interval '7 days' then raise exception 'Puedes reservar con hasta 7 días de anticipación.'; end if;
  est := case when c.ocupados < c.cupos then 'confirmada' else 'espera' end;
  if est = 'confirmada' and t.clases_restantes is not null and t.clases_restantes <= 0 then
  raise exception 'No te quedan clases en tu plan.';
  end if;
  insert into reservas (clase_id, tarjeta_id, estado) values (p_clase, t.id, est)
  on conflict (clase_id, tarjeta_id) do update set estado = excluded.estado, creado = now()
  where reservas.estado = 'cancelada';
  if not found then raise exception 'Ya tienes esta clase reservada.'; end if;
  if est = 'confirmada' and t.clases_restantes is not null then
  update tarjetas set clases_restantes = clases_restantes - 1 where id = t.id;
  end if;
  return est;
end $$;
create or replace function public.cs_cancelar_t(p_token text, p_reserva bigint) returns void
language plpgsql security definer set search_path = public as $$
declare r reservas; c clases; sig reservas;
begin
  select r2.* into r from reservas r2 join tarjetas t on t.id = r2.tarjeta_id
  where r2.id = p_reserva and t.token::text = p_token for update of r2;
  if not found then raise exception 'Reserva no encontrada.'; end if;
  if r.estado not in ('confirmada','espera') then raise exception 'Esta reserva ya no se puede cancelar.'; end if;
  select * into c from clases where id = r.clase_id for update;
  if c.inicio < now() then raise exception 'La clase ya empezó.'; end if;
  update reservas set estado = 'cancelada' where id = r.id;
  if r.estado = 'confirmada' then
  if c.inicio - now() >= interval '6 hours' then
  update tarjetas set clases_restantes = clases_restantes + 1 where id = r.tarjeta_id and clases_restantes is not null;
  end if;
  select * into sig from reservas where clase_id = c.id and estado = 'espera' order by creado limit 1 for update skip locked;
  if found then
  update reservas set estado = 'confirmada' where id = sig.id;
  update tarjetas set clases_restantes = clases_restantes - 1 where id = sig.tarjeta_id and clases_restantes is not null;
  end if;
  end if;
end $$;
```

## 8. SQL completo · Dermabelle (en orden de ejecución)
```sql
-- dermabelle/dermabelle_completo.sql
create table public.db_config (id int primary key default 1 check (id = 1), capacidad int not null default 2, paso_min int not null default 30, sellos_meta int not null default 5);
insert into public.db_config default values;
create table public.db_servicios (
  id bigint generated always as identity primary key,
  nombre text not null, categoria text not null, descripcion text,
  duracion_min int not null default 60, precio text,
  fidelidad boolean not null default true, orden int not null default 0, activo boolean not null default true
);
insert into public.db_servicios (nombre, categoria, descripcion, duracion_min, precio, orden) values
  ('Depilación Tri Láser & 4D', 'Depilación', 'Axila, bikini, bigote, piernas y más. Tecnología aprobada por la FDA.', 30, null, 1),
  ('Limpieza facial profunda', 'Facial', 'Limpieza, extracción e hidratación para una piel luminosa.', 60, null, 2),
  ('PDRN de Salmón + Exosomas', 'Facial', 'Estética coreana: repara, mejora rosácea, acné, poros y cicatrices.', 60, null, 3),
  ('Tratamiento despigmentante', 'Facial', 'Para manchas y tono uniforme.', 45, null, 4),
  ('Reductor de medidas', 'Corporal', 'Reafirma, tonifica y moldea la cintura.', 45, null, 5),
  ('Tratamiento capilar', 'Capilar', 'Fortalece y revitaliza el cuero cabelludo.', 45, null, 6);
create table public.db_horario (dia_semana int primary key check (dia_semana between 1 and 7), abre time not null, cierra time not null);
insert into public.db_horario values (1,'09:00','19:00'),(2,'09:00','19:00'),(3,'09:00','19:00'),(4,'09:00','19:00'),(5,'09:00','19:00'),(6,'09:00','14:00');
create table public.db_clientas (
  id bigint generated always as identity primary key,
  token uuid not null unique default gen_random_uuid(),
  codigo text not null unique,
  nombre text not null,
  telefono text not null unique,
  creado timestamptz not null default now()
);
create table public.db_citas (
  id bigint generated always as identity primary key,
  clienta_id bigint not null references public.db_clientas on delete cascade,
  servicio_id bigint not null references public.db_servicios,
  inicio timestamptz not null, fin timestamptz not null,
  estado text not null default 'pendiente' check (estado in ('pendiente','confirmada','atendida','cancelada','no_vino')),
  creado timestamptz not null default now()
);
create index on public.db_citas (inicio);
create table public.db_sellos (
  id bigint generated always as identity primary key,
  clienta_id bigint not null references public.db_clientas on delete cascade,
  servicio_id bigint not null references public.db_servicios,
  cita_id bigint references public.db_citas on delete set null,
  tipo text not null default 'sello' check (tipo in ('sello','canje')),
  staff_id uuid references auth.users on delete set null,
  anulado boolean not null default false,
  creado timestamptz not null default now()
);
alter table public.db_config enable row level security;
alter table public.db_servicios enable row level security;
alter table public.db_horario enable row level security;
alter table public.db_clientas enable row level security;
alter table public.db_citas enable row level security;
alter table public.db_sellos enable row level security;
create policy "servicios públicos" on public.db_servicios for select using (activo);
create policy "horario público" on public.db_horario for select using (true);
create or replace function public.db_codigo() returns text language plpgsql set search_path = public as $$
declare a text := 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789'; c text;
begin
  loop c := 'DB-'; for i in 1..5 loop c := c || substr(a, 1 + floor(random() * length(a))::int, 1); end loop;
  exit when not exists (select 1 from db_clientas where codigo = c); end loop;
  return c;
end $$;
create or replace function public.db_servicios_lista() returns json
language sql stable security definer set search_path = public as $$
  select coalesce(json_agg(json_build_object('id', id, 'nombre', nombre, 'categoria', categoria, 'descripcion', descripcion,
  'duracion_min', duracion_min, 'precio', precio) order by orden), '[]'::json) from db_servicios where activo $$;
create or replace function public.db_disponibilidad(p_servicio bigint, p_dia date) returns json
language plpgsql stable security definer set search_path = public as $$
declare s db_servicios; h db_horario; cf db_config; r json;
begin
  select * into s from db_servicios where id = p_servicio and activo;
  select * into h from db_horario where dia_semana = extract(isodow from p_dia);
  select * into cf from db_config;
  if s.id is null or h.dia_semana is null then return '[]'::json; end if;
  select coalesce(json_agg(json_build_object('hora', to_char(t, 'HH24:MI'), 'libre', libre) order by t), '[]'::json) into r from (
  select t, (t at time zone 'America/Guayaquil') > now() + interval '1 hour'
  and (select count(*) from db_citas c where c.estado in ('pendiente','confirmada')
  and c.inicio < (t at time zone 'America/Guayaquil') + make_interval(mins => s.duracion_min)
  and c.fin > (t at time zone 'America/Guayaquil')) < cf.capacidad as libre
  from generate_series(p_dia + h.abre, p_dia + h.cierra - make_interval(mins => s.duracion_min), make_interval(mins => cf.paso_min)) t) x;
  return r;
end $$;
create or replace function public.db_agendar(p_nombre text, p_telefono text, p_servicio bigint, p_dia date, p_hora text) returns json
language plpgsql security definer set search_path = public as $$
declare tel text := cs_tel(p_telefono); s db_servicios; cf db_config; ini timestamptz; cl db_clientas; n int; cid bigint;
begin
  if length(trim(coalesce(p_nombre, ''))) < 2 then raise exception 'Escribe tu nombre y apellido.'; end if;
  if length(tel) <> 12 then raise exception 'Escribe un celular válido (09...).'; end if;
  select * into s from db_servicios where id = p_servicio and activo;
  if not found then raise exception 'Servicio no disponible.'; end if;
  select * into cf from db_config;
  ini := (p_dia + p_hora::time) at time zone 'America/Guayaquil';
  if ini < now() + interval '1 hour' then raise exception 'Elige un horario con al menos 1 hora de anticipación.'; end if;
  perform pg_advisory_xact_lock(771);
  select count(*) into n from db_citas c where c.estado in ('pendiente','confirmada')
  and c.inicio < ini + make_interval(mins => s.duracion_min) and c.fin > ini;
  if n >= cf.capacidad then raise exception 'Ese horario se acaba de llenar. Elige otro, por favor.'; end if;
  select * into cl from db_clientas where telefono = tel;
  if not found then
  insert into db_clientas (codigo, nombre, telefono) values (db_codigo(), trim(p_nombre), tel) returning * into cl;
  end if;
  insert into db_citas (clienta_id, servicio_id, inicio, fin) values (cl.id, s.id, ini, ini + make_interval(mins => s.duracion_min)) returning id into cid;
  return json_build_object('token', cl.token, 'codigo', cl.codigo, 'nombre', cl.nombre, 'cita', cid);
end $$;
revoke execute on function public.db_codigo() from public, anon, authenticated;
create table public.db_staff (
  user_id uuid primary key references auth.users on delete cascade,
  nombre text not null,
  rol text not null default 'recepcion' check (rol in ('admin','recepcion'))
);
alter table public.db_staff enable row level security;
create or replace function public.db_es_staff() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from db_staff where user_id = auth.uid()) $$;
create or replace function public.db_es_admin() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from db_staff where user_id = auth.uid() and rol = 'admin') $$;
create or replace function public.db_ping() returns boolean language sql as $$ select true $$;
create or replace function public.db_yo() returns json
language sql stable security definer set search_path = public as $$
  select json_build_object('nombre', nombre, 'rol', rol) from db_staff where user_id = auth.uid() $$;
create or replace function public.db_prog(p_cl bigint, p_sv bigint) returns int
language sql stable security definer set search_path = public as $$
  select greatest(0,
  count(*) filter (where tipo = 'sello') - count(*) filter (where tipo = 'canje') * (select sellos_meta from db_config))::int
  from db_sellos where clienta_id = p_cl and servicio_id = p_sv and not anulado $$;
create or replace function public.db_json_clienta(p_id bigint, p_privado boolean) returns json
language sql stable security definer set search_path = public as $$
  select json_build_object(
  'nombre', c.nombre, 'codigo', c.codigo, 'token', c.token,
  'telefono', case when p_privado then c.telefono end,
  'desde', c.creado,
  'meta', (select sellos_meta from db_config),
  'servicios', (select coalesce(json_agg(json_build_object(
  'id', sv.id, 'nombre', sv.nombre, 'categoria', sv.categoria,
  'progreso', db_prog(c.id, sv.id),
  'gratis', db_prog(c.id, sv.id) >= (select sellos_meta from db_config),
  'sesiones', (select count(*) from db_sellos x where x.clienta_id = c.id and x.servicio_id = sv.id and not x.anulado)
  ) order by sv.orden), '[]'::json) from db_servicios sv where sv.activo and sv.fidelidad),
  'citas', (select coalesce(json_agg(json_build_object(
  'id', ct.id, 'servicio_id', ct.servicio_id, 'servicio', sv.nombre, 'estado', ct.estado,
  'dia', to_char(ct.inicio at time zone 'America/Guayaquil', 'YYYY-MM-DD'),
  'hora', to_char(ct.inicio at time zone 'America/Guayaquil', 'HH24:MI'),
  'hora_fin', to_char(ct.fin at time zone 'America/Guayaquil', 'HH24:MI'),
  'cancelable', ct.inicio > now() + interval '6 hours'
  ) order by ct.inicio), '[]'::json)
  from db_citas ct join db_servicios sv on sv.id = ct.servicio_id
  where ct.clienta_id = c.id and ct.estado in ('pendiente','confirmada') and ct.fin > now()),
  'historial', (select coalesce(json_agg(h order by h.creado desc), '[]'::json) from (
  select s.id, s.tipo, s.anulado, s.creado, sv.nombre servicio,
  case when p_privado then (select nombre from db_staff where user_id = s.staff_id) end staff,
  s.staff_id = auth.uid() and now() - s.creado < interval '30 minutes' propio_reciente
  from db_sellos s join db_servicios sv on sv.id = s.servicio_id
  where s.clienta_id = c.id order by s.creado desc limit 20) h)
  ) from db_clientas c where c.id = p_id $$;
create or replace function public.db_ocupadas(p_ini timestamptz, p_fin timestamptz, p_excluir bigint default null) returns int
language sql stable security definer set search_path = public as $$
  select count(*)::int from db_citas where estado in ('pendiente','confirmada')
  and inicio < p_fin and fin > p_ini and id is distinct from p_excluir $$;
create or replace function public.db_resumen() returns json
language plpgsql stable security definer set search_path = public as $$
declare hoy date := (now() at time zone 'America/Guayaquil')::date;
  d0 timestamptz; d1 timestamptz; m0 timestamptz; cf db_config; h db_horario; abiertos int; r json;
begin
  if not db_es_staff() then raise exception 'No autorizado'; end if;
  d0 := hoy::timestamp at time zone 'America/Guayaquil'; d1 := d0 + interval '1 day';
  m0 := date_trunc('month', hoy)::timestamp at time zone 'America/Guayaquil';
  select * into cf from db_config;
  select * into h from db_horario where dia_semana = extract(isodow from hoy);
  abiertos := coalesce(extract(epoch from (h.cierra - h.abre)) / 60, 0)::int * cf.capacidad;
  select json_build_object(
  'hoy', json_build_object(
  'citas', (select count(*) from db_citas where inicio >= d0 and inicio < d1 and estado in ('pendiente','confirmada','atendida')),
  'atendidas', (select count(*) from db_citas where inicio >= d0 and inicio < d1 and estado = 'atendida'),
  'sellos', (select count(*) from db_sellos where creado >= d0 and tipo = 'sello' and not anulado),
  'canjes', (select count(*) from db_sellos where creado >= d0 and tipo = 'canje' and not anulado),
  'ocupacion', case when abiertos > 0 then round(100.0 * (select coalesce(sum(extract(epoch from (fin - inicio)) / 60), 0)
  from db_citas where inicio >= d0 and inicio < d1 and estado in ('pendiente','confirmada','atendida')) / abiertos) else 0 end),
  'por_confirmar', (select count(*) from db_citas where estado = 'pendiente' and fin > now()),
  'mes', json_build_object(
  'atendidas', (select count(*) from db_citas where inicio >= m0 and estado = 'atendida'),
  'no_vino', (select count(*) from db_citas where inicio >= m0 and estado = 'no_vino'),
  'canceladas', (select count(*) from db_citas where inicio >= m0 and estado = 'cancelada'),
  'sellos', (select count(*) from db_sellos where creado >= m0 and tipo = 'sello' and not anulado),
  'canjes', (select count(*) from db_sellos where creado >= m0 and tipo = 'canje' and not anulado),
  'nuevas', (select count(*) from db_clientas where creado >= m0)),
  'clientas', (select count(*) from db_clientas),
  'top', (select coalesce(json_agg(t), '[]'::json) from (
  select sv.nombre, count(*) n from db_citas c join db_servicios sv on sv.id = c.servicio_id
  where c.inicio >= m0 and c.estado in ('confirmada','atendida','pendiente') group by sv.nombre order by n desc limit 6) t),
  'semana', (select coalesce(json_agg(json_build_object('dia', to_char(d, 'YYYY-MM-DD'),
  'n', (select count(*) from db_citas c where c.estado in ('pendiente','confirmada','atendida')
  and c.inicio >= d::timestamp at time zone 'America/Guayaquil' and c.inicio < (d + 1)::timestamp at time zone 'America/Guayaquil')) order by d), '[]'::json)
  from generate_series(0, 6) k, lateral (select hoy + k as d) x),
  'gratis_listas', (select count(*) from db_clientas c cross join db_servicios sv
  where sv.activo and sv.fidelidad and db_prog(c.id, sv.id) >= cf.sellos_meta)
  ) into r;
  return r;
end $$;
create or replace function public.db_agenda(p_desde date, p_hasta date) returns json
language plpgsql stable security definer set search_path = public as $$
declare r json; meta int := (select sellos_meta from db_config);
begin
  if not db_es_staff() then raise exception 'No autorizado'; end if;
  select coalesce(json_agg(json_build_object(
  'id', c.id, 'estado', c.estado,
  'dia', to_char(c.inicio at time zone 'America/Guayaquil', 'YYYY-MM-DD'),
  'hora', to_char(c.inicio at time zone 'America/Guayaquil', 'HH24:MI'),
  'hora_fin', to_char(c.fin at time zone 'America/Guayaquil', 'HH24:MI'),
  'servicio_id', sv.id, 'servicio', sv.nombre, 'categoria', sv.categoria, 'duracion', sv.duracion_min,
  'nombre', cl.nombre, 'telefono', cl.telefono, 'codigo', cl.codigo, 'token', cl.token,
  'progreso', db_prog(cl.id, sv.id), 'gratis', sv.fidelidad and db_prog(cl.id, sv.id) >= meta,
  'sellada', exists (select 1 from db_sellos s where s.cita_id = c.id and not s.anulado),
  'creado', c.creado
  ) order by c.inicio), '[]'::json) into r
  from db_citas c join db_clientas cl on cl.id = c.clienta_id join db_servicios sv on sv.id = c.servicio_id
  where c.inicio >= p_desde::timestamp at time zone 'America/Guayaquil'
  and c.inicio < (p_hasta + 1)::timestamp at time zone 'America/Guayaquil';
  return r;
end $$;
create or replace function public.db_pendientes() returns json
language plpgsql stable security definer set search_path = public as $$
declare r json;
begin
  if not db_es_staff() then raise exception 'No autorizado'; end if;
  select coalesce(json_agg(json_build_object(
  'id', c.id, 'estado', c.estado,
  'dia', to_char(c.inicio at time zone 'America/Guayaquil', 'YYYY-MM-DD'),
  'hora', to_char(c.inicio at time zone 'America/Guayaquil', 'HH24:MI'),
  'hora_fin', to_char(c.fin at time zone 'America/Guayaquil', 'HH24:MI'),
  'servicio', sv.nombre, 'nombre', cl.nombre, 'telefono', cl.telefono, 'codigo', cl.codigo, 'creado', c.creado
  ) order by c.inicio), '[]'::json) into r
  from db_citas c join db_clientas cl on cl.id = c.clienta_id join db_servicios sv on sv.id = c.servicio_id
  where c.estado = 'pendiente' and c.fin > now();
  return r;
end $$;
create or replace function public.db_cita_estado(p_cita bigint, p_estado text) returns void
language plpgsql security definer set search_path = public as $$
declare c db_citas;
begin
  if not db_es_staff() then raise exception 'No autorizado'; end if;
  if p_estado not in ('pendiente','confirmada','atendida','cancelada','no_vino') then raise exception 'Estado no válido.'; end if;
  perform pg_advisory_xact_lock(771);
  select * into c from db_citas where id = p_cita for update;
  if not found then raise exception 'Cita no encontrada.'; end if;
  if p_estado in ('pendiente','confirmada') and c.estado not in ('pendiente','confirmada')
  and db_ocupadas(c.inicio, c.fin, c.id) >= (select capacidad from db_config) then
  raise exception 'Ese horario ya está lleno. Muévela a otra hora.';
  end if;
  update db_citas set estado = p_estado where id = p_cita;
end $$;
create or replace function public.db_mover_cita(p_cita bigint, p_dia date, p_hora text) returns void
language plpgsql security definer set search_path = public as $$
declare c db_citas; ini timestamptz; dur interval;
begin
  if not db_es_staff() then raise exception 'No autorizado'; end if;
  perform pg_advisory_xact_lock(771);
  select * into c from db_citas where id = p_cita for update;
  if not found then raise exception 'Cita no encontrada.'; end if;
  ini := (p_dia + p_hora::time) at time zone 'America/Guayaquil'; dur := c.fin - c.inicio;
  if db_ocupadas(ini, ini + dur, c.id) >= (select capacidad from db_config) then raise exception 'Ese horario ya está lleno.'; end if;
  update db_citas set inicio = ini, fin = ini + dur, estado = case when estado in ('cancelada','no_vino') then 'confirmada' else estado end where id = p_cita;
end $$;
create or replace function public.db_cita_staff(p_nombre text, p_telefono text, p_servicio bigint, p_dia date, p_hora text) returns json
language plpgsql security definer set search_path = public as $$
declare tel text := cs_tel(p_telefono); s db_servicios; ini timestamptz; cl db_clientas; cid bigint;
begin
  if not db_es_staff() then raise exception 'No autorizado'; end if;
  if length(tel) <> 12 then raise exception 'Escribe un celular válido (09...).'; end if;
  select * into s from db_servicios where id = p_servicio;
  if not found then raise exception 'Servicio no encontrado.'; end if;
  ini := (p_dia + p_hora::time) at time zone 'America/Guayaquil';
  perform pg_advisory_xact_lock(771);
  if db_ocupadas(ini, ini + make_interval(mins => s.duracion_min)) >= (select capacidad from db_config) then raise exception 'Ese horario ya está lleno.'; end if;
  select * into cl from db_clientas where telefono = tel;
  if not found then
  if length(trim(coalesce(p_nombre, ''))) < 2 then raise exception 'Escribe el nombre.'; end if;
  insert into db_clientas (codigo, nombre, telefono) values (db_codigo(), trim(p_nombre), tel) returning * into cl;
  end if;
  insert into db_citas (clienta_id, servicio_id, inicio, fin, estado)
  values (cl.id, s.id, ini, ini + make_interval(mins => s.duracion_min), 'confirmada') returning id into cid;
  return json_build_object('cita', cid, 'token', cl.token, 'nombre', cl.nombre);
end $$;
create or replace function public.db_buscar(p_q text) returns json
language plpgsql stable security definer set search_path = public as $$
declare d text := ltrim(regexp_replace(coalesce(p_q, ''), '\D', '', 'g'), '0'); r json;
begin
  if not db_es_staff() then raise exception 'No autorizado'; end if;
  select coalesce(json_agg(x), '[]'::json) into r from (
  select token, codigo, nombre, telefono from db_clientas
  where (length(trim(p_q)) >= 2 and nombre ilike '%' || trim(p_q) || '%')
  or (length(d) >= 4 and telefono like '%' || d || '%')
  or upper(codigo) = upper(trim(p_q))
  order by nombre limit 25) x;
  return r;
end $$;
create or replace function public.db_ficha(p_ref text) returns json
language plpgsql stable security definer set search_path = public as $$
declare i bigint; ref text := trim(coalesce(p_ref, ''));
begin
  if not db_es_staff() then raise exception 'No autorizado'; end if;
  ref := regexp_replace(ref, '^.*[?&]t=', '');
  select id into i from db_clientas where token::text = ref or upper(codigo) = upper(ref);
  if i is null then raise exception 'No encontramos esa Dermabelle Card.'; end if;
  return db_json_clienta(i, true);
end $$;
create or replace function public.db_registrar(p_nombre text, p_telefono text) returns json
language plpgsql security definer set search_path = public as $$
declare tel text := cs_tel(p_telefono); cl db_clientas;
begin
  if not db_es_staff() then raise exception 'No autorizado'; end if;
  if length(trim(coalesce(p_nombre, ''))) < 2 then raise exception 'Escribe el nombre.'; end if;
  if length(tel) <> 12 then raise exception 'Escribe un celular válido (09...).'; end if;
  select * into cl from db_clientas where telefono = tel;
  if found then raise exception 'Ese celular ya tiene Dermabelle Card (%).', cl.codigo; end if;
  insert into db_clientas (codigo, nombre, telefono) values (db_codigo(), trim(p_nombre), tel) returning * into cl;
  return db_json_clienta(cl.id, true);
end $$;
create or replace function public.db_sellar(p_token text, p_servicio bigint, p_cita bigint default null) returns json
language plpgsql security definer set search_path = public as $$
declare cl db_clientas; sv db_servicios; meta int := (select sellos_meta from db_config);
begin
  if not db_es_staff() then raise exception 'No autorizado'; end if;
  select * into cl from db_clientas where token::text = p_token for update;
  if not found then raise exception 'No encontramos esa Dermabelle Card.'; end if;
  select * into sv from db_servicios where id = p_servicio;
  if not found or not sv.fidelidad then raise exception 'Este servicio no suma sellos.'; end if;
  if db_prog(cl.id, sv.id) >= meta then raise exception 'Esta sesión es GRATIS. Usa «Canjear gratis».'; end if;
  if p_cita is not null then
  if not exists (select 1 from db_citas where id = p_cita and clienta_id = cl.id) then raise exception 'Esa cita no es de esta clienta.'; end if;
  if exists (select 1 from db_sellos where cita_id = p_cita and not anulado) then raise exception 'Esa cita ya fue sellada.'; end if;
  update db_citas set estado = 'atendida' where id = p_cita;
  end if;
  insert into db_sellos (clienta_id, servicio_id, cita_id, tipo, staff_id) values (cl.id, sv.id, p_cita, 'sello', auth.uid());
  return json_build_object('nombre', cl.nombre, 'servicio', sv.nombre, 'progreso', db_prog(cl.id, sv.id), 'meta', meta, 'gratis', db_prog(cl.id, sv.id) >= meta);
end $$;
create or replace function public.db_canjear(p_token text, p_servicio bigint, p_cita bigint default null) returns json
language plpgsql security definer set search_path = public as $$
declare cl db_clientas; sv db_servicios; meta int := (select sellos_meta from db_config);
begin
  if not db_es_staff() then raise exception 'No autorizado'; end if;
  select * into cl from db_clientas where token::text = p_token for update;
  if not found then raise exception 'No encontramos esa Dermabelle Card.'; end if;
  select * into sv from db_servicios where id = p_servicio;
  if not found then raise exception 'Servicio no encontrado.'; end if;
  if db_prog(cl.id, sv.id) < meta then raise exception 'Aún no completa % sesiones de este servicio.', meta; end if;
  if p_cita is not null then
  if exists (select 1 from db_sellos where cita_id = p_cita and not anulado) then raise exception 'Esa cita ya fue sellada.'; end if;
  update db_citas set estado = 'atendida' where id = p_cita and clienta_id = cl.id;
  end if;
  insert into db_sellos (clienta_id, servicio_id, cita_id, tipo, staff_id) values (cl.id, sv.id, p_cita, 'canje', auth.uid());
  return json_build_object('nombre', cl.nombre, 'servicio', sv.nombre, 'progreso', db_prog(cl.id, sv.id), 'meta', meta);
end $$;
create or replace function public.db_anular(p_sello bigint) returns void
language plpgsql security definer set search_path = public as $$
declare s db_sellos;
begin
  if not db_es_staff() then raise exception 'No autorizado'; end if;
  select * into s from db_sellos where id = p_sello for update;
  if not found or s.anulado then raise exception 'Ese sello ya está anulado.'; end if;
  if not db_es_admin() and (s.staff_id is distinct from auth.uid() or now() - s.creado > interval '30 minutes') then
  raise exception 'Solo puedes anular tus sellos de los últimos 30 minutos.';
  end if;
  update db_sellos set anulado = true where id = p_sello;
  if s.cita_id is not null then update db_citas set estado = 'confirmada' where id = s.cita_id and estado = 'atendida'; end if;
end $$;
create or replace function public.db_clientas_lista() returns json
language plpgsql stable security definer set search_path = public as $$
declare r json; meta int := (select sellos_meta from db_config);
begin
  if not db_es_staff() then raise exception 'No autorizado'; end if;
  select coalesce(json_agg(x order by x.ultima desc nulls last), '[]'::json) into r from (
  select c.token, c.codigo, c.nombre, c.telefono, c.creado,
  (select max(creado) from db_sellos s where s.clienta_id = c.id and not s.anulado) ultima,
  (select count(*) from db_sellos s where s.clienta_id = c.id and not s.anulado) sesiones,
  (select count(*) from db_servicios sv where sv.activo and sv.fidelidad and db_prog(c.id, sv.id) >= meta) gratis
  from db_clientas c) x;
  return r;
end $$;
create or replace function public.db_config_admin() returns json
language plpgsql stable security definer set search_path = public as $$
begin
  if not db_es_staff() then raise exception 'No autorizado'; end if;
  return json_build_object(
  'config', (select row_to_json(c) from db_config c),
  'servicios', (select coalesce(json_agg(s order by s.orden), '[]'::json) from db_servicios s),
  'horario', (select json_agg(json_build_object('dia', d, 'abre', to_char(h.abre, 'HH24:MI'), 'cierra', to_char(h.cierra, 'HH24:MI')) order by d)
  from generate_series(1, 7) d left join db_horario h on h.dia_semana = d),
  'equipo', case when db_es_admin() then (select coalesce(json_agg(json_build_object('user_id', s.user_id, 'nombre', s.nombre, 'rol', s.rol, 'email', u.email, 'yo', s.user_id = auth.uid()) order by s.nombre), '[]'::json)
  from db_staff s join auth.users u on u.id = s.user_id) end);
end $$;
create or replace function public.db_servicio_guardar(p_id bigint, p_nombre text, p_categoria text, p_descripcion text,
  p_duracion int, p_precio text, p_fidelidad boolean, p_activo boolean) returns bigint
language plpgsql security definer set search_path = public as $$
declare i bigint;
begin
  if not db_es_admin() then raise exception 'Solo admin.'; end if;
  if length(trim(coalesce(p_nombre, ''))) < 2 then raise exception 'Escribe el nombre del servicio.'; end if;
  if p_duracion is null or p_duracion < 15 or p_duracion > 240 then raise exception 'Duración entre 15 y 240 min.'; end if;
  if p_id is null then
  insert into db_servicios (nombre, categoria, descripcion, duracion_min, precio, fidelidad, activo, orden)
  values (trim(p_nombre), coalesce(nullif(trim(p_categoria), ''), 'General'), nullif(trim(p_descripcion), ''), p_duracion,
  nullif(trim(p_precio), ''), coalesce(p_fidelidad, true), coalesce(p_activo, true), (select coalesce(max(orden), 0) + 1 from db_servicios))
  returning id into i;
  else
  update db_servicios set nombre = trim(p_nombre), categoria = coalesce(nullif(trim(p_categoria), ''), 'General'),
  descripcion = nullif(trim(p_descripcion), ''), duracion_min = p_duracion, precio = nullif(trim(p_precio), ''),
  fidelidad = coalesce(p_fidelidad, true), activo = coalesce(p_activo, true) where id = p_id returning id into i;
  end if;
  return i;
end $$;
create or replace function public.db_horario_guardar(p_dia int, p_abre text, p_cierra text) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not db_es_admin() then raise exception 'Solo admin.'; end if;
  if nullif(p_abre, '') is null or nullif(p_cierra, '') is null then delete from db_horario where dia_semana = p_dia; return; end if;
  if p_cierra::time <= p_abre::time then raise exception 'La hora de cierre debe ser después de la de apertura.'; end if;
  insert into db_horario values (p_dia, p_abre::time, p_cierra::time)
  on conflict (dia_semana) do update set abre = excluded.abre, cierra = excluded.cierra;
end $$;
create or replace function public.db_config_guardar(p_capacidad int, p_meta int) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not db_es_admin() then raise exception 'Solo admin.'; end if;
  if p_capacidad < 1 or p_capacidad > 10 then raise exception 'Cabinas entre 1 y 10.'; end if;
  if p_meta < 2 or p_meta > 20 then raise exception 'Sellos entre 2 y 20.'; end if;
  update db_config set capacidad = p_capacidad, sellos_meta = p_meta where id = 1;
end $$;
create or replace function public.db_equipo_guardar(p_email text, p_nombre text, p_rol text) returns void
language plpgsql security definer set search_path = public, auth as $$
declare u uuid;
begin
  if not db_es_admin() then raise exception 'Solo admin.'; end if;
  if p_rol not in ('admin','recepcion') then raise exception 'Rol no válido.'; end if;
  select id into u from auth.users where lower(email) = lower(trim(p_email));
  if u is null then raise exception 'Ese correo no tiene usuario. Créalo primero en Supabase › Authentication › Add user.'; end if;
  insert into db_staff (user_id, nombre, rol) values (u, coalesce(nullif(trim(p_nombre), ''), split_part(p_email, '@', 1)), p_rol)
  on conflict (user_id) do update set nombre = excluded.nombre, rol = excluded.rol;
end $$;
create or replace function public.db_equipo_quitar(p_user uuid) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not db_es_admin() then raise exception 'Solo admin.'; end if;
  if p_user = auth.uid() then raise exception 'No puedes quitarte tu propio acceso.'; end if;
  delete from db_staff where user_id = p_user;
end $$;
create or replace function public.db_tarjeta(p_token text) returns json
language plpgsql stable security definer set search_path = public as $$
declare i bigint;
begin
  select id into i from db_clientas where token::text = p_token;
  if i is null then raise exception 'No encontramos tu Dermabelle Card.'; end if;
  return db_json_clienta(i, false);
end $$;
create or replace function public.db_acceder(p_codigo text, p_ultimos4 text) returns json
language plpgsql stable security definer set search_path = public as $$
declare tk uuid;
begin
  select token into tk from db_clientas
  where upper(codigo) = upper(trim(p_codigo)) and right(telefono, 4) = regexp_replace(coalesce(p_ultimos4, ''), '\D', '', 'g');
  if tk is null then raise exception 'Código o últimos 4 dígitos incorrectos.'; end if;
  return json_build_object('token', tk);
end $$;
create or replace function public.db_cancelar(p_token text, p_cita bigint) returns void
language plpgsql security definer set search_path = public as $$
declare c db_citas;
begin
  select ct.* into c from db_citas ct join db_clientas cl on cl.id = ct.clienta_id
  where ct.id = p_cita and cl.token::text = p_token for update of ct;
  if not found then raise exception 'Cita no encontrada.'; end if;
  if c.estado not in ('pendiente','confirmada') then raise exception 'Esta cita ya no se puede cancelar.'; end if;
  if c.inicio < now() + interval '6 hours' then raise exception 'Faltan menos de 6 horas. Escríbenos por WhatsApp.'; end if;
  update db_citas set estado = 'cancelada' where id = p_cita;
end $$;
revoke execute on function public.db_prog(bigint, bigint) from public, anon, authenticated;
revoke execute on function public.db_json_clienta(bigint, boolean) from public, anon, authenticated;
revoke execute on function public.db_ocupadas(timestamptz, timestamptz, bigint) from public, anon, authenticated;
-- dermabelle/10_agendar_con_tarjeta.sql
create or replace function public.db_agendar_token(p_token text, p_servicio bigint, p_dia date, p_hora text) returns json
language plpgsql security definer set search_path = public as $$
declare cl db_clientas;
begin
  select * into cl from db_clientas where token::text = p_token;
  if not found then raise exception 'No encontramos tu Dermabelle Card.'; end if;
  return db_agendar(cl.nombre, cl.telefono, p_servicio, p_dia, p_hora);
end $$;
grant execute on function public.db_agendar_token(text, bigint, date, text) to anon, authenticated;
```
