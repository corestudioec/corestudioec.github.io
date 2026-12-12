-- ═══════════════════════════════════════════════════════════════
-- CORE STUDIO · 02 · Rol Coach, progreso, objetivo, lesiones y notas
-- Ejecutar DESPUÉS de schema.sql (SQL Editor > New query > Run)
-- ═══════════════════════════════════════════════════════════════

-- Rol coach
alter table public.staff drop constraint if exists staff_rol_check;
alter table public.staff add constraint staff_rol_check check (rol in ('admin','recepcion','coach'));

-- Perfil de entrenamiento de la alumna (lo llena la coach)
alter table public.tarjetas add column if not exists objetivo text;
alter table public.tarjetas add column if not exists lesiones text;

-- Notas privadas (las ven coaches y admin, no recepción ni la alumna)
create table if not exists public.notas (
  id bigint generated always as identity primary key,
  tarjeta_id bigint not null references public.tarjetas on delete cascade,
  staff_id uuid references auth.users on delete set null,
  texto text not null,
  creado timestamptz not null default now()
);
alter table public.notas enable row level security;

-- 4 coaches de ejemplo repartidas en el horario (cambiar nombres después)
update public.plantilla_horario set coach = 'Coach ' || (1 + (id % 4)) where coach is null;
update public.clases set coach = 'Coach ' || (1 + (id % 4)) where coach is null;

create or replace function public.cs_rol() returns text
language sql stable security definer set search_path = public as $$
  select rol from staff where user_id = auth.uid() $$;

-- Coach: solo puede marcar asistencia (no sumar otras estrellas)
create or replace function public.cs_sumar(p_token text, p_actividad text, p_monto numeric default null) returns json
language plpgsql security definer set search_path = public as $$
declare t bigint; a actividades; n int; antes int; nv text;
begin
  if not cs_es_staff() then raise exception 'No autorizado'; end if;
  if cs_rol() = 'coach' and p_actividad <> 'clase' then raise exception 'Las coaches solo pueden marcar asistencia.'; end if;
  select id into t from tarjetas where token::text = p_token;
  if t is null then raise exception 'No encontramos esa tarjeta.'; end if;
  select * into a from actividades where clave = p_actividad;
  if not found then raise exception 'Actividad no válida.'; end if;
  if a.por_monto is not null then
    n := floor(coalesce(p_monto, 0) / a.por_monto)::int * a.estrellas;
    if n < 1 then raise exception 'La compra debe ser de al menos $%.', a.por_monto; end if;
  else n := a.estrellas; end if;
  if p_actividad = 'clase' and exists (select 1 from movimientos where tarjeta_id = t and actividad = 'clase' and not anulado
      and (creado at time zone 'America/Guayaquil')::date = cs_hoy_ec()) then
    raise exception 'Ya marcó asistencia hoy.';
  end if;
  antes := cs_total(t);
  nv := cs_nivel(antes)->'actual'->>'nombre';
  insert into movimientos (tarjeta_id, actividad, titulo, estrellas, monto, staff_id)
  values (t, a.clave, a.nombre, n, case when a.por_monto is not null then p_monto end, auth.uid());
  if p_actividad = 'clase' then
    update reservas set estado = 'asistio' where id = (
      select r.id from reservas r join clases c on c.id = r.clase_id
      where r.tarjeta_id = t and r.estado = 'confirmada'
        and (c.inicio at time zone 'America/Guayaquil')::date = cs_hoy_ec()
      order by abs(extract(epoch from c.inicio - now())) limit 1);
  end if;
  return json_build_object('sumadas', n, 'antes', antes, 'nivel_antes', nv, 'ficha', cs_json_tarjeta(t, true));
end $$;

-- Coach: no registra alumnas nuevas
create or replace function public.cs_registrar(p_nombre text, p_telefono text, p_plan text default null) returns json
language plpgsql security definer set search_path = public as $$
declare tel text := cs_tel(p_telefono); t bigint;
begin
  if not cs_es_staff() or cs_rol() = 'coach' then raise exception 'No autorizado'; end if;
  if length(trim(coalesce(p_nombre, ''))) < 2 then raise exception 'Escribe el nombre.'; end if;
  if length(tel) <> 12 then raise exception 'Escribe un WhatsApp válido (099...).'; end if;
  select id into t from tarjetas where telefono = tel;
  if t is not null then return json_build_object('existente', true, 'ficha', cs_json_tarjeta(t, true)); end if;
  insert into tarjetas (codigo, nombre, telefono, plan) values (cs_nuevo_codigo(), trim(p_nombre), tel, p_plan) returning id into t;
  return json_build_object('existente', false, 'ficha', cs_json_tarjeta(t, true));
end $$;

-- Clases de hoy con quién reservó, objetivo y lesiones
create or replace function public.cs_clases_hoy() returns json
language plpgsql stable security definer set search_path = public as $$
declare r json;
begin
  if not cs_es_staff() then raise exception 'No autorizado'; end if;
  select coalesce(json_agg(json_build_object(
      'id', c.id, 'tipo', c.tipo, 'coach', c.coach, 'inicio', c.inicio, 'cupos', c.cupos, 'ocupados', c.ocupados,
      'alumnas', coalesce((
        select json_agg(json_build_object('token', t.token, 'nombre', t.nombre, 'objetivo', t.objetivo, 'lesiones', t.lesiones, 'estado', rv.estado)
                        order by (rv.estado = 'espera'), t.nombre)
        from reservas rv join tarjetas t on t.id = rv.tarjeta_id
        where rv.clase_id = c.id and rv.estado in ('confirmada','asistio','espera')), '[]'::json))
    order by c.inicio), '[]'::json) into r
  from clases c
  where not c.cancelada and (c.inicio at time zone 'America/Guayaquil')::date = cs_hoy_ec();
  return r;
