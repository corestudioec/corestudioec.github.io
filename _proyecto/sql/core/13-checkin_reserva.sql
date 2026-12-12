-- ═══════════════════════════════════════════════════════════════
-- CORE STUDIO · 13 · Al escanear: ¿está inscrita en esta clase?
-- Ejecutar después de 12_semana.sql (SQL Editor > New query > Run)
-- "Esta clase" = la que empieza en los próximos 45 min o ya está en curso.
-- ═══════════════════════════════════════════════════════════════

create or replace function public.cs_checkin_previo(p_token text) returns json
language plpgsql stable security definer set search_path = public as $$
declare t bigint; r json;
begin
  if not cs_es_staff() then raise exception 'No autorizado'; end if;
  select id into t from tarjetas where token::text = p_token;
  if t is null then raise exception 'No encontramos esa tarjeta.'; end if;
  with ahora as (
    select c.*, (select rv.estado from reservas rv where rv.clase_id = c.id and rv.tarjeta_id = t) as mi_estado
    from clases c
    where not c.cancelada
      and now() between c.inicio - interval '45 minutes' and c.inicio + make_interval(mins => least(coalesce(c.duracion_min, 60), 90))
  )
  select json_build_object(
    'ya_marco', exists (select 1 from movimientos where tarjeta_id = t and actividad = 'clase' and not anulado
                        and (creado at time zone 'America/Guayaquil')::date = cs_hoy_ec()),
    'mia', (select json_build_object('id', a.id, 'tipo', a.tipo, 'coach', a.coach, 'inicio', a.inicio, 'sede', a.sede, 'estado', a.mi_estado)
            from ahora a where a.mi_estado in ('confirmada','asistio') order by abs(extract(epoch from a.inicio - now())) limit 1),
    'actual', coalesce((select json_agg(json_build_object('id', a.id, 'tipo', a.tipo, 'coach', a.coach, 'inicio', a.inicio, 'sede', a.sede,
                        'cupos', a.cupos, 'ocupados', a.ocupados) order by a.inicio, a.sede) from ahora a), '[]'::json),
    'otras', coalesce((select json_agg(json_build_object('tipo', c.tipo, 'inicio', c.inicio, 'sede', c.sede, 'estado', rv.estado) order by c.inicio)
                       from reservas rv join clases c on c.id = rv.clase_id
                       where rv.tarjeta_id = t and rv.estado in ('confirmada','espera') and not c.cancelada
                         and (c.inicio at time zone 'America/Guayaquil')::date = cs_hoy_ec()
                         and c.id not in (select id from ahora)), '[]'::json)
  ) into r;
  return r;
end $$;

-- Marca asistencia en una clase concreta. Si no tenía reserva, la inscribe (solo si hay cupo).
create or replace function public.cs_marcar_clase(p_token text, p_clase bigint) returns json
language plpgsql security definer set search_path = public as $$
declare tj tarjetas; c clases; rv reservas; a actividades; antes int; nv text;
begin
  if not cs_es_staff() then raise exception 'No autorizado'; end if;
  select * into tj from tarjetas where token::text = p_token;
  if not found then raise exception 'No encontramos esa tarjeta.'; end if;
  select * into c from clases where id = p_clase and not cancelada for update;
  if not found then raise exception 'Clase no disponible.'; end if;
  if exists (select 1 from movimientos where tarjeta_id = tj.id and actividad = 'clase' and not anulado
             and (creado at time zone 'America/Guayaquil')::date = cs_hoy_ec()) then
    raise exception 'Ya marcó asistencia hoy.';
  end if;
  select * into rv from reservas where clase_id = c.id and tarjeta_id = tj.id for update;
  if not found or rv.estado not in ('confirmada','asistio') then
    if c.ocupados >= c.cupos then raise exception 'La clase está llena (%/%).', c.ocupados, c.cupos; end if;
    insert into reservas (clase_id, tarjeta_id, estado) values (c.id, tj.id, 'asistio')
    on conflict (clase_id, tarjeta_id) do update set estado = 'asistio';
    if tj.clases_restantes is not null and tj.clases_restantes > 0 then
      update tarjetas set clases_restantes = clases_restantes - 1 where id = tj.id;
    end if;
  else
    update reservas set estado = 'asistio' where id = rv.id;
  end if;
  select * into a from actividades where clave = 'clase';
  antes := cs_total(tj.id);
  nv := cs_nivel(antes)->'actual'->>'nombre';
  insert into movimientos (tarjeta_id, actividad, titulo, estrellas, staff_id)
  values (tj.id, a.clave, a.nombre, a.estrellas, auth.uid());
  return json_build_object('sumadas', a.estrellas, 'antes', antes, 'nivel_antes', nv, 'ficha', cs_json_tarjeta(tj.id, true),
    'clase', json_build_object('id', c.id, 'tipo', c.tipo, 'coach', c.coach, 'inicio', c.inicio, 'sede', c.sede));
end $$;

grant execute on function public.cs_checkin_previo(text) to authenticated;
grant execute on function public.cs_marcar_clase(text, bigint) to authenticated;
