# Avisos en la Core Card · pasos (una sola vez)

## 1. Crear la función que envía los avisos
1. Supabase > **Edge Functions** > **Deploy a new function** > **Via Editor**.
2. Nombre: `push`.
3. Borra lo que trae y pega todo `supabase/functions/push/index.ts`. **Deploy**.
4. Entra a la función > **Details** > desactiva **Verify JWT / Enforce JWT verification** > **Save**.
   (La protege una clave propia, no hace falta el JWT.)

## 2. Correr el SQL
SQL Editor > New query > pega `supabase/18_notificaciones.sql` > **Run**.

## 3. Subir a GitHub (repo corestudioec.github.io)
- `sw.js` (en la raíz, junto a estrellas.html). Ya está copiado en `core-subir/`.
- `estrellas.html` exportado de nuevo.

## 4. Probar
1. En el iPhone: abre la Core Card desde el ícono de inicio (no desde Safari).
2. Baja hasta **Avisos** > **Activar avisos** > Permitir.
3. Reserva una clase de mañana y en SQL Editor corre:
```sql
select net.http_post(url := 'https://jukpaqtriemqvxormrgb.supabase.co/functions/v1/Push',
  headers := '{"Content-Type":"application/json","x-clave":"<<CLAVE_PUSH · ver _proyecto/negocio/SECRETOS.md>>"}'::jsonb,
  body := '{"tipo":"manana"}'::jsonb);
```
Debe llegarte "Mañana entrenas…". (Con `"semana"` en vez de `"manana"` les llega a TODAS las que activaron avisos.)

## Horarios automáticos (Ecuador)
- Todos los días 20:00: recordatorio a quien tiene clase al día siguiente.
- Sábado 08:10: "Ya están los cupos de la semana".

No subas `supabase/` a GitHub: tiene las claves de envío.
