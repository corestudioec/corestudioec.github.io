-- ═══════════════════════════════════════════════════════════════
-- CORE STUDIO · 23 · Lunes y viernes = Gimnasio · el staff puede mover o quitar alumnas de una clase
-- Ejecutar después de 22_fotos_solo_admin.sql (SQL Editor > New query > Run)
-- ═══════════════════════════════════════════════════════════════

-- 1 · Lunes (1) y viernes (5) pasan a «Gimnasio» (mismas horas, mismos cupos, ambas sedes)
alter table public.clases drop constraint if exists clases_tipo_check;
alter table public.clases add constraint clases_tipo_check
  check (tipo in ('booty_burn','upper_core','cuadricep_gluteo','booty_360','gimnasio','reformer','fuerza','aire_libre','evento'));

update public.plantilla_horario set tipo = 'gimnasio' where dia_semana in (1, 5);

-- Clases ya creadas de lunes y viernes que aún no empiezan (se conservan sus reservas)
update public.clases set tipo = 'gimnasio'
where inicio > now() and tipo <> 'gimnasio'
  and extract(isodow from inicio at time zone 'America/Guayaquil') in (1, 5)
  and not exists (select 1 from public.clases x where x.inicio = clases.inicio and x.sede = clases.sede and x.tipo = 'gimnasio');

-- 2 · Quitar una reserva (uso interno): devuelve la clase al plan y sube a la primera en espera
create or replace function public.cs_quitar_interno(p_reserva bigint) returns void
language plpgsql security definer set search_path = public as $$
declare r reservas; sig reservas;
begin
  select * into r from reservas where id = p_reserva for update;
  if not found or r.estado not in ('confirmada','espera') then return; end if;
  perform 1 from clases where id = r.clase_id for update;
  update reservas set estado = 'cancelada' where id = r.id;
  if r.estado = 'confirmada' then
    update tarjetas set clases_restantes = clases_restantes + 1 where id = r.tarjeta_id and clases_restantes is not null;
    select * into sig from reservas where clase_id = r.clase_id and estado = 'espera' order by creado limit 1 for update skip locked;
    if found then
      update reservas set estado = 'confirmada' where id = sig.id;
      update tarjetas set clases_restantes = clases_restantes - 1 where id = sig.tarjeta_id and clases_restantes is not null;
    end if;
  end if;
end $$;
revoke execute on function public.cs_quitar_interno(bigint) from public, anon, authenticated;

-- 3 · Staff (admin, recepción, coach): quitar a una alumna de una clase
create or replace function public.cs_staff_quitar(p_token text, p_clase bigint) returns json
language plpgsql security definer set search_path = public as $$
declare c clases; rid bigint;
begin
  if not cs_es_staff() then raise exception 'No autorizado'; end if;
  select * into c from clases where id = p_clase;
  if not found then raise exception 'Clase no encontrada.'; end if;
  if c.inicio + make_interval(mins => coalesce(c.duracion_min, 60)) < now() then raise exception 'Esa clase ya terminó.'; end if;
  select rv.id into rid from reservas rv join tarjetas t on t.id = rv.tarjeta_id
  where rv.clase_id = p_clase and t.token::text = p_token and rv.estado in ('confirmada','espera');
  if rid is null then raise exception 'Esa alumna no tiene reserva activa en esta clase.'; end if;
  perform cs_quitar_interno(rid);
  return cs_clases_dia((c.inicio at time zone 'America/Guayaquil')::date);
end $$;

-- 4 · Staff: mover a una alumna de una clase a otra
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
