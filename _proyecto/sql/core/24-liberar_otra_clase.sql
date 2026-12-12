-- ═══════════════════════════════════════════════════════════════
-- CORE STUDIO · 24 · Si una alumna asiste a otra hora, se libera su reserva de ese mismo día
-- Ejecutar después de 23_gimnasio_y_mover.sql (SQL Editor > New query > Run)
-- Ej.: horario fijo 07:00, hoy vino a las 06:00 → la de las 07:00 queda cancelada,
--      su cupo se libera (sube la primera en espera) y la clase vuelve a su plan.
-- ═══════════════════════════════════════════════════════════════

create or replace function public.cs_marcar_clase(p_token text, p_clase bigint) returns json
language plpgsql security definer set search_path = public as $$
declare tj tarjetas; c clases; rv reservas; a actividades; antes int; nv text; otra bigint;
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
  -- Liberar sus otras reservas de ese día
  for otra in
    select r.id from reservas r join clases x on x.id = r.clase_id
    where r.tarjeta_id = tj.id and r.clase_id <> c.id and r.estado in ('confirmada','espera')
      and (x.inicio at time zone 'America/Guayaquil')::date = (c.inicio at time zone 'America/Guayaquil')::date
  loop
    perform cs_quitar_interno(otra);
  end loop;
  select * into a from actividades where clave = 'clase';
  antes := cs_total(tj.id);
  nv := cs_nivel(antes)->'actual'->>'nombre';
  insert into movimientos (tarjeta_id, actividad, titulo, estrellas, staff_id)
  values (tj.id, a.clave, a.nombre, a.estrellas, auth.uid());
  return json_build_object('sumadas', a.estrellas, 'antes', antes, 'nivel_antes', nv, 'ficha', cs_json_tarjeta(tj.id, true),
    'clase', json_build_object('id', c.id, 'tipo', c.tipo, 'coach', c.coach, 'inicio', c.inicio, 'sede', c.sede));
end $$;

grant execute on function public.cs_marcar_clase(text, bigint) to authenticated;

-- Arreglo de hoy y días pasados recientes: quien ya asistió a una clase deja libre la otra del mismo día
do $$
declare otra bigint;
begin
  for otra in
    select r.id from reservas r join clases x on x.id = r.clase_id
    where r.estado in ('confirmada','espera')
      and x.inicio >= now() - interval '1 day'
      and exists (select 1 from reservas r2 join clases x2 on x2.id = r2.clase_id
                  where r2.tarjeta_id = r.tarjeta_id and r2.estado = 'asistio' and r2.clase_id <> r.clase_id
                    and (x2.inicio at time zone 'America/Guayaquil')::date = (x.inicio at time zone 'America/Guayaquil')::date)
  loop
    perform cs_quitar_interno(otra);
  end loop;
end $$;
