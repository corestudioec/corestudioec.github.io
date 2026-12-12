-- ═══════════════════════════════════════════════════════════════
-- CORE STUDIO · 11 · Dos sedes (Matrix Pro y Matrix Revolution) · 12 cupos por clase
-- Ejecutar después de 10_my_core_alumna.sql (SQL Editor > New query > Run)
-- ═══════════════════════════════════════════════════════════════

-- 1) Sede en plantilla y clases
alter table public.plantilla_horario add column if not exists sede text not null default 'pro';
alter table public.plantilla_horario drop constraint if exists plantilla_sede_check;
alter table public.plantilla_horario add constraint plantilla_sede_check check (sede in ('pro','revolution'));
alter table public.plantilla_horario alter column cupos set default 12;
update public.plantilla_horario set cupos = 12;

alter table public.clases add column if not exists sede text not null default 'pro';
alter table public.clases drop constraint if exists clases_sede_check;
alter table public.clases add constraint clases_sede_check check (sede in ('pro','revolution'));
alter table public.clases alter column cupos set default 12;
alter table public.clases drop constraint if exists clases_inicio_tipo_key;
alter table public.clases drop constraint if exists clases_inicio_tipo_sede_key;
alter table public.clases add constraint clases_inicio_tipo_sede_key unique (inicio, tipo, sede);
create index if not exists clases_sede_idx on public.clases (sede, inicio);

-- Clases futuras pasan a 12 cupos (si ya hay más reservas, se respetan)
update public.clases set cupos = greatest(12, ocupados) where inicio > now();

-- 2) El mismo horario también en Matrix Revolution (edítalo luego si cambia)
insert into public.plantilla_horario (dia_semana, hora_inicio, hora_fin, tipo, coach, cupos, sede)
select dia_semana, hora_inicio, hora_fin, tipo, coach, 12, 'revolution'
from public.plantilla_horario p
where p.sede = 'pro'
  and not exists (select 1 from public.plantilla_horario x where x.sede = 'revolution');

-- 3) Generar clases por sede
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
  return n;
end $$;
select public.generar_clases(7);

-- 4) Agenda de la tarjeta con sede
create or replace function public.cs_agenda(p_token text) returns json
language plpgsql stable security definer set search_path = public as $$
declare t bigint; r json;
begin
  select id into t from tarjetas where token::text = p_token;
  if t is null then return null; end if;
  select json_build_object('clases', coalesce((
    select json_agg(json_build_object('id', c.id, 'tipo', c.tipo, 'coach', c.coach, 'inicio', c.inicio, 'duracion_min', c.duracion_min,
             'cupos', c.cupos, 'ocupados', c.ocupados, 'en_espera', c.en_espera, 'sede', c.sede,
             'mi_reserva', (select json_build_object('id', rv.id, 'estado', rv.estado) from reservas rv
                            where rv.clase_id = c.id and rv.tarjeta_id = t and rv.estado in ('confirmada','espera','asistio'))) order by c.inicio)
    from clases c
    where not c.cancelada and c.inicio > now() - interval '2 hours' and c.inicio < now() + interval '7 days'), '[]'::json)) into r;
  return r;
end $$;

-- 5) Clases del día en el Panel con sede
create or replace function public.cs_clases_dia(p_dia date default null) returns json
language plpgsql stable security definer set search_path = public as $$
declare r json; d date := coalesce(p_dia, cs_hoy_ec()); ver_tel boolean := coalesce(cs_rol(), '') in ('admin','recepcion');
begin
  if not cs_es_staff() then raise exception 'No autorizado'; end if;
  select coalesce(json_agg(json_build_object(
      'id', c.id, 'tipo', c.tipo, 'coach', c.coach, 'inicio', c.inicio, 'cupos', c.cupos, 'ocupados', c.ocupados, 'sede', c.sede,
      'alumnas', coalesce((
        select json_agg(json_build_object('token', t.token, 'nombre', t.nombre, 'objetivo', t.objetivo, 'lesiones', t.lesiones,
                 'estado', rv.estado, 'telefono', case when ver_tel then t.telefono end)
               order by (rv.estado = 'espera'), t.nombre)
        from reservas rv join tarjetas t on t.id = rv.tarjeta_id
        where rv.clase_id = c.id and rv.estado in ('confirmada','asistio','espera')), '[]'::json))
    order by c.inicio, c.sede), '[]'::json) into r
  from clases c
  where not c.cancelada and (c.inicio at time zone 'America/Guayaquil')::date = d;
  return r;
end $$;
