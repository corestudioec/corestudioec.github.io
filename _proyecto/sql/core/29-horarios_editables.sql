-- ═══════════════════════════════════════════════════════════════
-- CORE STUDIO · 29 · Horarios, cupos y nombres editables · Lunes y viernes: Pilates + Gym
-- Ejecutar después de 28_rutinas_generales.sql (SQL Editor > New query > Run)
-- ═══════════════════════════════════════════════════════════════

-- 1 · Nuevo tipo «pilates» y nombre editable por horario y por clase
alter table public.clases drop constraint if exists clases_tipo_check;
alter table public.clases add constraint clases_tipo_check
  check (tipo in ('booty_burn','upper_core','cuadricep_gluteo','booty_360','gimnasio','pilates','reformer','fuerza','aire_libre','evento'));
alter table public.plantilla_horario add column if not exists nombre text;
alter table public.clases add column if not exists nombre text;

update public.plantilla_horario set nombre = 'Gym Full Body' where tipo = 'gimnasio' and nombre is null;

-- 2 · Lunes y viernes: Pilates Full Body (el gym mantiene todos sus horarios)
insert into public.plantilla_horario (dia_semana, hora_inicio, hora_fin, tipo, cupos, sede, nombre)
select d, h::time, (h::time + interval '1 hour')::time, 'pilates', 12, s, 'Pilates Full Body'
from (values (1), (5)) dd(d)
cross join (values ('pro', '06:00'), ('pro', '17:00'), ('pro', '19:00'), ('revolution', '06:00'), ('revolution', '19:00')) x(s, h)
where not exists (select 1 from public.plantilla_horario p where p.dia_semana = d and p.sede = s and p.hora_inicio = h::time and p.tipo = 'pilates');

-- 3 · Generar clases copiando el nombre
create or replace function public.generar_clases(p_dias int default 7) returns int
language plpgsql security definer set search_path = public as $$
declare n int;
begin
  insert into clases (tipo, coach, inicio, duracion_min, cupos, sede, nombre)
  select p.tipo, p.coach, (d::date + p.hora_inicio) at time zone 'America/Guayaquil',
         extract(epoch from (p.hora_fin - p.hora_inicio))::int / 60, p.cupos, p.sede, p.nombre
  from generate_series(cs_hoy_ec(), cs_hoy_ec() + p_dias, interval '1 day') d
  join plantilla_horario p on p.dia_semana = extract(isodow from d)
  on conflict (inicio, tipo, sede) do nothing;
  get diagnostics n = row_count;
  perform cs_aplicar_horarios(null);
  return n;
end $$;

-- Clases futuras ya creadas toman el nombre de su horario
update public.clases c set nombre = p.nombre
from public.plantilla_horario p
where c.inicio > now() and c.nombre is null and p.nombre is not null
  and p.tipo = c.tipo and p.sede = c.sede
  and p.dia_semana = extract(isodow from c.inicio at time zone 'America/Guayaquil')
  and p.hora_inicio = (c.inicio at time zone 'America/Guayaquil')::time;

select public.generar_clases(7);

-- 4 · Si suben los cupos, entran las primeras de la lista de espera
create or replace function public.cs_subir_espera(p_clase bigint) returns void
language plpgsql security definer set search_path = public as $$
declare c clases; sig reservas;
begin
  loop
    select * into c from clases where id = p_clase for update;
    exit when c.ocupados >= c.cupos;
    select * into sig from reservas where clase_id = p_clase and estado = 'espera' order by creado limit 1 for update skip locked;
    exit when not found;
    update reservas set estado = 'confirmada' where id = sig.id;
    update tarjetas set clases_restantes = clases_restantes - 1 where id = sig.tarjeta_id and clases_restantes is not null;
  end loop;
end $$;
revoke execute on function public.cs_subir_espera(bigint) from public, anon, authenticated;

-- 5 · Horario semanal (lista para el admin)
create or replace function public.cs_horarios_admin() returns json
language plpgsql stable security definer set search_path = public as $$
begin
  if not cs_es_admin() then raise exception 'Solo admin puede editar horarios.'; end if;
  return (select coalesce(json_agg(json_build_object('id', id, 'dia', dia_semana, 'inicio', to_char(hora_inicio, 'HH24:MI'), 'fin', to_char(hora_fin, 'HH24:MI'),
            'tipo', tipo, 'nombre', nombre, 'cupos', cupos, 'sede', sede, 'coach', coach) order by dia_semana, hora_inicio, sede, tipo), '[]'::json)
          from plantilla_horario);
end $$;

-- 6 · Crear o editar un horario (se aplica a las clases futuras de ese horario)
create or replace function public.cs_horario_slot_guardar(p_id bigint, p_dia int, p_inicio text, p_fin text, p_sede text,
  p_modalidad text, p_nombre text, p_cupos int, p_coach text) returns json
