-- Horario real Strong Pilates · lunes a viernes · clases de 1 hora
alter table public.clases drop constraint if exists clases_tipo_check;
alter table public.clases add constraint clases_tipo_check
  check (tipo in ('booty_burn','upper_core','cuadricep_gluteo','booty_360','reformer','fuerza','aire_libre','evento'));

delete from public.plantilla_horario;
insert into public.plantilla_horario (dia_semana, hora_inicio, hora_fin, tipo)
select d.dia, h.i, h.i + interval '1 hour', d.tipo
from (values (1,'booty_burn'),(2,'upper_core'),(3,'cuadricep_gluteo'),(4,'upper_core'),(5,'booty_360')) d(dia, tipo),
     (values ('06:00'::time),('07:00'),('08:00'),('17:00'),('18:00'),('19:00')) h(i);

-- Clases futuras del horario de ejemplo: se borran las vacías y se cancelan las que ya tienen reservas
delete from public.clases
where inicio > now() and tipo in ('reformer','fuerza') and ocupados = 0 and en_espera = 0;
update public.clases set cancelada = true
where inicio > now() and tipo in ('reformer','fuerza');

select public.generar_clases(14);
