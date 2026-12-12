-- ═══════════════════════════════════════════════════════════════
-- CORE STUDIO · 16 · Horario fijo por alumna + agregar alumna a una clase
-- Ejecutar después de 15_core_master.sql (SQL Editor > New query > Run)
-- · Coach o admin asignan horas fijas (de la plantilla) desde la ficha.
-- · Cada vez que se abre la semana se reservan solas, descontando del plan.
-- · Si la clase está llena o no le quedan clases, NO se reserva y queda como aviso.
-- · Si la alumna cancela una clase de su horario, esa semana no se vuelve a reservar.
-- ═══════════════════════════════════════════════════════════════

create table if not exists public.horario_fijo (
  id bigint generated always as identity primary key,
  tarjeta_id bigint not null references public.tarjetas on delete cascade,
  plantilla_id bigint not null references public.plantilla_horario on delete cascade,
  creado_por uuid references auth.users on delete set null,
  creado timestamptz not null default now(),
  unique (tarjeta_id, plantilla_id)
);
alter table public.horario_fijo enable row level security;
alter table public.reservas add column if not exists fijo boolean not null default false;

-- Clases (próximos 8 días) que corresponden a cada hora fija, sin ninguna reserva de esa alumna
create or replace function public.cs_horario_huecos(p_t bigint) returns table (tarjeta_id bigint, clase_id bigint, creado timestamptz)
language sql stable security definer set search_path = public as $$
  select h.tarjeta_id, c.id, h.creado
  from horario_fijo h
  join plantilla_horario p on p.id = h.plantilla_id
  join clases c on c.sede = p.sede and c.tipo = p.tipo and not c.cancelada
    and extract(isodow from c.inicio at time zone 'America/Guayaquil') = p.dia_semana
    and (c.inicio at time zone 'America/Guayaquil')::time = p.hora_inicio
  where c.inicio > now() and c.inicio < now() + interval '8 days'
    and (p_t is null or h.tarjeta_id = p_t)
    and not exists (select 1 from reservas r where r.clase_id = c.id and r.tarjeta_id = h.tarjeta_id) $$;

-- Reserva lo que se pueda del horario fijo (p_t null = todas las alumnas)
create or replace function public.cs_aplicar_horarios(p_t bigint default null) returns int
language plpgsql security definer set search_path = public as $$
declare rec record; c clases; cr int; n int := 0;
begin
  for rec in select * from cs_horario_huecos(p_t) x order by (select inicio from clases where id = x.clase_id), x.creado loop
    select * into c from clases where id = rec.clase_id for update;
    if c.ocupados >= c.cupos then continue; end if;
    select clases_restantes into cr from tarjetas where id = rec.tarjeta_id for update;
    if cr is not null and cr <= 0 then continue; end if;
    insert into reservas (clase_id, tarjeta_id, estado, fijo) values (c.id, rec.tarjeta_id, 'confirmada', true)
    on conflict (clase_id, tarjeta_id) do nothing;
    if found then
      if cr is not null then update tarjetas set clases_restantes = clases_restantes - 1 where id = rec.tarjeta_id; end if;
      n := n + 1;
    end if;
  end loop;
  return n;
end $$;

-- Lo que no se pudo reservar (aviso para la coach)
create or replace function public.cs_json_horario_pend(p_t bigint) returns json
language sql stable security definer set search_path = public as $$
  select coalesce(json_agg(json_build_object('clase_id', c.id, 'inicio', c.inicio, 'tipo', c.tipo, 'sede', c.sede, 'coach', c.coach,
           'cupos', c.cupos, 'ocupados', c.ocupados, 'nombre', t.nombre, 'token', t.token,
           'motivo', case when c.ocupados >= c.cupos then 'llena' else 'sin_clases' end) order by c.inicio, t.nombre), '[]'::json)
  from cs_horario_huecos(p_t) x join clases c on c.id = x.clase_id join tarjetas t on t.id = x.tarjeta_id $$;

-- Al abrir la semana (cron de los sábados) también se aplican los horarios fijos
create or replace function public.generar_clases(p_dias int default 7) returns int
language plpgsql security definer set search_path = public as $$
declare n int;
begin
  insert into clases (tipo, coach, inicio, duracion_min, cupos, sede)
  select p.tipo, p.coach, (d::date + p.hora_inicio) at time zone 'America/Guayaquil',
         extract(epoch from (p.hora_fin - p.hora_inicio))::int / 60, p.cupos, p.sede
  from generate_series(cs_hoy_ec(), cs_hoy_ec() + p_dias, interval '1 day') d
  join plantilla_horario p on p.dia_semana = extract(isodow from d)
  on conflict (inicio, tipo, sede) do nothing;
  get diagnostics n = row_count;
  perform cs_aplicar_horarios(null);
  return n;
end $$;

-- Horas disponibles para elegir (plantilla semanal)
create or replace function public.cs_horario_slots() returns json
language plpgsql stable security definer set search_path = public as $$
declare r json;
begin
  if not cs_es_staff() then raise exception 'No autorizado'; end if;
  select coalesce(json_agg(json_build_object('id', id, 'dia', dia_semana, 'hora', to_char(hora_inicio, 'HH24:MI'), 'tipo', tipo,
           'coach', coach, 'sede', sede) order by dia_semana, hora_inicio, sede), '[]'::json) into r from plantilla_horario;
  return r;
end $$;

