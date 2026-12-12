-- ═══════════════════════════════════════════════════════════════
-- CORE STUDIO · 27 · Una clase por día + no quitar a 10 min de empezar
-- Ejecutar después de 26_clase_prueba.sql (SQL Editor > New query > Run)
-- · Si una alumna queda confirmada en otra clase el mismo día (la reserva ella,
--   la agrega el staff o sube de la lista de espera), su otra clase de ese día
--   se libera sola: vuelve a su plan y sube la primera en espera.
-- · Si el horario fijo intenta reservar un día en que ella ya eligió otra hora,
--   gana la que ella eligió.
-- · Desde 10 minutos antes de empezar, el staff ya no puede quitar ni mover.
-- ═══════════════════════════════════════════════════════════════

create or replace function public.cs_una_por_dia() returns trigger
language plpgsql security definer set search_path = public as $$
declare dia date; otra bigint;
begin
  if pg_trigger_depth() > 1 or new.estado <> 'confirmada' then return new; end if;
  if tg_op = 'UPDATE' and old.estado = 'confirmada' then return new; end if;
  select (inicio at time zone 'America/Guayaquil')::date into dia from clases where id = new.clase_id;
  if new.fijo and exists (
      select 1 from reservas r join clases x on x.id = r.clase_id
      where r.tarjeta_id = new.tarjeta_id and r.id <> new.id and r.estado in ('confirmada','asistio')
        and (x.inicio at time zone 'America/Guayaquil')::date = dia) then
    perform cs_quitar_interno(new.id);
    return new;
  end if;
  for otra in
    select r.id from reservas r join clases x on x.id = r.clase_id
    where r.tarjeta_id = new.tarjeta_id and r.id <> new.id and r.estado in ('confirmada','espera')
      and (x.inicio at time zone 'America/Guayaquil')::date = dia
  loop
    perform cs_quitar_interno(otra);
  end loop;
  return new;
end $$;

drop trigger if exists cs_una_por_dia on reservas;
create trigger cs_una_por_dia after insert or update of estado on reservas
  for each row execute function cs_una_por_dia();

-- Staff: quitar (bloqueado desde 10 min antes)
create or replace function public.cs_staff_quitar(p_token text, p_clase bigint) returns json
language plpgsql security definer set search_path = public as $$
declare c clases; rid bigint;
begin
  if not cs_es_staff() then raise exception 'No autorizado'; end if;
  select * into c from clases where id = p_clase;
  if not found then raise exception 'Clase no encontrada.'; end if;
  if now() >= c.inicio - interval '10 minutes' then raise exception 'Faltan menos de 10 minutos para la clase. Ya no se puede quitar.'; end if;
  select rv.id into rid from reservas rv join tarjetas t on t.id = rv.tarjeta_id
  where rv.clase_id = p_clase and t.token::text = p_token and rv.estado in ('confirmada','espera');
  if rid is null then raise exception 'Esa alumna no tiene reserva activa en esta clase.'; end if;
  perform cs_quitar_interno(rid);
  return cs_clases_dia((c.inicio at time zone 'America/Guayaquil')::date);
end $$;

-- Staff: mover (bloqueado desde 10 min antes de la clase original)
create or replace function public.cs_staff_mover(p_token text, p_de bigint, p_a bigint) returns json
language plpgsql security definer set search_path = public as $$
declare tj tarjetas; cd clases; ca clases; rid bigint; era text; ya reservas;
begin
  if not cs_es_staff() then raise exception 'No autorizado'; end if;
  if p_de = p_a then raise exception 'Elige otra clase.'; end if;
  select * into tj from tarjetas where token::text = p_token for update;
  if not found then raise exception 'No encontramos esa tarjeta.'; end if;
  select * into cd from clases where id = p_de;
  select * into ca from clases where id = p_a and not cancelada for update;
  if cd.id is null or ca.id is null then raise exception 'Clase no disponible.'; end if;
  if now() >= cd.inicio - interval '10 minutes' then raise exception 'Faltan menos de 10 minutos para la clase. Ya no se puede cambiar.'; end if;
  if ca.inicio + make_interval(mins => coalesce(ca.duracion_min, 60)) < now() then raise exception 'La clase nueva ya terminó.'; end if;
  select rv.id, rv.estado into rid, era from reservas rv where rv.clase_id = p_de and rv.tarjeta_id = tj.id and rv.estado in ('confirmada','espera');
  if rid is null then raise exception 'Esa alumna no tiene reserva activa en la clase original.'; end if;
  select * into ya from reservas where clase_id = p_a and tarjeta_id = tj.id;
  if found and ya.estado in ('confirmada','asistio','espera') then raise exception '% ya está en esa clase.', split_part(tj.nombre, ' ', 1); end if;
  if ca.ocupados >= ca.cupos then raise exception 'La clase nueva está llena (%/%).', ca.ocupados, ca.cupos; end if;
  perform cs_quitar_interno(rid);
  select clases_restantes into tj.clases_restantes from tarjetas where id = tj.id;
  if tj.clases_restantes is not null and tj.clases_restantes <= 0 then raise exception 'A % no le quedan clases en su plan.', split_part(tj.nombre, ' ', 1); end if;
  insert into reservas (clase_id, tarjeta_id, estado) values (ca.id, tj.id, 'confirmada')
  on conflict (clase_id, tarjeta_id) do update set estado = 'confirmada', creado = now();
  if tj.clases_restantes is not null then update tarjetas set clases_restantes = clases_restantes - 1 where id = tj.id; end if;
  return cs_clases_dia((cd.inicio at time zone 'America/Guayaquil')::date);
end $$;

grant execute on function public.cs_staff_quitar(text, bigint), public.cs_staff_mover(text, bigint, bigint) to authenticated;

-- Arreglar los dobles que ya existen (de hoy en adelante):
-- se queda la clase que ella eligió (no fija); si las dos son iguales, la más reciente.
do $$
declare otra bigint;
begin
  for otra in
    select id from (
      select r.id, row_number() over (
               partition by r.tarjeta_id, (x.inicio at time zone 'America/Guayaquil')::date
               order by (r.estado = 'asistio') desc, r.fijo asc, r.creado desc) as n
      from reservas r join clases x on x.id = r.clase_id
      where r.estado in ('confirmada','asistio')
        and (x.inicio at time zone 'America/Guayaquil')::date >= (now() at time zone 'America/Guayaquil')::date
    ) z
    where n > 1
  loop
    perform cs_quitar_interno(otra);
  end loop;
end $$;
