-- ═══════════════════════════════════════════════════════════════
-- CORE STUDIO · base de datos completa (Supabase)
-- Estrellas + QR (Panel y Mis estrellas) · Horarios · Reservas · Retos Fit
-- Pegar TODO en Supabase > SQL Editor > Run. Zona horaria: America/Guayaquil
-- ═══════════════════════════════════════════════════════════════
create extension if not exists pgcrypto;

-- ─── Personal del estudio (acceso al Panel) ─────────────────────
create table public.staff (
  user_id uuid primary key references auth.users on delete cascade,
  nombre text not null,
  rol text not null default 'recepcion' check (rol in ('admin','recepcion'))
);

-- ─── Niveles y actividades que suman estrellas ─────────────────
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
  por_monto numeric,                 -- merch: +estrellas por cada $por_monto
  orden int not null default 0,
  en_panel boolean not null default true   -- false = se suma sola (Reto Fit)
);
insert into actividades values
  ('clase',   'Clase',               1, null, 1, true),
  ('evento',  'Evento / aire libre', 3, null, 2, true),
  ('amiga',   'Trajo una amiga',     5, null, 3, true),
  ('merch',   'Compra de merch',     1, 5,    4, true),
  ('renueva', 'Renovó a tiempo',     3, null, 5, true),
  ('reto',    'Reto Fit',            1, null, 6, false);

-- ─── Tarjetas (una por clienta, con su QR) ─────────────────────
create table public.tarjetas (
  id bigint generated always as identity primary key,
  token uuid not null unique default gen_random_uuid(),   -- va dentro del QR
  codigo text not null unique,                            -- CS-XXXXX
  nombre text not null,
  telefono text not null unique,                          -- 593XXXXXXXXX
  plan text,
  clases_restantes int,                                   -- null = ilimitado
  user_id uuid unique references auth.users on delete set null,  -- cuenta de la landing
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

-- ─── Utilidades internas ───────────────────────────────────────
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

-- ═══ Funciones del PANEL (solo personal) ═══════════════════════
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

  -- Al escanear asistencia, marca la reserva de la clase más cercana de hoy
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

-- ═══ Funciones de MIS ESTRELLAS (públicas, por QR / código) ════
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

-- ═══ Cuenta de la LANDING (correo + clave) ════════════════════
-- Al registrarse con celular: se une a su tarjeta existente o se le crea una con QR.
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


-- ═══ HORARIOS ══════════════════════════════════════════════════
create table public.plantilla_horario (
  id bigint generated always as identity primary key,
  dia_semana int not null check (dia_semana between 1 and 7),   -- 1 lunes … 6 sábado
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
-- ↑ Tipos de ejemplo. Ajustar al horario real.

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
-- Automático cada domingo (Database > Extensions > activar pg_cron):
-- select cron.schedule('generar-clases', '0 20 * * 0', 'select public.generar_clases(14)');

-- ═══ RESERVAS ══════════════════════════════════════════════════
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

-- Cancelar con 6 h o más devuelve la clase. Menos de 6 h o no asistir = se pierde.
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

-- ═══ RETOS FIT ═════════════════════════════════════════════════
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

-- 1 foto al día. Se aprueba sola y suma la estrella al instante.
-- Si el estudio anula ese movimiento en el Panel, la foto sale de la galería.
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

-- Datos de la cuenta para la landing
create or replace function public.cs_mi_cuenta() returns json
language sql stable security definer set search_path = public as $$
  select json_build_object('nombre', t.nombre, 'codigo', t.codigo, 'token', t.token,
    'estrellas', cs_total(t.id), 'nivel', cs_nivel(cs_total(t.id))->'actual'->>'nombre',
    'clases_restantes', t.clases_restantes,
    'reto_hoy', exists (select 1 from reto_envios e where e.tarjeta_id = t.id and e.dia = cs_hoy_ec()))
  from tarjetas t where t.user_id = auth.uid() $$;

-- ═══ SEGURIDAD ═════════════════════════════════════════════════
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
-- tarjetas, movimientos y staff: sin acceso directo; todo pasa por las funciones cs_*.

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

-- Funciones internas: nadie las llama desde el navegador
revoke execute on function public.cs_json_tarjeta(bigint, boolean), public.cs_total(bigint), public.cs_nivel(int),
  public.cs_nuevo_codigo(), public.generar_clases(int), public.recontar_clase(), public.cs_al_registrarse()
  from public, anon, authenticated;

-- ═══ FOTOS ═════════════════════════════════════════════════════
insert into storage.buckets (id, name, public) values ('retos', 'retos', true)
on conflict (id) do update set public = true;
create policy "subir foto propia" on storage.objects for insert to authenticated
  with check (bucket_id = 'retos' and (storage.foldername(name))[1] = auth.uid()::text);
create policy "borrar foto propia" on storage.objects for delete to authenticated
  using (bucket_id = 'retos' and (storage.foldername(name))[1] = auth.uid()::text);

-- ═══ TIEMPO REAL ═══════════════════════════════════════════════
alter publication supabase_realtime add table public.clases, public.reto_envios;

-- ═══ MERCH (página Beneficios) ═════════════════════════════════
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

-- ═══ DESPUÉS DE EJECUTAR: dar acceso al Panel ══════════════════
-- 1) Authentication > Users > Add user (correo + clave de recepción, marcar "Auto confirm").
-- 2) Ejecutar (cambiando el correo):
-- insert into staff (user_id, nombre, rol)
-- select id, 'Recepción', 'admin' from auth.users where email = 'recepcion@corestudio.ec';
