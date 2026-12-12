-- ═══════════════════════════════════════════════════════════════
-- CORE STUDIO · 07 · Reservar desde la tarjeta (CoreCard)
-- ═══════════════════════════════════════════════════════════════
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
