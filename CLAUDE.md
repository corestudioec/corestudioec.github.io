# CLAUDE.md · Core Studio

Léelo completo antes de tocar cualquier cosa. Traspaso hecho el 12-dic-2026 desde el proyecto de diseño original.

## 0. Cómo hablarme
- No soy programador. Háblame en español, simple y corto, sin jerga. Si usas un término técnico, explícalo en una frase.
- Antes de cambiar algo, dime en 1–3 líneas qué vas a hacer y qué archivo tocas.
- Después, dime qué cambió y cómo lo compruebo yo (qué página abrir, qué botón tocar).
- Si algo es riesgoso (datos, claves, base de datos), pregúntame primero.

## 1. El negocio y para quién trabajo
- **Core Studio** es un estudio de entrenamiento femenino en Ecuador (Instagram y TikTok @corestudio.ec). Ofrece Pilates (reformer) y Gym en dos sedes: **Matrix Pro** y **Matrix Evolution**.
- Yo hago y mantengo su web y sus apps. Las páginas llevan el crédito «33r» en el pie (enlace a 33rec.github.io). El cliente es el dueño de Core Studio: él usa el Panel como admin («Core Master»).
- Público: alumnas (mujeres) que reservan clases, juntan estrellas y ven sus rutinas; y el equipo (admin, recepción, coaches).

## 2. Qué es el sitio y dónde está
- Publicado en **GitHub Pages**: https://corestudioec.github.io/ (repo `corestudioec.github.io`, rama `main`).
- Páginas:
  - `index.html`: landing pública (método, membresías, horarios, comunidad, renovación, estrellas). Las reservas de primera clase y la contratación se mandan por WhatsApp.
  - `estrellas.html`: **Core Card** de la alumna (entra con código + últimos 4 del celular): QR, estrellas, reservar/cancelar/cambiar clase por sede y modalidad, horario fijo, rutinas, MY CORE (perfil y fotos privadas), avisos push. Se instala como app.
  - `beneficios.html`: niveles y catálogo de beneficios/merch.
  - `panel.html`: **Core Panel** del equipo (login con correo). Admin ve todo; recepción y coach ven menos.
- **Stack**: HTML estático (sin build, sin npm), React 18 dentro de cada página, Supabase (base de datos Postgres + funciones RPC + Storage + Auth + Edge Function `push` + pg_cron). Zona horaria: America/Guayaquil.
- Supabase: `https://jukpaqtriemqvxormrgb.supabase.co`. Lo comparte con **Dermabelle** (otro negocio, tablas `db_…`). Core usa tablas sin prefijo y funciones `cs_…`.

## 3. Reglas que no se rompen
1. **Claves**: nunca escribas en el repo la service_role key, la clave `x-clave` de la función push, la VAPID privada ni contraseñas. Están en `_proyecto/negocio/SECRETOS.md` (no se sube). La clave **anon** sí va dentro de las páginas: es pública por diseño.
2. **No borrar datos**: nunca `delete`, `drop`, `truncate` ni `update` masivo sobre tablas con datos de alumnas (tarjetas, movimientos, reservas, rutinas, fotos, notas, staff). Nunca borres archivos de Storage. Si algo lo requiere, pregúntame y propón primero un respaldo.
3. **SQL ya aplicados (01–29) no se vuelven a correr.** Varios borran o regeneran horarios (08, 11, 12, 23, 29) y crearían datos duplicados o borrarían clases. Un cambio nuevo va en un archivo nuevo: `_proyecto/sql/core/30-descripcion.sql`, y lo corro yo en Supabase › SQL Editor cuando tú me lo digas.
4. **Tú no corres SQL ni tocas Supabase.** Escribes el archivo y me dices exactamente qué pegar. Para revisar datos, solo consultas de lectura (`select`).
5. **Service worker** (`sw.js`): solo maneja los avisos push; no guarda caché. No lo renombres, no lo muevas de la raíz y no le agregues caché de archivos (rompería las suscripciones o dejaría páginas viejas pegadas). Si cambias íconos, sube el `?v=2` a `?v=3` en los `.webmanifest`.
6. **No cambies nombres ni rutas** de `index.html`, `estrellas.html`, `beneficios.html`, `panel.html`, `core/img/…`, íconos ni manifests: hay QR impresos, accesos directos instalados y avisos que apuntan a ellos.
7. **Nunca publiques a `main` sin que yo diga «publica».**
8. No toques nada de Dermabelle (tablas `db_…`, carpeta `_proyecto/otros-proyectos/dermabelle/`) salvo que lo pida.
9. No subas `_proyecto/negocio/` (ya está en `.gitignore`).

