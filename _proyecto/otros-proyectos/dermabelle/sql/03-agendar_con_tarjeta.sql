-- ═══════════════════════════════════════════════════════════════
-- DERMABELLE · 10 · Agendar desde la Dermabelle Card sin volver a escribir datos
-- Ejecutar DESPUÉS de 09 (SQL Editor > New query > Run)
-- ═══════════════════════════════════════════════════════════════
create or replace function public.db_agendar_token(p_token text, p_servicio bigint, p_dia date, p_hora text) returns json
language plpgsql security definer set search_path = public as $$
declare cl db_clientas;
begin
  select * into cl from db_clientas where token::text = p_token;
  if not found then raise exception 'No encontramos tu Dermabelle Card.'; end if;
  return db_agendar(cl.nombre, cl.telefono, p_servicio, p_dia, p_hora);
end $$;

grant execute on function public.db_agendar_token(text, bigint, date, text) to anon, authenticated;
