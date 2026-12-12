-- ═══════════════════════════════════════════════════════════════
-- CORE STUDIO · 18 · Avisos en la Core Card (notificaciones push)
-- Ejecutar DESPUÉS de crear la función "push" en Supabase (ver PASOS-AVISOS.md)
-- SQL Editor > New query > pegar todo > Run
-- ═══════════════════════════════════════════════════════════════

create extension if not exists pg_net;
create extension if not exists pg_cron;

-- 1) Celulares que activaron avisos
create table if not exists public.cs_push (
  endpoint text primary key,
  tarjeta_id bigint not null references public.tarjetas on delete cascade,
  p256dh text not null,
  auth text not null,
  creado timestamptz not null default now()
);
alter table public.cs_push enable row level security;

-- 2) La Core Card guarda / quita su suscripción
create or replace function public.cs_push_guardar(p_token text, p_sub jsonb) returns boolean
language plpgsql security definer set search_path = public as $$
declare t bigint;
begin
  select id into t from tarjetas where token::text = p_token;
  if t is null then raise exception 'Tarjeta no válida.'; end if;
  if coalesce(p_sub->>'endpoint', '') = '' then raise exception 'Suscripción no válida.'; end if;
  insert into cs_push (endpoint, tarjeta_id, p256dh, auth)
  values (p_sub->>'endpoint', t, p_sub->'keys'->>'p256dh', p_sub->'keys'->>'auth')
  on conflict (endpoint) do update set tarjeta_id = excluded.tarjeta_id, p256dh = excluded.p256dh, auth = excluded.auth;
  return true;
end $$;

create or replace function public.cs_push_quitar(p_endpoint text) returns boolean
language sql security definer set search_path = public as $$
  delete from cs_push where endpoint = p_endpoint returning true $$;

grant execute on function public.cs_push_guardar(text, jsonb), public.cs_push_quitar(text) to anon, authenticated;

-- 3) Lista de avisos a enviar (solo la usa la función "push")
create or replace function public.cs_push_lote(p_tipo text) returns json
language plpgsql stable security definer set search_path = public as $$
declare r json;
begin
  if p_tipo = 'manana' then
    select coalesce(json_agg(json_build_object('endpoint', p.endpoint, 'p256dh', p.p256dh, 'auth', p.auth,
      'title', 'Mañana entrenas, ' || split_part(t.nombre, ' ', 1),
      'body', 'Mañana: ' || x.txt || '. Si necesitas cambiar de horario, toca aquí.',
      'url', 'estrellas.html?t=' || t.token)), '[]'::json) into r
    from cs_push p join tarjetas t on t.id = p.tarjeta_id
    join lateral (
      select string_agg(initcap(replace(c.tipo, '_', ' ')) || ' a las ' || to_char(c.inicio at time zone 'America/Guayaquil', 'HH24:MI'), ' y ' order by c.inicio) txt
      from reservas rv join clases c on c.id = rv.clase_id
      where rv.tarjeta_id = t.id and rv.estado = 'confirmada' and not c.cancelada
        and (c.inicio at time zone 'America/Guayaquil')::date = cs_hoy_ec() + 1) x on x.txt is not null;
  elsif p_tipo = 'semana' then
    select coalesce(json_agg(json_build_object('endpoint', p.endpoint, 'p256dh', p.p256dh, 'auth', p.auth,
      'title', 'Ya están los cupos de la semana',
      'body', 'Se abrieron las clases de la próxima semana. Reserva tu lugar antes de que se llenen.',
      'url', 'estrellas.html?t=' || t.token)), '[]'::json) into r
    from cs_push p join tarjetas t on t.id = p.tarjeta_id;
  else
    r := '[]'::json;
  end if;
  return r;
end $$;

create or replace function public.cs_push_borrar(p_endpoints text[]) returns void
language sql security definer set search_path = public as $$
  delete from cs_push where endpoint = any(p_endpoints) $$;

revoke execute on function public.cs_push_lote(text), public.cs_push_borrar(text[]) from public, anon, authenticated;
grant execute on function public.cs_push_lote(text), public.cs_push_borrar(text[]) to service_role;

-- 4) Envíos automáticos (hora Ecuador = UTC − 5)
--    · Todos los días a las 20:00: recordatorio a quien tiene clase al día siguiente
--    · Sábado a las 08:10: cupos de la semana (10 min después de que se abren)
select cron.unschedule(jobid) from cron.job where jobname in ('push-hoy', 'push-manana', 'push-semana');
select cron.schedule('push-manana', '0 1 * * *', $c$
  select net.http_post(url := 'https://jukpaqtriemqvxormrgb.supabase.co/functions/v1/Push',
    headers := '{"Content-Type":"application/json","x-clave":"<<CLAVE_PUSH · ver _proyecto/negocio/SECRETOS.md>>"}'::jsonb,
    body := '{"tipo":"manana"}'::jsonb) $c$);
select cron.schedule('push-semana', '10 13 * * 6', $c$
  select net.http_post(url := 'https://jukpaqtriemqvxormrgb.supabase.co/functions/v1/Push',
    headers := '{"Content-Type":"application/json","x-clave":"<<CLAVE_PUSH · ver _proyecto/negocio/SECRETOS.md>>"}'::jsonb,
    body := '{"tipo":"semana"}'::jsonb) $c$);
