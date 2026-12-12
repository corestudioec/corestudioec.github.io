-- DERMABELLE · 08 + 09 en un solo archivo. Pegar todo en SQL Editor y dar Run una sola vez.

-- ═══════════════════════════════════════════════════════════════
-- DERMABELLE · 08 · Servicios, agenda, clientas y sellos (mismo Supabase de Core)
-- Todas las tablas llevan prefijo db_ para no mezclarse con Core.
-- ═══════════════════════════════════════════════════════════════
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
-- ↑ Horario de ejemplo. Ajustar al real.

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

-- ─── Públicas (landing) ───────────────────────────────────────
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


-- ═══════════════════════════════════════════════════════════════
-- DERMABELLE · 09 · Personal propio, Panel y Dermabelle Card
-- Ejecutar DESPUÉS de 08_dermabelle.sql (SQL Editor > New query > Run)
--
-- Acceso separado de Core Studio:
--   · Core Panel revisa la tabla  staff     (cs_es_staff)
--   · Dermabelle Panel revisa     db_staff  (db_es_staff)
-- Una cuenta de Core NO entra a Dermabelle y viceversa, salvo que
-- la agregues a las dos tablas a propósito.
-- ═══════════════════════════════════════════════════════════════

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

-- ─── Progreso 5+1 por servicio ────────────────────────────────
-- progreso = sellos − canjes × meta. Si progreso ≥ meta, la próxima es gratis.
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

-- Cupos: cuántas citas activas se cruzan con un rango (excluyendo una cita)
create or replace function public.db_ocupadas(p_ini timestamptz, p_fin timestamptz, p_excluir bigint default null) returns int
language sql stable security definer set search_path = public as $$
  select count(*)::int from db_citas where estado in ('pendiente','confirmada')
    and inicio < p_fin and fin > p_ini and id is distinct from p_excluir $$;

-- ═══ PANEL · Resumen para la dueña ════════════════════════════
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

-- ═══ PANEL · Agenda ═══════════════════════════════════════════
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

-- Cita creada desde recepción (llamada, WhatsApp o en persona): queda confirmada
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

-- ═══ PANEL · Clientas, sellos y canjes ════════════════════════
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

-- ═══ PANEL · Configuración (solo admin) ═══════════════════════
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

-- Dar acceso a alguien que ya tiene usuario en Authentication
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

-- ═══ DERMABELLE CARD (pública, por QR / código) ═══════════════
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

-- Funciones internas: nadie las llama desde el navegador
revoke execute on function public.db_prog(bigint, bigint) from public, anon, authenticated;
revoke execute on function public.db_json_clienta(bigint, boolean) from public, anon, authenticated;
revoke execute on function public.db_ocupadas(timestamptz, timestamptz, bigint) from public, anon, authenticated;

-- ─── Primera admin de Dermabelle ──────────────────────────────
-- 1) Authentication > Users > Add user (correo + clave, marcar "Auto confirm").
-- 2) Ejecutar (cambiando el correo):
-- insert into db_staff (user_id, nombre, rol)
-- select id, 'Dueña', 'admin' from auth.users where email = 'dueña@dermabelle.ec';
-- Después, desde el Panel › Ajustes › Equipo ya puedes dar acceso a recepción sin SQL.