language plpgsql security definer set search_path = public as $$
declare o plantilla_horario; t text; nid bigint; mismo boolean := false; rec record;
begin
  if not cs_es_admin() then raise exception 'Solo admin puede editar horarios.'; end if;
  if p_dia not between 1 and 7 then raise exception 'Día no válido.'; end if;
  if p_sede not in ('pro','revolution') then raise exception 'Sede no válida.'; end if;
  if coalesce(p_cupos, 0) < 1 then raise exception 'Los cupos deben ser al menos 1.'; end if;
  if p_fin::time <= p_inicio::time then raise exception 'La hora de fin debe ser después de la de inicio.'; end if;
  if p_id is not null then select * into o from plantilla_horario where id = p_id; if not found then raise exception 'Horario no encontrado.'; end if; end if;
  t := case when p_modalidad = 'gym' then 'gimnasio' when o.id is not null and o.tipo <> 'gimnasio' then o.tipo else 'pilates' end;
  if exists (select 1 from plantilla_horario where dia_semana = p_dia and sede = p_sede and hora_inicio = p_inicio::time and tipo = t and id is distinct from p_id) then
    raise exception 'Ya existe ese horario en esa sede.';
  end if;

  if o.id is null then
    insert into plantilla_horario (dia_semana, hora_inicio, hora_fin, tipo, coach, cupos, sede, nombre)
    values (p_dia, p_inicio::time, p_fin::time, t, nullif(trim(p_coach), ''), p_cupos, p_sede, nullif(trim(p_nombre), '')) returning id into nid;
  else
    nid := o.id;
    mismo := o.dia_semana = p_dia and o.hora_inicio = p_inicio::time and o.sede = p_sede and o.tipo = t;
    update plantilla_horario set dia_semana = p_dia, hora_inicio = p_inicio::time, hora_fin = p_fin::time, tipo = t,
      coach = nullif(trim(p_coach), ''), cupos = p_cupos, sede = p_sede, nombre = nullif(trim(p_nombre), '') where id = o.id;
    for rec in select c.id from clases c
      where c.inicio > now() and not c.cancelada and c.tipo = o.tipo and c.sede = o.sede
        and extract(isodow from c.inicio at time zone 'America/Guayaquil') = o.dia_semana
        and (c.inicio at time zone 'America/Guayaquil')::time = o.hora_inicio loop
      if mismo then
        update clases set nombre = nullif(trim(p_nombre), ''), coach = nullif(trim(p_coach), ''),
          cupos = greatest(p_cupos, ocupados), duracion_min = extract(epoch from (p_fin::time - p_inicio::time))::int / 60 where id = rec.id;
        perform cs_subir_espera(rec.id);
      elsif not exists (select 1 from reservas where clase_id = rec.id and estado in ('confirmada','espera','asistio')) then
        delete from clases where id = rec.id;
      end if;
    end loop;
  end if;
  perform generar_clases(7);
  return cs_horarios_admin();
end $$;

-- 7 · Quitar un horario (las clases futuras sin reservas se borran; las que tienen alumnas se quedan)
create or replace function public.cs_horario_slot_borrar(p_id bigint) returns json
language plpgsql security definer set search_path = public as $$
declare o plantilla_horario; n int;
begin
  if not cs_es_admin() then raise exception 'Solo admin puede editar horarios.'; end if;
  select * into o from plantilla_horario where id = p_id;
  if not found then raise exception 'Horario no encontrado.'; end if;
  delete from clases c where c.inicio > now() and c.tipo = o.tipo and c.sede = o.sede
    and extract(isodow from c.inicio at time zone 'America/Guayaquil') = o.dia_semana
    and (c.inicio at time zone 'America/Guayaquil')::time = o.hora_inicio
    and not exists (select 1 from reservas r where r.clase_id = c.id and r.estado in ('confirmada','espera','asistio'));
  select count(*) into n from clases c where c.inicio > now() and not c.cancelada and c.tipo = o.tipo and c.sede = o.sede
    and extract(isodow from c.inicio at time zone 'America/Guayaquil') = o.dia_semana
    and (c.inicio at time zone 'America/Guayaquil')::time = o.hora_inicio;
  delete from plantilla_horario where id = p_id;
  return json_build_object('lista', cs_horarios_admin(), 'quedan', n);
end $$;

-- 8 · Editar una sola clase (nombre y cupos de ese día)
create or replace function public.cs_clase_editar(p_clase bigint, p_nombre text, p_cupos int) returns json
language plpgsql security definer set search_path = public as $$
declare c clases;
begin
  if not cs_es_admin() then raise exception 'Solo admin puede editar clases.'; end if;
  select * into c from clases where id = p_clase for update;
  if not found then raise exception 'Clase no encontrada.'; end if;
  if coalesce(p_cupos, 0) < 1 then raise exception 'Los cupos deben ser al menos 1.'; end if;
  if p_cupos < c.ocupados then raise exception 'Ya hay % reservadas. Los cupos no pueden ser menos.', c.ocupados; end if;
  update clases set nombre = nullif(trim(p_nombre), ''), cupos = p_cupos where id = p_clase;
  perform cs_subir_espera(p_clase);
  return cs_clases_dia((c.inicio at time zone 'America/Guayaquil')::date);
end $$;

-- 9 · Nombres de clases (para Panel y Core Card)
create or replace function public.cs_clases_nombres(p_ids bigint[]) returns json
language sql stable security definer set search_path = public as $$
  select coalesce(json_object_agg(id::text, nombre), '{}'::json) from clases where id = any(p_ids) and nombre is not null $$;

grant execute on function public.cs_horarios_admin(), public.cs_horario_slot_guardar(bigint, int, text, text, text, text, text, int, text),
  public.cs_horario_slot_borrar(bigint), public.cs_clase_editar(bigint, text, int) to authenticated;
grant execute on function public.cs_clases_nombres(bigint[]) to anon, authenticated;
