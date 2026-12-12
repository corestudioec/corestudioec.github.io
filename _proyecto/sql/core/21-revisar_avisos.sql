-- ═══════════════════════════════════════════════════════════════
-- CORE STUDIO · Revisar por qué no llegan los recordatorios
-- Solo LEE datos, no cambia nada. Pegar todo > Run.
-- Copia el resultado (la tabla de abajo) y pásamelo.
-- ═══════════════════════════════════════════════════════════════

select '1 · Tareas automáticas' as revision,
       coalesce((select string_agg(jobname || ' (' || schedule || ', ' || case when active then 'activa' else 'APAGADA' end || ')', ' | ')
                 from cron.job where jobname like 'push-%'), 'NO HAY TAREAS') as resultado
union all
select '2 · Últimas ejecuciones',
       coalesce((select string_agg(to_char(start_time at time zone 'America/Guayaquil', 'DD/MM HH24:MI') || ' ' || status
                                   || coalesce(' ' || left(return_message, 60), ''), ' | ' order by start_time desc)
                 from (select d.* from cron.job_run_details d join cron.job j on j.jobid = d.jobid
                       where j.jobname like 'push-%' order by d.start_time desc limit 5) z), 'NUNCA SE HA EJECUTADO')
union all
select '3 · Respuesta de la función push',
       coalesce((select string_agg(coalesce(status_code::text, 'sin código') || ' ' || coalesce(left(content, 80), '') || coalesce(' ' || error_msg, ''), ' | ' order by created desc)
                 from (select * from net._http_response order by created desc limit 5) z), 'SIN RESPUESTAS GUARDADAS')
union all
select '4 · Celulares con avisos activados', (select count(*)::text || ' celulares de ' || count(distinct tarjeta_id)::text || ' alumnas' from cs_push)
union all
select '5 · Alumnas con reserva mañana', (select count(distinct rv.tarjeta_id)::text from reservas rv join clases c on c.id = rv.clase_id
   where rv.estado = 'confirmada' and not c.cancelada and (c.inicio at time zone 'America/Guayaquil')::date = cs_hoy_ec() + 1)
union all
select '6 · De esas, cuántas recibirían aviso', (select json_array_length(cs_push_lote('manana'))::text);
