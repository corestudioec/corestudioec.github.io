// Core Studio · función "push" · envía los avisos de la Core Card
// Supabase > Edge Functions > Deploy a new function > Via Editor > nombre: push > pegar todo > Deploy
// Luego en Details de la función: desactivar "Verify JWT" (Enforce JWT verification) y guardar.
import webpush from "npm:web-push@3.6.7";
import { createClient } from "npm:@supabase/supabase-js@2";

const CLAVE = "<<CLAVE_PUSH · ver _proyecto/negocio/SECRETOS.md>>";
const VAPID_PUBLIC = "BN2G6y_uNi0f39VEploSOT5OecOtJOQNKp5wf42f2kd6-dAA2J68uSch6fAc7ERiEsWvDv50gpGoN8rGFUBYr_0";
const VAPID_PRIVATE = "<<VAPID_PRIVADA · ver _proyecto/negocio/SECRETOS.md>>";
const BASE = "https://corestudioec.github.io/";

webpush.setVapidDetails("mailto:hola@corestudio.ec", VAPID_PUBLIC, VAPID_PRIVATE);
const sb = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);

Deno.serve(async (req) => {
  if (req.headers.get("x-clave") !== CLAVE) return new Response("No autorizado", { status: 401 });
  const { tipo } = await req.json().catch(() => ({}));
  const { data, error } = await sb.rpc("cs_push_lote", { p_tipo: tipo });
  if (error) return new Response(error.message, { status: 500 });
  const muertos: string[] = [];
  let enviados = 0;
  await Promise.all((data || []).map(async (x: any) => {
    try {
      await webpush.sendNotification(
        { endpoint: x.endpoint, keys: { p256dh: x.p256dh, auth: x.auth } },
        JSON.stringify({ title: x.title, body: x.body, url: BASE + x.url }),
        { TTL: 6 * 3600 },
      );
      enviados++;
    } catch (e: any) {
      if (e && (e.statusCode === 404 || e.statusCode === 410)) muertos.push(x.endpoint);
    }
  }));
  if (muertos.length) await sb.rpc("cs_push_borrar", { p_endpoints: muertos });
  return Response.json({ enviados, borrados: muertos.length });
});
