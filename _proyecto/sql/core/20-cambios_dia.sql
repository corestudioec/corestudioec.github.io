-- ═══════════════════════════════════════════════════════════════
-- CORE STUDIO · 20 · Cambios del día (pantalla «Hoy» del Panel)
-- Ejecutar después de 19_ajustes.sql
-- · Guarda la hora en que cambia el estado de cada reserva.
-- · cs_cambios_hoy(): quién canceló una clase de hoy y quién se cambió
--   de horario (soltó una clase y tomó otra), para que la coach lo vea.
-- ═══════════════════════════════════════════════════════════════

alter table public.reservas add column if not exists actualizado timestamptz;

create or replace function public.cs_reserva_actualizado() returns trigger
language plpgsql as $$
begin
  if new.estado is distinct from old.estado then new.actualizado := now(); end if;
  return new;
end $$;

drop trigger if exists reserva_actualizado on public.reservas;
create trigger reserva_actualizado before update on public.reservas
  for each row execute function public.cs_reserva_actualizado();

create or replace function public.cs_cambios_hoy() returns json
language plpgsql stable security definer set search_path = public as $$
declare r json;
begin
  if not cs_es_staff() then raise exception 'No autorizado'; end if;
  with hoy as (
    select id from clases
    where not cancelada and (inicio at time zone 'America/Guayaquil')::date = cs_hoy_ec()
  ),
  canc as (
    select rv.id, rv.tarjeta_id, rv.clase_id, coalesce(rv.actualizado, rv.creado) cuando, c.inicio
    from reservas rv join clases c on c.id = rv.clase_id
    where rv.estado = 'cancelada' and not c.cancelada
      and c.inicio > now() - interval '8 days' and c.inicio < now() + interval '8 days'
  ),
  pares as (
    select distinct on (x.id) x.id cid, x.tarjeta_id, x.clase_id de, y.clase_id a, x.cuando
    from canc x
    join reservas y on y.tarjeta_id = x.tarjeta_id and y.clase_id <> x.clase_id
      and y.estado in ('confirmada','espera','asistio')
      and y.creado between x.cuando - interval '1 day' and x.cuando + interval '1 day'
    join clases cy on cy.id = y.clase_id and not cy.cancelada
      and cy.inicio between x.inicio - interval '7 days' and x.inicio + interval '7 days'
    where x.clase_id in (select id from hoy) or y.clase_id in (select id from hoy)
    order by x.id, abs(extract(epoch from y.creado - x.cuando))
  ),
  ev as (
    select 'cambio' tipo, p.tarjeta_id, p.de, p.a, p.cuando from pares p
    union all
    select 'no_va', x.tarjeta_id, x.clase_id, null, x.cuando from canc x
    where x.clase_id in (select id from hoy) and x.id not in (select cid from pares)
  )
  select coalesce(json_agg(json_build_object(
      'tipo', e.tipo, 'alumna', t.nombre, 'token', t.token, 'cuando', e.cuando,
      'de', json_build_object('inicio', cd.inicio, 'tipo', cd.tipo, 'sede', cd.sede, 'coach', cd.coach),
      'a', case when ca.id is null then null else json_build_object('inicio', ca.inicio, 'tipo', ca.tipo, 'sede', ca.sede, 'coach', ca.coach) end
    ) order by e.cuando desc), '[]'::json) into r
  from ev e
  join tarjetas t on t.id = e.tarjeta_id
  join clases cd on cd.id = e.de
  left join clases ca on ca.id = e.a;
  return r;
end $$;

grant execute on function public.cs_cambios_hoy() to authenticated;
