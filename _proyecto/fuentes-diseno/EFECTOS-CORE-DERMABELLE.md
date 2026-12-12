# EFECTOS · Core Studio + Dermabelle
Estos son los efectos que usan hoy las páginas, listos para reutilizarlos. Todos animan solo `transform`, `opacity` o `background-position` para que no se congelen en celular. Además, todos se desactivan con `prefers-reduced-motion`.

---

## A. DERMABELLE (estilo dorado premium)
Paleta: crema #F7F1EA · rosado #F4E4DE · tarjeta #FFFCF8 · café #3B2A22 · dorados #7A5A30 #8A6A3F #B8925A #C9A46A #D9B77E #E4C9A0 #F3E2C3 #FFF3DC
Fuentes: Cormorant Garamond (títulos, con la palabra clave en itálica dorada) + DM Sans (texto).

### Keyframes (van en un `<style>` global)
```css
@keyframes dbGold{to{background-position:200% 0}}
@keyframes dbSheen{0%{transform:translateX(-120%) skewX(-18deg)}55%,100%{transform:translateX(220%) skewX(-18deg)}}
@keyframes dbTwinkle{0%,100%{opacity:.15;transform:scale(.6) rotate(0)}50%{opacity:1;transform:scale(1.1) rotate(45deg)}}
@keyframes dbMarquee{to{transform:translateX(-50%)}}
@keyframes dbPulse{0%{transform:scale(1);opacity:.9}100%{transform:scale(1.55);opacity:0}}
@keyframes dbFloat{0%,100%{transform:translateY(0)}50%{transform:translateY(-10px)}}
@keyframes dbSpin{to{transform:rotate(360deg)}}
@keyframes dbBreath{0%,100%{opacity:.55}50%{opacity:1}}
@media (prefers-reduced-motion:reduce){*{animation:none!important;transition:none!important}}
::selection{background:#E4C9A0}
```

### 1. Texto dorado animado (8s)
Se usa en las palabras en itálica de los títulos, en los números grandes y en el logo del footer.
```css
background:linear-gradient(100deg,#7A5A30 0%,#B8925A 25%,#D9B77E 50%,#B8925A 75%,#7A5A30 100%);
background-size:200% 100%;-webkit-background-clip:text;background-clip:text;color:transparent;
animation:dbGold 8s linear infinite;
```
Sobre fondo oscuro se cambia el degradado por la versión clara: `#C9A46A,#F3E2C3,#E4C9A0,#FFF3DC,#C9A46A`.

### 2. Barrido de brillo (4s–7s según el elemento)
Es un `<span aria-hidden>` dentro de un contenedor con `position:relative;overflow:hidden`. Se usa en botones, tarjetas oscuras y la tarjeta de fidelidad.
```css
position:absolute;top:0;bottom:0;left:0;width:30%;pointer-events:none;
background:linear-gradient(90deg,transparent,rgba(243,226,195,.16),transparent);
animation:dbSheen 6.5s ease-in-out infinite;
```
En la tarjeta de fidelidad el barrido llega hasta `translateX(320%)` porque la tarjeta es más ancha.

### 3. Destellos ✦
Son estrellitas alrededor de la foto principal. Cada una lleva un ritmo distinto:
```css
color:#C9A46A;font-size:16–20px;position:absolute;
animation:dbTwinkle 3.2s ease-in-out infinite;          /* 1 */
animation:dbTwinkle 2.6s ease-in-out .8s infinite;      /* 2 */
animation:dbTwinkle 3.8s ease-in-out 1.6s infinite;     /* 3 */
```

### 4. Borde dorado degradado (insignias y marcos)
```css
border:1px solid transparent;
background:linear-gradient(#3B2A22,#3B2A22) padding-box,
           linear-gradient(120deg,#F3E2C3,#8A6A3F 40%,#E4C9A0 60%,#8A6A3F) border-box;
```

### 5. Halo dorado de fondo
```css
/* sección oscura */ background:radial-gradient(ellipse 70% 60% at 100% 0%,rgba(228,201,160,.22),transparent 70%),#3B2A22;
/* sección clara  */ background:radial-gradient(ellipse 60% 70% at 0% 0%,rgba(228,201,160,.35),transparent 70%),#F4E4DE;
```

