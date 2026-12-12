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
