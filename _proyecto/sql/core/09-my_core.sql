-- ═══════════════════════════════════════════════════════════════
-- CORE STUDIO · 09 · MY CORE (perfil fitness privado de cada alumna)
-- Foto de perfil, nacimiento, sede, plan y vencimiento, horario fijo,
-- reservas próximas, % de asistencia y fotos de progreso PRIVADAS.
-- Ejecutar DESPUÉS de 08 (SQL Editor > New query > Run)
-- ═══════════════════════════════════════════════════════════════

alter table public.tarjetas add column if not exists foto_perfil text;
alter table public.tarjetas add column if not exists nacimiento date;
alter table public.tarjetas add column if not exists sede text;
alter table public.tarjetas add column if not exists plan_vence date;
alter table public.tarjetas add column if not exists horario_fijo text;

create table if not exists public.fotos_progreso (
  id bigint generated always as identity primary key,
  tarjeta_id bigint not null references public.tarjetas on delete cascade,
  path text not null,
  nota text,
  subida_por uuid references auth.users on delete set null,
  creado timestamptz not null default now()
);
alter table public.fotos_progreso enable row level security;  -- sin políticas: solo vía funciones

-- Bucket PRIVADO. Rutas: <token>/perfil/... y <token>/progreso/...
insert into storage.buckets (id, name, public) values ('mycore', 'mycore', false)
on conflict (id) do update set public = false;

create or replace function public.cs_es_duena(p_token text) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from tarjetas where token::text = p_token and user_id = auth.uid()) $$;

drop policy if exists "mycore ver" on storage.objects;
drop policy if exists "mycore subir" on storage.objects;
drop policy if exists "mycore borrar" on storage.objects;
create policy "mycore ver" on storage.objects for select to authenticated using (
  bucket_id = 'mycore' and (
    public.cs_es_duena((storage.foldername(name))[1])
    or ((storage.foldername(name))[2] = 'perfil' and public.cs_es_staff())
    or ((storage.foldername(name))[2] = 'progreso' and coalesce(public.cs_rol(), '') in ('coach','admin'))));
create policy "mycore subir" on storage.objects for insert to authenticated with check (
  bucket_id = 'mycore' and (
    public.cs_es_duena((storage.foldername(name))[1])
    or ((storage.foldername(name))[2] = 'perfil' and public.cs_es_staff())
    or ((storage.foldername(name))[2] = 'progreso' and coalesce(public.cs_rol(), '') in ('coach','admin'))));
create policy "mycore borrar" on storage.objects for delete to authenticated using (
  bucket_id = 'mycore' and (
    public.cs_es_duena((storage.foldername(name))[1])
    or coalesce(public.cs_rol(), '') in ('coach','admin')));

-- Ficha MY CORE para el panel
create or replace function public.cs_mycore(p_token text) returns json
language plpgsql stable security definer set search_path = public as $$
declare t tarjetas; rol text := cs_rol(); asis int; falt int; r json;
begin
  if rol is null and not cs_es_duena(p_token) then raise exception 'No autorizado'; end if;
  select * into t from tarjetas where token::text = p_token;
  if not found then raise exception 'No encontramos esa tarjeta.'; end if;
  select count(*) filter (where rv.estado = 'asistio'), count(*) filter (where rv.estado = 'falta')
    into asis, falt
  from reservas rv join clases c on c.id = rv.clase_id
  where rv.tarjeta_id = t.id and c.inicio < now() and c.inicio > now() - interval '90 days';
  select json_build_object(
    'foto_perfil', t.foto_perfil, 'nacimiento', t.nacimiento, 'sede', t.sede,
    'plan', t.plan, 'plan_vence', t.plan_vence, 'horario_fijo', t.horario_fijo,
    'asistidas_90', asis, 'faltas_90', falt,
    'pct_asistencia', case when asis + falt > 0 then round(100.0 * asis / (asis + falt)) end,
    'reservas', coalesce((select json_agg(json_build_object('inicio', c.inicio, 'tipo', c.tipo, 'coach', c.coach, 'estado', rv.estado) order by c.inicio)
        from reservas rv join clases c on c.id = rv.clase_id
        where rv.tarjeta_id = t.id and rv.estado in ('confirmada','espera') and c.inicio > now() and not c.cancelada), '[]'::json),
    've_fotos', rol in ('coach','admin') or cs_es_duena(p_token),
    'edita_datos', rol in ('recepcion','admin'),
    'fotos', case when rol in ('coach','admin') or cs_es_duena(p_token) then coalesce((
        select json_agg(json_build_object('id', f.id, 'path', f.path, 'nota', f.nota, 'creado', f.creado) order by f.creado desc)
        from fotos_progreso f where f.tarjeta_id = t.id), '[]'::json) end
  ) into r;
  return r;
end $$;

create or replace function public.cs_mycore_guardar(p_token text, p_nacimiento date, p_sede text, p_plan text, p_vence date, p_horario text) returns json
language plpgsql security definer set search_path = public as $$
begin
  if coalesce(cs_rol(), '') not in ('recepcion','admin') then raise exception 'Solo recepción o admin pueden editar estos datos.'; end if;
  update tarjetas set nacimiento = p_nacimiento, sede = nullif(trim(p_sede), ''), plan = nullif(trim(p_plan), ''),
    plan_vence = p_vence, horario_fijo = nullif(trim(p_horario), '') where token::text = p_token;
  if not found then raise exception 'No encontramos esa tarjeta.'; end if;
  return cs_mycore(p_token);
end $$;

create or replace function public.cs_foto_perfil(p_token text, p_path text) returns json
language plpgsql security definer set search_path = public as $$
begin
  if not cs_es_staff() and not cs_es_duena(p_token) then raise exception 'No autorizado'; end if;
  update tarjetas set foto_perfil = p_path where token::text = p_token;
  return cs_mycore(p_token);
end $$;

create or replace function public.cs_foto_progreso(p_token text, p_path text, p_nota text default null) returns json
language plpgsql security definer set search_path = public as $$
declare t bigint;
begin
  if coalesce(cs_rol(), '') not in ('coach','admin') and not cs_es_duena(p_token) then raise exception 'Solo la alumna, coaches o admin.'; end if;
  select id into t from tarjetas where token::text = p_token;
  insert into fotos_progreso (tarjeta_id, path, nota, subida_por) values (t, p_path, nullif(trim(p_nota), ''), auth.uid());
  return cs_mycore(p_token);
end $$;

create or replace function public.cs_foto_progreso_borrar(p_id bigint) returns json
language plpgsql security definer set search_path = public as $$
declare f fotos_progreso; tk text;
begin
  select * into f from fotos_progreso where id = p_id;
  if not found then raise exception 'Foto no encontrada.'; end if;
  select token::text into tk from tarjetas where id = f.tarjeta_id;
  if coalesce(cs_rol(), '') not in ('coach','admin') and not cs_es_duena(tk) then raise exception 'No autorizado'; end if;
  delete from fotos_progreso where id = p_id;
  delete from storage.objects where bucket_id = 'mycore' and name = f.path;
  return cs_mycore(tk);
end $$;