end $$;

-- Progreso de una alumna
create or replace function public.cs_progreso(p_token text) returns json
language plpgsql stable security definer set search_path = public as $$
declare t tarjetas; rol text := cs_rol(); racha int := 0; w timestamp; r json;
begin
  if rol is null then raise exception 'No autorizado'; end if;
  select * into t from tarjetas where token::text = p_token;
  if not found then raise exception 'No encontramos esa tarjeta.'; end if;

  w := date_trunc('week', now() at time zone 'America/Guayaquil');
  if not exists (select 1 from movimientos where tarjeta_id = t.id and actividad = 'clase' and not anulado
                 and date_trunc('week', creado at time zone 'America/Guayaquil') = w) then
    w := w - interval '1 week';
  end if;
  while exists (select 1 from movimientos where tarjeta_id = t.id and actividad = 'clase' and not anulado
                and date_trunc('week', creado at time zone 'America/Guayaquil') = w) loop
    racha := racha + 1; w := w - interval '1 week';
  end loop;

  select json_build_object(
    'objetivo', t.objetivo, 'lesiones', t.lesiones, 'racha', racha,
    'meses', (select json_agg(json_build_object('mes', to_char(m, 'YYYY-MM'),
                 'n', (select count(*) from movimientos x where x.tarjeta_id = t.id and x.actividad = 'clase' and not x.anulado
                       and date_trunc('month', x.creado at time zone 'America/Guayaquil') = m)) order by m)
              from generate_series(date_trunc('month', now() at time zone 'America/Guayaquil') - interval '5 months',
                                   date_trunc('month', now() at time zone 'America/Guayaquil'), interval '1 month') m),
    'ultima', (select max(creado) from movimientos where tarjeta_id = t.id and actividad = 'clase' and not anulado),
    'tipos', (select json_object_agg(q.tipo, q.n) from (
                select c.tipo, count(*) n from reservas rv join clases c on c.id = rv.clase_id
                where rv.tarjeta_id = t.id and rv.estado = 'asistio' group by c.tipo) q),
    'retos', (select count(*) from reto_envios where tarjeta_id = t.id and estado = 'aprobado'),
    'fotos', coalesce((select json_agg(f.foto_path) from (select foto_path from reto_envios
               where tarjeta_id = t.id and estado = 'aprobado' order by creado desc limit 6) f), '[]'::json),
    've_notas', rol in ('coach','admin'),
    'edita', rol in ('coach','admin'),
    'notas', case when rol in ('coach','admin') then coalesce((
               select json_agg(json_build_object('id', n.id, 'texto', n.texto, 'creado', n.creado, 'autor', s.nombre,
                        'mia', n.staff_id = auth.uid()) order by n.creado desc)
               from notas n left join staff s on s.user_id = n.staff_id where n.tarjeta_id = t.id), '[]'::json) end
  ) into r;
  return r;
end $$;

create or replace function public.cs_perfil(p_token text, p_objetivo text, p_lesiones text) returns json
language plpgsql security definer set search_path = public as $$
begin
  if coalesce(cs_rol(), '') not in ('coach','admin') then raise exception 'Solo coaches o admin pueden editar esto.'; end if;
  update tarjetas set objetivo = nullif(trim(p_objetivo), ''), lesiones = nullif(trim(p_lesiones), '') where token::text = p_token;
  if not found then raise exception 'No encontramos esa tarjeta.'; end if;
  return cs_progreso(p_token);
end $$;

create or replace function public.cs_nota(p_token text, p_texto text) returns json
language plpgsql security definer set search_path = public as $$
declare t bigint;
begin
  if coalesce(cs_rol(), '') not in ('coach','admin') then raise exception 'Solo coaches o admin pueden escribir notas.'; end if;
  if length(trim(coalesce(p_texto, ''))) < 2 then raise exception 'Escribe la nota.'; end if;
  select id into t from tarjetas where token::text = p_token;
  if t is null then raise exception 'No encontramos esa tarjeta.'; end if;
  insert into notas (tarjeta_id, staff_id, texto) values (t, auth.uid(), trim(p_texto));
  return cs_progreso(p_token);
end $$;

create or replace function public.cs_borrar_nota(p_id bigint) returns json
language plpgsql security definer set search_path = public as $$
declare n notas; tk text;
begin
  select * into n from notas where id = p_id;
  if not found then raise exception 'Nota no encontrada.'; end if;
  if n.staff_id is distinct from auth.uid() and coalesce(cs_rol(), '') <> 'admin' then raise exception 'Solo puedes borrar tus notas.'; end if;
  delete from notas where id = p_id;
  select token::text into tk from tarjetas where id = n.tarjeta_id;
  return cs_progreso(tk);
end $$;

-- ═══ Dar acceso a una coach ═══════════════════════════════════
-- 1) Authentication > Users > Add user (su correo + clave, "Auto Confirm User").
-- 2) Ejecutar cambiando nombre y correo:
-- insert into staff (user_id, nombre, rol)
-- select id, 'Coach Andrea', 'coach' from auth.users where email = 'andrea@correo.com';
