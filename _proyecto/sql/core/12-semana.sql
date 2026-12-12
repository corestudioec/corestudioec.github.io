-- ═══════════════════════════════════════════════════════════════
-- CORE STUDIO · 12 · Solo 7 días de clases · se abren cada sábado
-- Ejecutar después de 11_sedes.sql (SQL Editor > New query > Run)
-- ═══════════════════════════════════════════════════════════════

-- 1) Generar solo los próximos 7 días (ambas sedes)
create or replace function public.generar_clases(p_dias int default 7) returns int
language plpgsql security definer set search_path = public as $$
declare n int;
begin
  insert into clases (tipo, coach, inicio, duracion_min, cupos, sede)
  select p.tipo, p.coach, (d::date + p.hora_inicio) at time zone 'America/Guayaquil',
         extract(epoch from (p.hora_fin - p.hora_inicio))::int / 60, p.cupos, p.sede
  from generate_series(cs_hoy_ec(), cs_hoy_ec() + p_dias, interval '1 day') d
  join plantilla_horario p on p.dia_semana = extract(isodow from d)
  on conflict (inicio, tipo, sede) do nothing;
  get diagnostics n = row_count;
  return n;
end $$;

-- 2) Quitar las clases que ya se habían creado más allá de 7 días (solo las que no tienen reservas)
delete from public.clases
where inicio >= ((cs_hoy_ec() + 8)::timestamp at time zone 'America/Guayaquil')
  and ocupados = 0 and en_espera = 0;

-- 3) Generar la semana actual
select public.generar_clases(7);

-- 4) Automático: cada sábado a las 08:00 (hora Ecuador = 13:00 UTC) se abre la semana siguiente
create extension if not exists pg_cron;
select cron.unschedule(jobid) from cron.job where jobname in ('generar-clases', 'abrir-semana');
select cron.schedule('abrir-semana', '0 13 * * 6', 'select public.generar_clases(7)');