### 6. Separador ornamental
```html
<div style="display:flex;align-items:center;gap:14px;max-width:420px;margin:0 auto">
  <span style="flex:1;height:1px;background:linear-gradient(90deg,transparent,#B8925A)"></span>
  <span aria-hidden="true" style="color:#B8925A">✦</span>
  <span style="flex:1;height:1px;background:linear-gradient(270deg,transparent,#B8925A)"></span>
</div>
```

### 7. Cinta infinita (marquee, 38s)
Es una franja café #3B2A22 con bordes `rgba(228,201,160,.4)` arriba y abajo. Lleva frases en Cormorant separadas por ✦. El contenido va duplicado para que el bucle sea continuo.
```css
display:flex;width:max-content;animation:dbMarquee 38s linear infinite;
```

### 8. Flotación (6s)
Se aplica a la foto principal o a una insignia flotante: `animation:dbFloat 6s ease-in-out infinite;`

### 9. Pulso (2.4s–2.8s)
Es un anillo detrás del botón de WhatsApp o de un punto "disponible":
```css
position:absolute;inset:0;border-radius:50%;border:1px solid #C9A46A;animation:dbPulse 2.8s ease-out infinite;
```
En la tarjeta de fidelidad el anillo crece hasta `scale(1.35)`, más discreto.

### 10. Giro lento (90s)
Se usa en un sello o anillo decorativo con texto en círculo: `animation:dbSpin 90s linear infinite;`

### 11. Respiración
Es una opacidad que sube y baja en el punto de estado de la tarjeta: `animation:dbBreath 3s ease-in-out infinite;`

### 12. Aparición al hacer scroll (Dermabelle)
Los elementos llevan `data-reveal="0..6"`, que es el orden de entrada. Cada número suma unos 90ms de retraso para que entren en cascada.
```js
if ('IntersectionObserver' in window && !matchMedia('(prefers-reduced-motion: reduce)').matches) {
  const io = new IntersectionObserver(es => es.forEach(e => {
    if (!e.isIntersecting) return; e.target.__rv.play(); io.unobserve(e.target);
  }), { threshold: 0.12, rootMargin: '0px 0px -40px 0px' });
  document.querySelectorAll('[data-reveal]').forEach(el => {
    const d = Math.min(+el.dataset.reveal || 0, 6);
    el.__rv = el.animate([{opacity:0,transform:'translateY(24px)'},{opacity:1,transform:'none'}],
      {duration:900, delay:d*90, easing:'cubic-bezier(.2,.7,.2,1)', fill:'both'});
    el.__rv.pause(); io.observe(el);
  });
}
```

### 13. Botones y detalles
- **Principal:** píldora café #3B2A22 con texto crema, `border-radius:999px;padding:18px 32px`, y el barrido de brillo por dentro.
- **Secundario:** `border:1px solid #B8925A` sobre fondo transparente, con hover `#F4E4DE`.
- **Foco:** `outline:2px solid #A98553;outline-offset:2px`.
- **Tarjetas flotantes:** `backdrop-filter:blur(10px)`, solo en tarjetas pequeñas.
- **Entre pasos del formulario:** `window.scrollTo({top, behavior:'smooth'})` para bajar solo al siguiente paso.

---

## B. CORE STUDIO (estilo editorial, sobrio)
Paleta: Stalactite #F3F2F2 (fondo) · Snowy Peaks #E5E1D6 (superficies) · Elm #A69E85 (acentos) · texto #2F2D27 · acento oscuro #7D765F
Fuentes: Bodoni Moda en itálica (títulos grandes, provisional hasta tener la oficial Balkind) + Jost (texto).

