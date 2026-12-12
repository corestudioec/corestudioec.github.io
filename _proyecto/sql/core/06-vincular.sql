-- ═══════════════════════════════════════════════════════════════
-- CORE STUDIO · 06 · Unir una cuenta sin tarjeta (desde la landing)
-- ═══════════════════════════════════════════════════════════════
create or replace function public.cs_vincular(p_nombre text, p_celular text) returns json
language plpgsql security definer set search_path = public as $$
declare tel text := cs_tel(p_celular); t tarjetas;
begin
  if auth.uid() is null then raise exception 'Inicia sesión.'; end if;
  if exists (select 1 from tarjetas where user_id = auth.uid()) then return cs_mi_cuenta(); end if;
  if length(tel) <> 12 then raise exception 'Escribe un celular válido (09...).'; end if;
  select * into t from tarjetas where telefono = tel;
  if found then
    if t.user_id is not null then raise exception 'Ese celular ya está unido a otra cuenta. Entra con ese correo o escríbenos.'; end if;
    update tarjetas set user_id = auth.uid() where id = t.id;
  else
    if length(trim(coalesce(p_nombre, ''))) < 2 then raise exception 'Escribe tu nombre.'; end if;
    insert into tarjetas (codigo, nombre, telefono, user_id) values (cs_nuevo_codigo(), trim(p_nombre), tel, auth.uid());
  end if;
  return cs_mi_cuenta();
end $$;