## 4. Cómo se publica y se aprueba un cambio
- Todo cambio va en una **rama nueva** (`cambio/descripcion-corta`), nunca directo en `main`.
- Me muestras qué cambió y cómo probarlo. Yo reviso.
- Solo cuando escribo **«publica»**: unes la rama a `main` y haces push. GitHub Pages tarda 1–3 minutos; para ver el cambio en el celular, recarga o cierra y abre la app.
- Si algo sale mal después de publicar: revierte el commit en `main` (git revert) y avísame. No reescribas historia.

## 5. Árbol de archivos
```
/ (raíz = lo que se publica en GitHub Pages)
├── index.html              Landing pública (página empaquetada)
├── estrellas.html          Core Card de la alumna (página empaquetada)
├── beneficios.html         Niveles y beneficios/merch (página empaquetada)
├── panel.html              Core Panel del equipo (página empaquetada)
├── sw.js                   Service worker: solo avisos push de la Core Card
├── .nojekyll               Hace que GitHub Pages sirva todo tal cual. No borrar.
├── corecard-*.png, corecard.webmanifest     Ícono y datos de la app Core Card
├── corepanel-*.png, corepanel.webmanifest   Ícono y datos de la app Core Panel
├── core/img/*.png          Imágenes de marca (neón, reformer, etc.)
├── core/img/fotos/*.jpg    Fotos que la landing carga en vivo (puente, aniv-1, aniv-3, coach-ella, selfie, duo, clase-grupo, aro-detalle…)
├── core/logo/*.png         Logos: core / iso / wordmark en blanco, color y negro
├── CLAUDE.md               Este archivo
├── .gitignore
└── _proyecto/              Referencia, no es parte del sitio
    ├── sql/core/01-…29-    SQL de Core en orden (claves tapadas)
    │   ├── funcion-push/index.ts   Código de la Edge Function «push» (claves tapadas)
    │   └── PASOS-AVISOS.md         Cómo se instalaron los avisos
    ├── herramientas/paginas.mjs    Extraer / empaquetar / validar páginas empaquetadas
    ├── fuentes-diseno/     Archivos de diseño originales (.dc.html + support.js) y EFECTOS-CORE-DERMABELLE.md
    ├── logos-originales/   Logos como los entregó el cliente
    ├── historial/          CONTEXTO-CLAUDE de sept-2026 (desactualizado)
    └── otros-proyectos/dermabelle/  Otro negocio, otro repo (ver su LEEME)

Fuera del repo (solo en la computadora del dueño, carpeta «solo-mi-computadora»): negocio/ (SECRETOS.md, originales con claves, capturas del chat), fotos-originales/ en alta y una copia vieja del repo. Si necesitas una clave o una foto en alta, pídemela.
```

## 6. Cómo editar cada tipo de archivo
### Páginas empaquetadas («Bundled Page»): index, estrellas, beneficios, panel
Cada una es un solo HTML grande que se desempaqueta en el navegador. Por dentro tiene:
- Un script de arranque (no tocar).
- `<script type="__bundler/manifest">`: JSON con fuentes, librerías (React, Supabase, jsQR, QR, heic2any) e imágenes en base64, cada una con un uuid. No tocar.
- `<script type="__bundler/ext_resources">` y `page_order`: no tocar.
- `<script type="__bundler/template">`: **la página real**, guardada como un string JSON (con `</` escrito como `<\u002F`). Aquí van todos los cambios.

