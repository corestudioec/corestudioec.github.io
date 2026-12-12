-- ═══════════════════════════════════════════════════════════════
-- CORE STUDIO · 17 · Cancelar sin descuento + cambiar el horario fijo en el día
-- Ejecutar después de 16_horario_fijo.sql
-- · Cancelar una reserva siempre devuelve la clase (ya no hay penalidad de 6 h).
-- · La Core Card sabe qué reserva es del horario fijo y muestra «Cambiar».
-- · El recordatorio por WhatsApp se manda desde el Panel (botón WhatsApp de cada alumna).
-- ═══════════════════════════════════════════════════════════════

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
    update tarjetas set clases_restantes = clases_restantes + 1 where id = r.tarjeta_id and clases_restantes is not null;
    select * into sig from reservas where clase_id = c.id and estado = 'espera' order by creado limit 1 for update skip locked;
    if found then
      update reservas set estado = 'confirmada' where id = sig.id;
      update tarjetas set clases_restantes = clases_restantes - 1 where id = sig.tarjeta_id and clases_restantes is not null;
    end if;
  end if;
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
    update tarjetas set clases_restantes = clases_restantes + 1 where id = r.tarjeta_id and clases_restantes is not null;
    select * into sig from reservas where clase_id = c.id and estado = 'espera' order by creado limit 1 for update skip locked;
    if found then
      update reservas set estado = 'confirmada' where id = sig.id;
      update tarjetas set clases_restantes = clases_restantes - 1 where id = sig.tarjeta_id and clases_restantes is not null;
    end if;
  end if;
end $$;

-- Agenda de la tarjeta: marca qué reserva es del horario fijo (para mostrar «Cambiar»).
-- Si la alumna la libera, esa semana no se vuelve a reservar sola y puede elegir otra clase.
create or replace function public.cs_agenda(p_token text) returns json
language plpgsql stable security definer set search_path = public as $$
declare t bigint; r json;
begin
  select id into t from tarjetas where token::text = p_token;
  if t is null then return null; end if;
  select json_build_object('clases', coalesce((
    select json_agg(json_build_object('id', c.id, 'tipo', c.tipo, 'coach', c.coach, 'inicio', c.inicio, 'duracion_min', c.duracion_min,
             'cupos', c.cupos, 'ocupados', c.ocupados, 'en_espera', c.en_espera, 'sede', c.sede,
             'mi_reserva', (select json_build_object('id', rv.id, 'estado', rv.estado, 'fijo', rv.fijo) from reservas rv
                            where rv.clase_id = c.id and rv.tarjeta_id = t and rv.estado in ('confirmada','espera','asistio'))) order by c.inicio)
    from clases c
    where not c.cancelada and c.inicio > now() - interval '2 hours' and c.inicio < now() + interval '7 days'), '[]'::json)) into r;
  return r;
end $$;
