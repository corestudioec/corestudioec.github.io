#!/usr/bin/env node
// Herramienta para editar las páginas empaquetadas ("Bundled Page") sin romperlas.
// Uso (desde la raíz del repo):
//   node _proyecto/herramientas/paginas.mjs extraer panel.html     -> _proyecto/trabajo/panel.template.html
//   node _proyecto/herramientas/paginas.mjs empaquetar panel.html  -> vuelve a meter el template en panel.html
//   node _proyecto/herramientas/paginas.mjs validar               -> valida las 4 páginas (o pasa una)
//   node _proyecto/herramientas/paginas.mjs probar                -> extraer+empaquetar sin cambios debe dar el mismo archivo
import fs from 'node:fs';
import path from 'node:path';

const PAGINAS = ['index.html', 'estrellas.html', 'beneficios.html', 'panel.html'];
const TRABAJO = '_proyecto/trabajo';
const TAG = '<script type="__bundler/template">';

function partes(html) {
  const i = html.indexOf(TAG);
  if (i < 0) throw new Error('No encuentro <script type="__bundler/template">');
  const s = i + TAG.length;
  const e = html.indexOf('</script>', s);
  const raw = html.slice(s, e);
  const lead = raw.match(/^\s*/)[0], trail = raw.match(/\s*$/)[0];
  return { antes: html.slice(0, s), raw, lead, trail, despues: html.slice(e) };
}
const codificar = t => JSON.stringify(t).replace(/<\//g, '<\\u002F').replace(/\u2028/g, '\\u2028').replace(/\u2029/g, '\\u2029');
const tplPath = f => path.join(TRABAJO, f.replace(/\.html$/, '.template.html'));

function extraer(f) {
  const p = partes(fs.readFileSync(f, 'utf8'));
  fs.mkdirSync(TRABAJO, { recursive: true });
  fs.writeFileSync(tplPath(f), JSON.parse(p.raw));
  console.log('Extraído:', tplPath(f));
}
function empaquetar(f) {
  const html = fs.readFileSync(f, 'utf8');
  const p = partes(html);
  const t = fs.readFileSync(tplPath(f), 'utf8');
  const nuevo = p.antes + p.lead + codificar(t) + p.trail + p.despues;
  validarTexto(f, nuevo);
  fs.writeFileSync(f, nuevo);
  console.log('Empaquetado y válido:', f);
}
function validarTexto(f, html) {
  const err = [];
  const get = type => { const tg = '<script type="__bundler/' + type + '">'; const i = html.indexOf(tg); if (i < 0) return null; const s = i + tg.length; return html.slice(s, html.indexOf('</script>', s)); };
  let man, t;
  try { man = JSON.parse(get('manifest')); } catch (e) { err.push('manifest no es JSON válido'); }
  try { t = JSON.parse(get('template')); } catch (e) { err.push('template no es JSON válido: ' + e.message); }
  if (t) {
    if (!t.includes('<x-dc>') || !t.includes('</x-dc>')) err.push('falta <x-dc> o </x-dc>');
    const m = t.match(/<script type="text\/x-dc"[^>]*>([\s\S]*?)<\/script>/);
    if (!m) err.push('falta el bloque de lógica (script text/x-dc)');
    else {
      try { new Function('DCLogic', 'React', m[1] + '\n;return Component;'); }
      catch (e) { err.push('error de sintaxis en la lógica: ' + e.message); }
      if (!/class Component extends DCLogic/.test(m[1])) err.push('la lógica debe definir class Component extends DCLogic');
    }
    if (man) {
      let ext = []; try { ext = JSON.parse(get('ext_resources') || '[]').map(x => x.uuid); } catch (e) {}
      const uuids = [...new Set(t.match(/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}/g) || [])];
      // los uuid 00000000-… son datos de ejemplo del modo demo, no recursos
      const faltan = uuids.filter(u => !u.startsWith('00000000-') && !man[u] && !ext.includes(u));
      if (faltan.length) err.push('recursos que no existen en el manifest: ' + faltan.join(', '));
    }
  }
  if (!html.trimEnd().endsWith('</html>')) err.push('el archivo no termina en </html>');
  if (err.length) throw new Error(f + ':\n - ' + err.join('\n - '));
}
function validar(f) { validarTexto(f, fs.readFileSync(f, 'utf8')); console.log('OK', f); }
function probar(f) {
  const html = fs.readFileSync(f, 'utf8'); const p = partes(html);
  const igual = p.antes + p.lead + codificar(JSON.parse(p.raw)) + p.trail + p.despues === html;
  console.log(igual ? 'OK ida y vuelta idéntica' : 'DIFERENTE (no uses empaquetar en este archivo)', f);
  if (!igual) process.exitCode = 1;
}

const [cmd, arg] = process.argv.slice(2);
const lista = arg ? [arg] : PAGINAS;
try {
  if (cmd === 'extraer') lista.forEach(extraer);
  else if (cmd === 'empaquetar') lista.forEach(empaquetar);
  else if (cmd === 'validar') lista.forEach(validar);
  else if (cmd === 'probar') lista.forEach(probar);
  else console.log('Comandos: extraer | empaquetar | validar | probar  [pagina.html]');
} catch (e) { console.error('ERROR', e.message); process.exit(1); }