### 1. Aparición editorial al hacer scroll
Es más lenta y amplia que la de Dermabelle: sube 34px en 1s. Los contenedores con `data-stagger` escalonan a sus hijos `data-reveal`, que llevan su retraso en `data-d` (ms).
```js
const ease='cubic-bezier(.2,.7,.2,1)';
const io=new IntersectionObserver(ents=>ents.forEach(en=>{
  if(!en.isIntersecting) return; const el=en.target; io.unobserve(el);
  const a=el.animate([{opacity:0,transform:'translateY(34px)'},{opacity:1,transform:'none'}],
    {duration:1000, delay:+(el.dataset.d||0), easing:ease, fill:'both'});
  a.onfinish=()=>{el.style.opacity=''; a.cancel();};
}),{threshold:0.12, rootMargin:'0px 0px -6% 0px'});
document.querySelectorAll('[data-stagger]').forEach(p=>{
  p.querySelectorAll('[data-reveal]').forEach((el,i)=>{el.dataset.d=i*120; el.style.opacity=0; io.observe(el);});
});
```

### 2. Entrada del hero
Las líneas del título entran una tras otra con desenfoque:
```js
line.animate([{opacity:0,transform:'translateY(26px)',filter:'blur(6px)'},{opacity:1,transform:'none',filter:'blur(0)'}],
  {duration:1200, delay:150+i*160, easing:'cubic-bezier(.2,.7,.2,1)', fill:'backwards'});
```

### 3. Parallax del hero al bajar
Mientras se hace scroll, el hero baja más lento y se desvanece. Va optimizado con requestAnimationFrame y un listener pasivo:
```js
let tick=false;
addEventListener('scroll',()=>{ if(tick) return; tick=true; requestAnimationFrame(()=>{ tick=false;
  const y=Math.min(scrollY,700); hero.style.transform='translateY('+(y*.22)+'px)'; hero.style.opacity=String(Math.max(0,1-y/620));
});},{passive:true});
```

### 4. Zoom lento de fotos al pasar el cursor
Solo se activa en escritorio; en celular está desactivado.
```css
[data-card] img,[data-zoom] img{transition:transform 1.4s cubic-bezier(.2,.7,.2,1)}
@media (hover:hover){[data-card]:hover img,[data-zoom]:hover img{transform:scale(1.06)}}
@media (hover:none){[data-card]:hover{transform:none!important;box-shadow:none!important}}
```

### 5. Cinta superior de clases (marquee, 40s)
Es una franja #E5E1D6 de 40px de alto con la próxima clase y un botón "Reservar" en píldora con borde #2F2D27. Se repite 12 veces para que no se vea el corte.
```css
@keyframes cs-marquee{from{transform:translateX(0)}to{transform:translateX(-50%)}}
display:flex;width:max-content;animation:cs-marquee 40s linear infinite;
box-shadow:0 10px 24px -6px rgba(229,225,214,.95);   /* se funde con el contenido de abajo */
```

### 6. Header que cambia al hacer scroll
`position:sticky;top:0`. Al bajar, el fondo y el borde pasan de transparentes a sólidos con `transition:background .3s`.

### 7. Tarjetas grandes de la landing
Son 4 tarjetas con foto, título en Bodoni itálica y botón circular con flecha.
- **Escritorio:** van en una fila de 4 con proporción 7/5.
- **Celular:** van en cuadrícula 2×2 con proporción 1/1.
- **Tamaños:** usan `clamp()` para radio, padding, título y botón.

### 8. Paneles (Core y Dermabelle)
- **Sin animaciones decorativas:** van enfocados en la velocidad.
- **Vibración:** `navigator.vibrate` da una respuesta táctil al sumar o anular estrellas y sellos.
- **Scroll suave:** `scrollTo` lleva a los resultados.

---

## Reglas para que nada se congele
1. Anima solo transform, opacity y background-position. Nunca width, top, height ni box-shadow.
2. Pon máximo 3 o 4 animaciones infinitas visibles a la vez.
3. Usa `backdrop-filter` y `filter:blur` solo en elementos pequeños o por un momento.
4. Escucha el scroll con `{passive:true}` y actualiza dentro de `requestAnimationFrame`.
5. Respeta `prefers-reduced-motion`, tanto en el CSS como en el JS.
6. Marca los elementos decorativos (✦, brillos) con `aria-hidden="true"` y `pointer-events:none`.