Dentro del template (cuando lo extraes) hay un «Design Component»:
- `<helmet>…</helmet>`: título, metas, `@font-face`, `@keyframes`. Las fuentes y librerías apuntan a uuids del manifest: no cambies esos uuids.
- `<x-dc>…</x-dc>`: el HTML de la pantalla. **Estilos solo en línea** (`style="…"`, `style-hover="…"`). Huecos `{{ nombre }}` = solo rutas con puntos (`{{ alumna.nombre }}`), nunca expresiones (`{{ a + b }}` falla en silencio). Bucles `<sc-for list="{{ x }}" as="item">`, condicionales `<sc-if value="{{ x }}">`.
- `<script type="text/x-dc" data-dc-script data-props="…">class Component extends DCLogic { … renderVals() { return {…} } }</script>`: la lógica. Todo cálculo va en `renderVals()` y se expone por nombre al HTML. JavaScript clásico, sin import/export.

**Procedimiento obligatorio** (Node 18+, desde la raíz):
```
node _proyecto/herramientas/paginas.mjs probar                 # debe decir OK en las 4
node _proyecto/herramientas/paginas.mjs extraer panel.html     # crea _proyecto/trabajo/panel.template.html
# editar _proyecto/trabajo/panel.template.html
node _proyecto/herramientas/paginas.mjs empaquetar panel.html  # lo vuelve a meter y valida
node _proyecto/herramientas/paginas.mjs validar                # valida las 4
```
`validar` revisa: JSON del manifest y del template, `<x-dc>` presente, que la lógica no tenga errores de sintaxis, que todos los uuids existan y que el archivo termine en `</html>`. Si falla, no publiques.
Para ver la página: `python3 -m http.server 8000` en la raíz y abrir `http://localhost:8000/panel.html` (con file:// no se conecta bien). La consola del navegador no debe mostrar errores rojos `[bundle]`.

Cambios de texto pequeños: también se pueden hacer con buscar/reemplazar directo en el HTML grande, pero solo si el texto aparece una vez y no tiene comillas, `<` ni saltos de línea. Ante la duda, usa la herramienta.

Imágenes nuevas: guárdalas en `core/img/` (jpg ≤ 300 KB) y referencia la ruta relativa (`core/img/fotos/x.jpg`). No las metas en el manifest.

### Archivos en `_proyecto/fuentes-diseno/*.dc.html`
Son la versión de diseño de las mismas pantallas (12-dic-2026). Son idénticas al template publicado salvo que cargan fuentes y librerías desde internet. Sirven de referencia; **la verdad es el HTML publicado**. No hace falta mantenerlas sincronizadas.

### `sw.js`, `.webmanifest`
Texto plano. Cambios mínimos y solo si lo pido (ver regla 5).

### SQL
Nuevo archivo numerado, idempotente si se puede (`create or replace`, `if not exists`), funciones con `security definer set search_path = public`, validando rol (`cs_es_staff()`, `cs_es_admin()`, `cs_rol()`), y `grant execute … to authenticated` (o `anon` si lo usa la Core Card). Nunca `drop table`.

## 7. Base de datos (Core)
**Orden aplicado**: 01-schema → 02 coach → 03 recordatorios → 04 rutinas → 05 alumnas → 06 vincular → 07 reservar con tarjeta → 08 horario real → 09 MY CORE → 10 MY CORE alumna → 11 sedes → 12 semana → 13 check-in → 14 rutina PDF → 15 master → 16 horario fijo → 17 cancelar sin descuento → 18 notificaciones (requiere función push) → 19 ajustes → 20 cambios del día → 21 revisar avisos (solo lectura) → 22 fotos solo admin → 23 gimnasio y mover → 24 liberar otra clase → 25 editar nombre → 26 clase de prueba → 27 una clase por día → 28 rutinas generales → **29 horarios editables (último, vigente)**. Todos aplicados. El siguiente es el 30.

**Tablas**: staff (rol admin/recepcion/coach, `master`), niveles, actividades, tarjetas (alumnas: código, token, teléfono, plan, clases_restantes, objetivo, lesiones, foto_perfil, nacimiento, sede, plan_vence, horario_fijo, archivada), movimientos (estrellas), plantilla_horario (horario semanal por sede, tipo, nombre, cupos, coach), clases (con sede y nombre), reservas (confirmada/espera/cancelada/asistio/falta, fijo, actualizado), retos, reto_envios, merch, notas, plantillas, rutinas, rutina_mensajes, fotos_progreso, horario_fijo, cs_push, cs_config.
**Storage**: `retos` (público), `mycore` (privado: perfil y progreso), `rutinas` (público, PDF ≤ 15 MB).
**Cron** (UTC): `abrir-semana` sáb 13:00 (= 08:00 Ecuador, genera 7 días); `push-manana` 01:00 (= 20:00, recordatorio de mañana); `push-semana` sáb 13:10.
**Versión vigente de cada función** = el último archivo que la define:
- 01: cs_hoy_ec, cs_tel, cs_nuevo_codigo, cs_es_staff, cs_es_admin, cs_total, cs_nivel, cs_json_tarjeta, cs_ping, cs_ficha, cs_hoy, cs_tarjeta, cs_acceder, cs_al_registrarse, recontar_clase, reservar, cs_subir_reto, cs_mi_cuenta, cs_catalogo
- 02: cs_registrar, cs_sumar, cs_rol, cs_clases_hoy, cs_progreso, cs_perfil, cs_nota, cs_borrar_nota
- 04: cs_anular, cs_es_ca, cs_lunes, cs_plantilla_borrar, cs_rutinas_alumna, cs_rutina_confirmar, cs_rutina_responder, cs_mis_rutinas, cs_rutina_comentar
- 06: cs_vincular · 07: cs_reservar_t
- 09: cs_es_duena, cs_mycore_guardar, cs_foto_perfil, cs_foto_progreso
- 10: cs_foto_progreso_borrar, cs_header_token, cs_mi_core_guardar, cs_mi_foto, cs_mi_foto_borrar
- 13: cs_checkin_previo
- 14: cs_json_rutinas, cs_plantillas, cs_plantilla_guardar, cs_rutina_asignar, cs_rutina_asignar_varias
- 15: cs_yo, cs_es_master, cs_crear_auth, cs_equipo, cs_equipo_guardar, cs_equipo_clave, cs_equipo_quitar
- 16: cs_clases_dia, cs_horario_huecos, cs_aplicar_horarios, cs_json_horario_pend, cs_horario_slots, cs_horario_alumna, cs_horario_guardar, cs_horario_avisos, cs_agregar_a_clase
- 17: cancelar, cs_agenda, cs_cancelar_t
- 18: cs_push_guardar, cs_push_quitar, cs_push_lote, cs_push_borrar
- 19: cs_buscar, cs_alumnas, cs_mi_core, cs_asis_dias, cs_config_asistencia, cs_alumna_archivar, cs_alumna_borrar
- 20: cs_reserva_actualizado, cs_cambios_hoy · 22: cs_mycore · 23: cs_quitar_interno · 24: cs_marcar_clase · 25: cs_alumna_nombre · 26: cs_plan_prueba, cs_tokens_prueba
- 27: cs_staff_quitar, cs_staff_mover, cs_una_por_dia · 28: cs_rutinas_generales
- 29: generar_clases, cs_subir_espera, cs_horarios_admin, cs_horario_slot_guardar, cs_horario_slot_borrar, cs_clase_editar, cs_clases_nombres
Si vas a modificar una función, parte de su versión vigente, no de una anterior.

## 8. Reglas del negocio vigentes
**Membresías (precio por mes, landing)** — Mensual / 3 meses / 6 meses / 12 meses:
- Método Core (Pilates y Gym + Personalización ilimitados): $120 / $99.90 / $94.50 / $90
- Fit Core (8 clases de pilates + Gym ilimitado): $110 / $85 / $80.75 / $76.50
- Essential Core (clases de pilates ilimitadas): $100 / $75 / $71.26 / $67.50
- Clase de prueba: plan de 1 sola clase, solo una vez y solo para quien nunca tomó clases.
- Contratar y reservar la primera clase se hace por WhatsApp **+593 96 166 2986**.
**Estrellas**: clase 1 (máx. 1 por día) · evento/aire libre 3 · trajo una amiga 5 · merch 1 por cada $5 · renovó a tiempo 3 · Reto Fit 1 (una foto por día) · rutina semanal cumplida 2. Recepción/coach pueden anular solo sus movimientos de los últimos 30 min; admin cualquiera. Las coaches solo marcan asistencia.
**Niveles**: Core desde 0 · Glow desde 30 (10% eventos pagos, 10% merch) · Icon desde 100 (20% eventos, 15% merch, prioridad en lanzamientos).
**Horarios y reservas**:
- Dos sedes (código `pro` = Matrix Pro, `revolution` = Matrix Evolution). Clases de 1 hora, 12 cupos por defecto.
- Lunes a viernes 06:00, 07:00, 08:00, 17:00, 18:00, 19:00 en ambas sedes. Martes Upper + Core, miércoles Cuádricep Glúteo Sculpt, jueves Upper + Core; lunes y viernes Gym (Gym Full Body) en todos esos horarios.
- Lunes y viernes además Pilates Full Body: Matrix Pro 06:00, 17:00, 19:00; Matrix Evolution 06:00, 19:00.
- El admin ahora edita horarios, cupos, nombres, modalidad (Pilates/Gym) y coach desde Panel › «Horarios y cupos»: **la base de datos manda**, esta lista es la foto al 12-dic-2026.
- Las clases se abren cada sábado 08:00 para los próximos 7 días; se reserva con máximo 7 días de anticipación.
- Una clase por día: si reserva otra el mismo día, la anterior se libera sola. Cancelar siempre devuelve la clase al plan. No se puede quitar ni cambiar a menos de 10 min de empezar.
- Lista de espera: al liberarse un cupo (o subir cupos) entra la primera en espera.
- Horario fijo: se reserva solo cada semana; si no hay cupo o clases, queda aviso en el Panel.
- Check-in con QR: «esta clase» es la que empieza en los próximos 45 min o está en curso; si asiste a otra hora ese día, se libera la otra.
- Rutinas: las de la sección Rutinas las ven todas (generales); además hay rutinas por alumna (texto, foto o PDF).
**Avisos push**: 20:00 recordatorio de la clase de mañana; sábado 08:10 «ya están los cupos de la semana».

## 9. Diseño
- Colores: fondo Stalactite **#F3F2F2** · superficies Snowy Peaks **#E5E1D6** · acento/estrellas Elm **#A69E85** · texto **#2F2D27** · acento oscuro **#7D765F** · bordes **#DCD8CC** · degradado de selección `#A69E85 → #CFC8B3 → #8A836D`.
- Tipografía: títulos **Bodoni Moda** en itálica (provisional; la oficial es **Balkind**, pendiente) + **Jost** (300–600) para texto.
- Componentes propios: cinta superior (marquee 40 s, «Tu primera clase es toda una experiencia» + píldora «Reservar»), header pegajoso que se vuelve sólido al bajar, tarjetas grandes con foto, título en Bodoni itálica y botón circular con flecha, selector de duración de membresía, tarjetas de plan con marco degradado, etiquetas píldora (p. ej. «CAMBIÓ» #E5E1D6 / «NO VA» #2F2D27), Core Card con QR.
- Movimiento: aparición al hacer scroll (sube 34 px en 1 s), entrada del hero con desenfoque, parallax suave, zoom lento de fotos solo en escritorio. Solo animar transform/opacity, respetar `prefers-reduced-motion`. Paneles sin animaciones decorativas. Detalle completo en `_proyecto/fuentes-diseno/EFECTOS-CORE-DERMABELLE.md` (parte B).
- El design system «Nocturne» que aparece en el proyecto de diseño **no** se usa en Core. No lo apliques.

## 10. Marca y tono
- Tutea, cálido y cercano, en femenino («alumnas», «socias», «bienvenida»). Frases cortas y claras.
- Palabras de la marca: Core Card, Core Panel, Método Core, estrellas, MY CORE, Reto Fit, comunidad, «tu primera clase es toda una experiencia», Matrix Pro, Matrix Evolution.
- Evita: «clientes» o «usuarios» para las alumnas, tono de gimnasio agresivo, mayúsculas gritadas en frases, emojis (la marca usa ★ como único símbolo).
- No mostrar nunca: fotos de progreso (solo admin y la propia alumna), lesiones/patologías y notas (solo coach y admin), teléfonos (solo admin y recepción), datos reales de alumnas en capturas, demos o textos públicos.

## 11. Pendientes y cosas desactualizadas o contradictorias
1. **Enlaces de la landing**: el menú y el pie de `index.html` apuntan a `Core%20Studio%20%C2%B7%20Beneficios.dc.html` y `…Mis%20estrellas.dc.html`, archivos que no están en el sitio. Probablemente dan error 404. Confirmar en vivo; el arreglo es cambiarlos a `beneficios.html` y `estrellas.html`. Igual en `estrellas.html`, el respaldo de «volver» es `Core Studio · Landing v3.dc.html`.
2. **Nombre de la sede 2**: las páginas dicen «Matrix Evolution»; el comentario del SQL 11 dice «Matrix Revolution» y el código interno es `revolution`. Confirmar con el cliente cuál es el nombre real (el código interno no se cambia).
3. **Essential Core 6 meses = $71.26**: los demás descuentos dan números redondos ($71.25 sería el 5%). Confirmar si es error.
4. La landing no tiene nombre bonito para el tipo `pilates` ni muestra el nombre editable de la clase en el mensaje de WhatsApp (sale «pilates» en minúscula).
5. Fuente oficial Balkind: pendiente. Logo oficial: ya está en `core/logo/`.
6. La función push se llama desde los cron como `/functions/v1/Push` (P mayúscula) pero los pasos dicen `push`. Si los avisos llegan, no tocar.
7. `_proyecto/historial/CONTEXTO-CLAUDE-2026-09-29.md` está desactualizado: dice 4 tarjetas en la landing (hoy son 3), SQL solo hasta 07, penalidad de 6 h al cancelar (se quitó en 17) y generar 14 días (hoy 7, los sábados).
8. Dermabelle: ya no existen sus archivos de diseño editables; solo los HTML publicados.
9. El repo de GitHub Pages es público: todo lo que subas (incluido `_proyecto/` y este archivo) se puede ver en internet. Por eso las claves están tapadas.
10. El panel en modo demo usa el número de ejemplo 593991234567: es dato falso, está bien.

## 12. Flujo de trabajo para cada cambio
1. Lee este archivo y entiende el pedido. Si hay dudas, pregúntame antes.
2. `git checkout main && git pull`, luego `git checkout -b cambio/descripcion`.
3. Dime en simple qué vas a cambiar y en qué archivo.
4. Si es una página empaquetada: `probar` → `extraer` → editar → `empaquetar` → `validar`.
5. Si toca la base de datos: crea `_proyecto/sql/core/30-….sql` y dime qué pegar en Supabase; no sigas hasta que yo confirme que corrió bien.
6. Prueba en local (`python3 -m http.server 8000`), revisa que no haya errores en la consola, en celular (ancho 390 px) y escritorio.
7. Commit con mensaje claro en español. Push de la rama.
8. Explícame qué cambió y cómo lo pruebo.
9. Solo cuando diga **«publica»**: merge a `main`, push, y me confirmas la URL para revisar en 1–3 minutos.
10. Si el cambio altera reglas, precios, horarios o SQL, actualiza este CLAUDE.md en el mismo commit.
