---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Registro independiente y primer ingreso
rol: Alumno (registro y primer ingreso)
archivo original: Consentimiento al crear cuenta v8.html
artifact: https://claude.ai/artifact/G6L8QwW4xDH2c8xYpLgbUj
diseño: Dirección B
estado: mockup aprobado
fecha: 2026-11-18
---

# Consentimiento al crear cuenta v8

Mockup aprobado, de dos pantallas (registro independiente y primer ingreso), del consentimiento de contacto al crear la cuenta (#949). Se marca solo la aceptación de avisos institucionales, obligatoria para continuar; novedades y promociones se activan sin casilla. El texto legal es provisional, pendiente de validación legal. Relacionado con [[Aceptación legal]].

Enlace al mockup: https://claude.ai/artifact/G6L8QwW4xDH2c8xYpLgbUj

## HTML del mockup

```html
<!doctype html><html><head><meta charset=utf8><meta name=viewport content="width=device-width,initial-scale=1,viewport-fit=cover"><style>:root{color-scheme:light;box-sizing:border-box;padding-top:env(safe-area-inset-top,0px);padding-bottom:env(safe-area-inset-bottom,0px)}html{scroll-padding-top:env(safe-area-inset-top,0px)}body{margin:0;padding:0;font:14px -apple-system,BlinkMacSystemFont,sans-serif;background:#fff;color:#000}img{max-width:100%}[hidden]:not([hidden=until-found i]){display:none!important}</style></head><body>
<title>Consentimiento de contacto</title>
<meta name="claude:viewport-fit-sides" content="cover">
<style>
/* Layout: barra de controles + dos pantallas (Registro / Primer ingreso) en un marco que alterna escritorio y móvil. Tokens = diseño b del repo. */
:root{
  --bg:oklch(97.3% 0.003 265);--surface:oklch(100% 0 0);--border:oklch(92.1% 0.009 265);
  --ink:oklch(23.3% 0.024 274);--ink-soft:oklch(44.8% 0.034 270);--ink-faint:oklch(51.5% 0.033 270);
  --accent:oklch(50.2% 0.092 226);--accent-soft:oklch(94.8% 0.018 218);--on-accent:oklch(100% 0 0);
  --warning-bg:oklch(95.8% 0.038 85);--warning-ink:oklch(45.4% 0.100 68);
  --neutral-bg:oklch(94.2% 0.007 261);--neutral-ink:oklch(43.3% 0.032 271);
  --frame:oklch(94% 0.006 265);
  --font:Inter,system-ui,-apple-system,"Segoe UI",sans-serif;
}
@media (prefers-color-scheme:dark){:root:not([data-theme="light"]){
  --bg:oklch(19.2% 0.015 272);--surface:oklch(23.2% 0.020 272);--border:oklch(32.6% 0.026 270);
  --ink:oklch(94.9% 0.008 271);--ink-soft:oklch(78.7% 0.023 272);--ink-faint:oklch(67.1% 0.029 272);
  --accent:oklch(76.9% 0.104 218);--accent-soft:oklch(30% 0.037 222);--on-accent:oklch(19.2% 0.015 272);
  --warning-bg:oklch(29.1% 0.041 85);--warning-ink:oklch(79.4% 0.134 81);
  --neutral-bg:oklch(28% 0.015 272);--neutral-ink:oklch(80% 0.02 272);--frame:oklch(16% 0.012 272);color-scheme:dark}}
:root[data-theme="dark"]{
  --bg:oklch(19.2% 0.015 272);--surface:oklch(23.2% 0.020 272);--border:oklch(32.6% 0.026 270);
  --ink:oklch(94.9% 0.008 271);--ink-soft:oklch(78.7% 0.023 272);--ink-faint:oklch(67.1% 0.029 272);
  --accent:oklch(76.9% 0.104 218);--accent-soft:oklch(30% 0.037 222);--on-accent:oklch(19.2% 0.015 272);
  --warning-bg:oklch(29.1% 0.041 85);--warning-ink:oklch(79.4% 0.134 81);
  --neutral-bg:oklch(28% 0.015 272);--neutral-ink:oklch(80% 0.02 272);--frame:oklch(16% 0.012 272);color-scheme:dark}
*{box-sizing:border-box}
body{background:var(--bg);color:var(--ink);font-family:var(--font);font-size:14px;line-height:1.5;
  padding-block:20px 40px;padding-left:max(16px,env(safe-area-inset-left,0px));padding-right:max(16px,env(safe-area-inset-right,0px))}
.wrap{max-width:1100px;margin:0 auto;display:flex;flex-direction:column;gap:16px}
h1{font-size:18px;margin:0}
.sub{color:var(--ink-soft);margin:2px 0 0;max-width:68ch}
.bar{display:flex;flex-wrap:wrap;gap:12px;align-items:center}
.seg{display:inline-flex;border:1px solid var(--border);border-radius:.5rem;background:var(--surface);padding:2px}
.seg button{font:inherit;color:var(--ink-soft);background:none;border:0;border-radius:.375rem;padding:6px 12px;min-height:36px;cursor:pointer}
.seg button[aria-pressed="true"]{background:var(--accent-soft);color:var(--accent);font-weight:600}
button:focus-visible,input:focus-visible{outline:2px solid var(--accent);outline-offset:2px}
.screens{display:grid;grid-template-columns:1fr 1fr;gap:16px}
.screens.mobile{grid-template-columns:repeat(2,minmax(0,390px));justify-content:center}
@media(max-width:860px){.screens,.screens.mobile{grid-template-columns:minmax(0,1fr)}}
.cap{font-size:12px;text-transform:uppercase;letter-spacing:.06em;color:var(--ink-faint);margin:0 0 8px;font-weight:600}
.frame{background:var(--frame);border:1px solid var(--border);border-radius:1rem;padding:20px;display:flex;justify-content:center;min-width:0}
.mobile .frame{padding:12px}
.card{background:var(--surface);border:1px solid var(--border);border-radius:.75rem;padding:20px;width:100%;max-width:440px;display:flex;flex-direction:column;gap:16px;min-width:0}
.card h2{font-size:18px;margin:0}
.card p{margin:0}
.muted{color:var(--ink-soft)}
.field{display:flex;flex-direction:column;gap:4px}
.field label{font-weight:600;font-size:13px}
.field input{font:inherit;color:var(--ink);background:var(--surface);border:1px solid var(--border);border-radius:.5rem;padding:9px 12px;min-height:44px}
.fs{border:0;padding:0;margin:0;display:flex;flex-direction:column;gap:0;min-width:0}
.sr{position:absolute;width:1px;height:1px;overflow:hidden;clip:rect(0 0 0 0);white-space:nowrap}
.fs legend{font-weight:600;font-size:13px;padding:0;margin-bottom:8px}
.matrix{border:1px solid var(--border);border-radius:.5rem;overflow:hidden}
.row{display:flex;gap:12px;align-items:flex-start;padding:12px;min-height:44px}
.row+.row{border-top:1px solid var(--border)}
.row:focus-within{outline:2px solid var(--accent);outline-offset:-2px}
.row input{width:22px;height:22px;margin:0;accent-color:var(--accent);flex:none}
.row .t{display:flex;flex-direction:column;min-width:0;flex:1}
.row .t b{font-weight:600}
.row .t span{color:var(--ink-soft);font-size:13px}
.row.off input{cursor:not-allowed}
.pill{display:inline-block;font-size:12px;border-radius:999px;padding:1px 8px;white-space:nowrap}
.pill.n{background:var(--neutral-bg);color:var(--neutral-ink)}
.pill.w{background:var(--neutral-bg);color:var(--neutral-ink)}
.pill.sf{background:var(--surface)}
.btn.g{border-color:transparent;background:none;color:var(--accent)}
.actions{gap:12px}
.req{font-size:13px;color:var(--ink-soft);display:flex;gap:8px;align-items:flex-start}
.actions{display:flex;flex-direction:column}
.btn{font:inherit;font-weight:600;border-radius:.5rem;min-height:44px;padding:0 16px;cursor:pointer;border:1px solid var(--border);background:var(--surface);color:var(--ink)}
.btn.p{background:var(--accent);border-color:var(--accent);color:var(--on-accent)}
.fine{font-size:12px;color:var(--ink-faint);text-align:center;margin:0}
.prov{display:block;font-style:italic}
.tyc{display:flex;gap:12px;align-items:flex-start;cursor:pointer;min-height:44px}
.tyc input{width:22px;height:22px;margin:0;accent-color:var(--accent);flex:none}
.btn:disabled{background:var(--neutral-bg);border-color:var(--border);color:var(--ink-faint);cursor:not-allowed;opacity:.7}
.tycpage{display:flex;flex-direction:column;gap:12px;align-items:stretch}
.tycpage h3{font-size:14px;margin:4px 0 0}
.tycpage .l{text-align:left;font-style:italic}
.tycpage .back:first-child{align-self:flex-start}
.tyc a{color:var(--accent)}
.fine a{color:var(--accent)}
.fine.ind{text-align:left;margin:-8px 0 0 34px}
.note{font-size:12px;color:var(--ink-faint)}
</style>

<div class="wrap">
  <div>
    <h1>Consentimiento de contacto al crear la cuenta · #949</h1>
    <p class="sub">Mockup de dos pantallas. Se marca solo la aceptación de avisos institucionales, obligatoria para continuar. Novedades y promociones se activa por detrás (sin casilla). Datos de ejemplo; texto legal provisional.</p>
  </div>
  <div class="bar">
    <div class="seg" role="group" aria-label="Vista"><button id="vd" aria-pressed="true">Escritorio</button><button id="vm" aria-pressed="false">Móvil</button></div>
    <div class="seg" role="group" aria-label="Tema"><button id="tl" aria-pressed="false">Claro</button><button id="td" aria-pressed="false">Oscuro</button></div>
    
  </div>

  <div class="screens" id="screens">
    <section>
      <p class="cap">1 · Registro independiente (Épica 7)</p>
      <div class="frame"><form class="card" onsubmit="return false">
        <h2>Creá tu cuenta</h2>
        <div class="field"><label for="n">Nombre y apellido</label><input id="n" value="Lucía Fernández"></div>
        <div class="field"><label for="e">Correo electrónico</label><input id="e" type="email" value="lucia@correo.com"></div>
        <div class="field"><label for="p">Contraseña</label><input id="p" type="password" value="••••••••••"></div>
        <label class="tyc"><input type="checkbox" id="c1a"><span>Acepto recibir avisos institucionales (novedades, fechas y calendario) y los <a href="#" class="tl">Términos y Condiciones</a>.</span></label>
        <p class="fine ind"><span class="prov">Texto provisional, pendiente de validación.</span></p>
        <div class="actions"><button class="btn p" type="submit" id="b1" disabled>Crear cuenta</button></div>
        <div class="tycpage" hidden>
          <button class="btn g back" type="button">← Volver</button>
          <h2>Términos y Condiciones</h2>
          <p class="fine l">Texto provisional, pendiente de validación legal.</p>
          <h3>Comunicaciones</h3><p class="muted">La institución enviará avisos institucionales por correo electrónico y por los demás canales habilitados.</p>
          <h3>Cobranza y avisos del sistema</h3><p class="muted">Los avisos de cobranza y del sistema se envían siempre.</p>
          <h3>Derecho de admisión</h3><p class="muted">La institución se reserva el derecho de admisión según su reglamento.</p>
          
        </div>
      </form></div>
    </section>

    <section>
      <p class="cap">2 · Primer ingreso (cuenta creada por el personal o importación)</p>
      <div class="frame"><div class="card">
        <div></div>
        <h2>Antes de seguir, aceptá los avisos de la institución</h2>
        <p class="muted">Hola, Martín. Tu cuenta fue creada por la institución. Para continuar, aceptá recibir avisos institucionales.</p>
        <label class="tyc"><input type="checkbox" id="c2a"><span>Acepto recibir avisos institucionales (novedades, fechas y calendario) y los <a href="#" class="tl">Términos y Condiciones</a>.</span></label>
        <p class="fine ind"><span class="prov">Texto provisional, pendiente de validación.</span></p>
        <div class="actions">
          <button class="btn p" id="b2" disabled>Continuar</button>
        </div>
        <div class="tycpage" hidden>
          <button class="btn g back" type="button">← Volver</button>
          <h2>Términos y Condiciones</h2>
          <p class="fine l">Texto provisional, pendiente de validación legal.</p>
          <h3>Comunicaciones</h3><p class="muted">La institución enviará avisos institucionales por correo electrónico y por los demás canales habilitados.</p>
          <h3>Cobranza y avisos del sistema</h3><p class="muted">Los avisos de cobranza y del sistema se envían siempre.</p>
          <h3>Derecho de admisión</h3><p class="muted">La institución se reserva el derecho de admisión según su reglamento.</p>
          
        </div>
      </div></div>
    </section>
  </div>
</div>

<script>
var r=document.documentElement,$=function(i){return document.getElementById(i)};
function set(a,b){$(a).setAttribute('aria-pressed','true');$(b).setAttribute('aria-pressed','false')}
$('vd').onclick=function(){$('screens').classList.remove('mobile');set('vd','vm')};
$('vm').onclick=function(){$('screens').classList.add('mobile');set('vm','vd')};
$('tl').onclick=function(){r.setAttribute('data-theme','light');set('tl','td')};
$('td').onclick=function(){r.setAttribute('data-theme','dark');set('td','tl')};
function gate(a,b){$(a).onchange=function(){$(b).disabled=!$(a).checked}}
gate('c1a','b1');gate('c2a','b2');
document.querySelectorAll('.tl').forEach(function(a){a.onclick=function(e){e.preventDefault();var c=a.closest('.card');c.querySelectorAll(':scope > *').forEach(function(x){x.hidden=!x.classList.contains('tycpage')})}});
document.querySelectorAll('.back').forEach(function(b){b.onclick=function(){var c=b.closest('.card');c.querySelectorAll(':scope > *').forEach(function(x){x.hidden=x.classList.contains('tycpage')})}});
</script>

</body></html>
```