create or replace function public.cs_horario_alumna(p_token text) returns json
language plpgsql stable security definer set search_path = public as $$
declare t bigint;
begin
  if not cs_es_staff() then raise exception 'No autorizado'; end if;
  select id into t from tarjetas where token::text = p_token;
  if t is null then raise exception 'No encontramos esa tarjeta.'; end if;
  return json_build_object(
    'slots', coalesce((select json_agg(json_build_object('id', p.id, 'dia', p.dia_semana, 'hora', to_char(p.hora_inicio, 'HH24:MI'),
               'tipo', p.tipo, 'coach', p.coach, 'sede', p.sede) order by p.dia_semana, p.hora_inicio)
             from horario_fijo h join plantilla_horario p on p.id = h.plantilla_id where h.tarjeta_id = t), '[]'::json),
    'pendientes', cs_json_horario_pend(t),
    'edita', cs_es_ca());
end $$;

create or replace function public.cs_horario_guardar(p_token text, p_slots bigint[]) returns json
language plpgsql security definer set search_path = public as $$
declare t bigint;
begin
  if not cs_es_ca() then raise exception 'Solo coaches o admin pueden asignar horarios.'; end if;
  select id into t from tarjetas where token::text = p_token;
  if t is null then raise exception 'No encontramos esa tarjeta.'; end if;
  delete from horario_fijo where tarjeta_id = t and not (plantilla_id = any(coalesce(p_slots, '{}')));
  insert into horario_fijo (tarjeta_id, plantilla_id, creado_por)
  select t, p.id, auth.uid() from plantilla_horario p where p.id = any(coalesce(p_slots, '{}'))
  on conflict (tarjeta_id, plantilla_id) do nothing;
  perform cs_aplicar_horarios(t);
  return cs_horario_alumna(p_token);
end $$;

-- Avisos de toda la semana (para Clases y reservas)
create or replace function public.cs_horario_avisos() returns json
language plpgsql stable security definer set search_path = public as $$
begin
  if not cs_es_staff() then raise exception 'No autorizado'; end if;
  return cs_json_horario_pend(null);
end $$;

-- Agregar una alumna a una clase puntual (desde Clases y reservas)
create or replace function public.cs_agregar_a_clase(p_token text, p_clase bigint) returns json
language plpgsql security definer set search_path = public as $$
declare tj tarjetas; c clases; rv reservas;
begin
  if not cs_es_staff() then raise exception 'No autorizado'; end if;
  select * into tj from tarjetas where token::text = p_token for update;
  if not found then raise exception 'No encontramos esa tarjeta.'; end if;
  select * into c from clases where id = p_clase and not cancelada for update;
  if not found then raise exception 'Clase no disponible.'; end if;
  if c.inicio + make_interval(mins => coalesce(c.duracion_min, 60)) < now() then raise exception 'Esa clase ya terminó.'; end if;
  select * into rv from reservas where clase_id = c.id and tarjeta_id = tj.id;
  if found and rv.estado in ('confirmada','asistio') then raise exception '% ya está en esta clase.', split_part(tj.nombre, ' ', 1); end if;
  if c.ocupados >= c.cupos then raise exception 'La clase está llena (%/%).', c.ocupados, c.cupos; end if;
  if tj.clases_restantes is not null and tj.clases_restantes <= 0 then raise exception 'A % no le quedan clases en su plan.', split_part(tj.nombre, ' ', 1); end if;
  insert into reservas (clase_id, tarjeta_id, estado) values (c.id, tj.id, 'confirmada')
  on conflict (clase_id, tarjeta_id) do update set estado = 'confirmada', creado = now();
  if tj.clases_restantes is not null then update tarjetas set clases_restantes = clases_restantes - 1 where id = tj.id; end if;
  return cs_clases_dia((c.inicio at time zone 'America/Guayaquil')::date);
end $$;

-- Clases del día: marca quién viene por horario fijo
create or replace function public.cs_clases_dia(p_dia date default null) returns json
language plpgsql stable security definer set search_path = public as $$
declare r json; d date := coalesce(p_dia, cs_hoy_ec()); ver_tel boolean := coalesce(cs_rol(), '') in ('admin','recepcion');
begin
  if not cs_es_staff() then raise exception 'No autorizado'; end if;
  select coalesce(json_agg(json_build_object(
      'id', c.id, 'tipo', c.tipo, 'coach', c.coach, 'inicio', c.inicio, 'duracion_min', c.duracion_min, 'cupos', c.cupos, 'ocupados', c.ocupados, 'sede', c.sede,
      'alumnas', coalesce((
        select json_agg(json_build_object('token', t.token, 'nombre', t.nombre, 'objetivo', t.objetivo, 'lesiones', t.lesiones,
                 'estado', rv.estado, 'fijo', rv.fijo, 'telefono', case when ver_tel then t.telefono end)
               order by (rv.estado = 'espera'), t.nombre)
        from reservas rv join tarjetas t on t.id = rv.tarjeta_id
        where rv.clase_id = c.id and rv.estado in ('confirmada','asistio','espera')), '[]'::json))
    order by c.inicio, c.sede), '[]'::json) into r
  from clases c
  where not c.cancelada and (c.inicio at time zone 'America/Guayaquil')::date = d;
  return r;
end $$;

revoke execute on function public.cs_horario_huecos(bigint), public.cs_aplicar_horarios(bigint), public.cs_json_horario_pend(bigint)
  from public, anon, authenticated;
grant execute on function public.cs_horario_slots(), public.cs_horario_alumna(text), public.cs_horario_guardar(text, bigint[]),
  public.cs_horario_avisos(), public.cs_agregar_a_clase(text, bigint), public.cs_clases_dia(date) to authenticated;
