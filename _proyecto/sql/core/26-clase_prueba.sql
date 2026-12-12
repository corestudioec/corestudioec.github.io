-- ═══════════════════════════════════════════════════════════════
-- CORE STUDIO · 26 · Clase de prueba
-- Ejecutar después de 25_editar_nombre.sql (SQL Editor > New query > Run)
-- · Plan «Clase de prueba» = 1 sola clase.
-- · Solo una vez: no se puede poner a quien ya tomó clases.
-- · El Panel marca a estas alumnas en Clases y reservas y en Alumnas 360.
-- ═══════════════════════════════════════════════════════════════

create or replace function public.cs_plan_prueba() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if new.plan = 'Clase de prueba' and (tg_op = 'INSERT' or old.plan is distinct from new.plan) then
    if tg_op = 'UPDATE' and (
         exists (select 1 from reservas where tarjeta_id = new.id and estado = 'asistio')
      or exists (select 1 from movimientos where tarjeta_id = new.id and actividad = 'clase' and not anulado)) then
      raise exception 'Ya tomó clases en Core. La clase de prueba es solo una vez.';
    end if;
    new.clases_restantes := 1;
  elsif tg_op = 'UPDATE' and old.plan = 'Clase de prueba' and new.plan is distinct from old.plan
        and new.clases_restantes is not distinct from old.clases_restantes then
    new.clases_restantes := null;
  end if;
  return new;
end $$;

drop trigger if exists cs_plan_prueba on tarjetas;
create trigger cs_plan_prueba before insert or update of plan on tarjetas
  for each row execute function cs_plan_prueba();

create or replace function public.cs_tokens_prueba() returns json
language sql stable security definer set search_path = public as $$
  select case when cs_es_staff() then coalesce((select json_agg(token::text) from tarjetas where plan = 'Clase de prueba'), '[]'::json)
              else '[]'::json end $$;

grant execute on function public.cs_tokens_prueba() to authenticated;
