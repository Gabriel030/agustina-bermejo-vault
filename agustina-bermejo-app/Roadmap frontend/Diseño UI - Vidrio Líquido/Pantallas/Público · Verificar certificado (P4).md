---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Página pública /verificar/:code
rol: —
archivo original: PublicoVerificarCertificadoP4.html
artifact: https://claude.ai/artifact/Te8XJtX1Ehryp2dKhNQCBB
diseño: Vidrio Líquido 2.0
estado: mockup aprobado (7-nov, el usuario aprobó todos los mockups)
---
# Público · Verificar certificado (P4)

Mockup de Certificados P4 (spec 23-21): página pública a la que se llega desde el QR; muestra válido, vencido, revocado o no encontrado, sin login. Sin sidebar ni menú móvil (ruta fuera de ProtectedRoute, layout PublicLayout).

## Componentes a usar
- `PublicLayout`, `MeshBackground`, `InstitutionBrand`, `ThemeToggle`, `GlassCard`, `Input`, `Button`, `Skeleton`, `LoadErrorState` (bare)
- Pares etiqueta/valor: copiar `AmountDiffTable` en móvil
- Sin componentes nuevos

## Revisión ux-advisor
Incorporados: veredicto como primer bloque a ancho completo (ícono + palabra + consecuencia, nunca solo color); vencido=warning/reloj vs revocado=danger/prohibido con fila 'Revocado el'; copy neutro de no encontrado; 429 con acción deshabilitada (en React: contador con Retry-After); input de código colapsado al pie en todos los estados salvo cargando; h2 para el tipo de documento; sin aria-live en main. Descartados: nombre abreviado tipo 'A. Bermejo' (la spec define holderFullName; queda como pregunta abierta de privacidad); clase sr-only del proyecto (se aplica en React).

## Código fuente
```html
<title>Verificar certificado</title>
<meta name="claude:viewport-fit-sides" content="cover">
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Sora:wght@500;600;700&family=Manrope:wght@400;500;600;700&display=swap">
<style>
/* Layout: página pública de columna única (560px), marca arriba, veredicto grande, datos debajo. Tokens literales de frontend/src/theme/tokens.css */
:root{color-scheme:light;
--bg1:oklch(88% 0.02 240);--bg2:oklch(83% 0.035 255);--bg3:oklch(85% 0.035 200);
--surface:oklch(96% 0.006 240 / 0.7);--border:oklch(80% 0.02 240 / 0.65);
--ink:oklch(22% 0.035 260);--ink-soft:oklch(40% 0.03 260);--ink-faint:oklch(55% 0.025 260);
--accent:oklch(46% 0.16 225);--accent-2:oklch(48% 0.15 292);--accent-soft:oklch(87% 0.05 225);
--success:oklch(58% 0.13 155);--success-bg:oklch(88% 0.06 155);--success-ink:oklch(36% 0.09 155);
--warning:oklch(66% 0.15 78);--warning-bg:oklch(89% 0.07 78);--warning-ink:oklch(40% 0.1 78);
--danger:oklch(56% 0.17 25);--danger-bg:oklch(88% 0.07 25);--danger-ink:oklch(38% 0.14 25);
--neutral-bg:oklch(87% 0.014 260);--neutral-ink:oklch(40% 0.01 260);
--dialog-bg:oklch(97% 0.004 245);--shimmer-hi:oklch(99% 0.01 240 / 0.9);--on-accent:oklch(99% 0 0);
--f-head:'Sora',system-ui,sans-serif;--f-body:'Manrope',system-ui,sans-serif}
@media (prefers-color-scheme:dark){:root:not([data-theme='light']){color-scheme:dark;
--bg1:oklch(20% 0.025 260);--bg2:oklch(16% 0.03 270);--bg3:oklch(18% 0.03 245);--surface:oklch(26% 0.02 260 / 0.55);--border:oklch(38% 0.02 260 / 0.55);--ink:oklch(95% 0.01 260);--ink-soft:oklch(80% 0.015 260);--ink-faint:oklch(60% 0.02 260);--accent:oklch(74% 0.13 225);--accent-2:oklch(76% 0.12 292);--accent-soft:oklch(30% 0.06 225);--success:oklch(70% 0.14 155);--success-bg:oklch(28% 0.06 155);--warning:oklch(76% 0.15 78);--warning-bg:oklch(30% 0.07 78);--warning-ink:oklch(82% 0.13 78);--success-ink:oklch(80% 0.14 155);--danger:oklch(70% 0.17 25);--danger-bg:oklch(30% 0.08 25);--danger-ink:oklch(84% 0.1 25);--neutral-bg:oklch(30% 0.012 260);--neutral-ink:oklch(78% 0.01 260);--shimmer-hi:oklch(50% 0.02 260 / 0.9);--dialog-bg:oklch(24% 0.022 260);--on-accent:oklch(15% 0.02 260)}}
:root[data-theme='dark']{color-scheme:dark;
--bg1:oklch(20% 0.025 260);--bg2:oklch(16% 0.03 270);--bg3:oklch(18% 0.03 245);--surface:oklch(26% 0.02 260 / 0.55);--border:oklch(38% 0.02 260 / 0.55);--ink:oklch(95% 0.01 260);--ink-soft:oklch(80% 0.015 260);--ink-faint:oklch(60% 0.02 260);--accent:oklch(74% 0.13 225);--accent-2:oklch(76% 0.12 292);--accent-soft:oklch(30% 0.06 225);--success:oklch(70% 0.14 155);--success-bg:oklch(28% 0.06 155);--warning:oklch(76% 0.15 78);--warning-bg:oklch(30% 0.07 78);--warning-ink:oklch(82% 0.13 78);--success-ink:oklch(80% 0.14 155);--danger:oklch(70% 0.17 25);--danger-bg:oklch(30% 0.08 25);--danger-ink:oklch(84% 0.1 25);--neutral-bg:oklch(30% 0.012 260);--neutral-ink:oklch(78% 0.01 260);--shimmer-hi:oklch(50% 0.02 260 / 0.9);--dialog-bg:oklch(24% 0.022 260);--on-accent:oklch(15% 0.02 260)}
*{box-sizing:border-box}
html,body{margin:0}
body{font-family:var(--f-body);font-size:15px;color:var(--ink);background:var(--bg1);background-image:linear-gradient(135deg,var(--bg1),var(--bg2) 55%,var(--bg3));background-attachment:fixed;min-height:100vh;padding-block:20px 48px;padding-left:max(16px,env(safe-area-inset-left,0px));padding-right:max(16px,env(safe-area-inset-right,0px))}
h1,h2{font-family:var(--f-head);margin:0;text-wrap:balance}
button,input{font:inherit;color:inherit}
:focus-visible{outline:2px solid var(--accent);outline-offset:2px}
svg.i{width:20px;height:20px;flex:none;stroke:currentColor;fill:none;stroke-width:2;stroke-linecap:round;stroke-linejoin:round}
.col{max-width:560px;margin:0 auto;display:flex;flex-direction:column;gap:16px}.col>*{min-width:0}
.bar{display:flex;justify-content:space-between;align-items:center;gap:12px}
.brand{display:flex;align-items:center;gap:10px;font-family:var(--f-head);font-weight:700}
.logo{width:36px;height:36px;border-radius:11px;background:linear-gradient(135deg,var(--accent),var(--accent-2));display:grid;place-items:center;color:var(--on-accent);font-size:14px}
.tg{width:44px;height:44px;border-radius:12px;border:1px solid var(--border);background:var(--surface);cursor:pointer;display:grid;place-items:center;color:var(--ink-soft)}
.glass{background:var(--surface);border:1px solid var(--border);border-radius:16px;backdrop-filter:blur(28px) saturate(1.6);box-shadow:0 6px 24px oklch(20% 0.03 260 / .08);overflow:hidden}
.verdict{display:flex;gap:16px;align-items:center;padding:22px 20px}
.circle{width:64px;height:64px;border-radius:50%;display:grid;place-items:center;flex:none;background:var(--dialog-bg)}
.circle svg.i{width:34px;height:34px;stroke-width:2.2}
.verdict h1{font-size:26px}.verdict p{margin:4px 0 0;font-size:14.5px}
.v-ok{background:var(--success-bg);color:var(--success-ink)}.v-wn{background:var(--warning-bg);color:var(--warning-ink)}.v-er{background:var(--danger-bg);color:var(--danger-ink)}.v-nu{background:var(--neutral-bg);color:var(--neutral-ink)}
.kind{margin:0;font-family:var(--f-body);padding:16px 20px 4px;font-size:12px;text-transform:uppercase;letter-spacing:.08em;font-weight:700;color:var(--ink-faint)}
.name{padding:0 20px 14px;font-family:var(--f-head);font-size:22px;font-weight:700;text-wrap:balance}
dl{margin:0;border-top:1px solid var(--border)}
dl>div{display:grid;grid-template-columns:150px minmax(0,1fr);gap:12px;padding:12px 20px;border-top:1px solid var(--border)}
dl>div:first-child{border-top:0}
dt{color:var(--ink-soft);font-size:13.5px;font-weight:600}
dd{margin:0;font-weight:600;overflow-wrap:anywhere}
.mono{font-variant-numeric:tabular-nums;letter-spacing:.04em}
.foot{padding:14px 20px;border-top:1px solid var(--border);display:flex;justify-content:space-between;gap:12px;flex-wrap:wrap;font-size:13px;color:var(--ink-soft)}
.btn{min-height:44px;padding:0 18px;border-radius:12px;border:1px solid var(--border);background:var(--surface);font-weight:700;cursor:pointer;display:inline-flex;align-items:center;justify-content:center;gap:8px}
.btn:hover{background:var(--neutral-bg)}
.btn.pri{border:0;color:var(--on-accent);background:linear-gradient(135deg,var(--accent),var(--accent-2))}
.btn:disabled{opacity:.5;cursor:not-allowed}
.other{padding:6px 20px 18px;display:flex;flex-direction:column;gap:10px}
.other>button{align-self:flex-start;background:none;border:0;color:var(--accent);font-weight:700;min-height:44px;cursor:pointer;padding:0;display:flex;align-items:center;gap:6px}
form{display:flex;gap:10px;flex-wrap:wrap}
input[type=text]{flex:1 1 200px;min-width:0;min-height:48px;border-radius:12px;border:1px solid var(--border);background:var(--dialog-bg);padding:0 14px;letter-spacing:.06em;text-transform:uppercase}
.hint{font-size:13px;color:var(--ink-faint);margin:0}
.sk{border-radius:10px;background:linear-gradient(90deg,var(--neutral-bg) 0%,var(--shimmer-hi) 50%,var(--neutral-bg) 100%);background-size:200% 100%;animation:sh 1.4s linear infinite}
@keyframes sh{to{background-position:-200% 0}}
.mock{display:flex;flex-direction:column;gap:6px;font-size:12.5px;color:var(--ink-faint)}
.seg{display:flex;flex-wrap:wrap;gap:2px;padding:3px;border-radius:12px;background:var(--neutral-bg)}
.seg button{min-height:36px;padding:0 10px;border:0;border-radius:9px;background:none;font-weight:700;font-size:12.5px;color:var(--ink-soft);cursor:pointer}
.seg button[aria-pressed=true]{background:var(--dialog-bg);color:var(--ink);box-shadow:0 1px 4px oklch(20% 0.03 260 / .18)}
.priv{text-align:center;font-size:12.5px;color:var(--ink-faint);margin:0}
@media(max-width:480px){dl>div{grid-template-columns:1fr;gap:2px}.verdict{padding:18px 16px}.verdict h1{font-size:23px}.kind,.name,.foot,.other{padding-left:16px;padding-right:16px}dl>div{padding-left:16px;padding-right:16px}}
@media(prefers-reduced-motion:reduce){*{animation:none!important}}
</style>

<div class="col">
  <div class="bar"><div class="brand"><span class="logo">AB</span>Instituto Agustina Bermejo</div>
    <button class="tg" id="tg" aria-label="Cambiar entre modo claro y oscuro"><svg class="i" viewBox="0 0 24 24"><circle cx="12" cy="12" r="4"/><path d="M12 2v2M12 20v2M4 12H2M22 12h-2M5 5l1.5 1.5M17.5 17.5L19 19M5 19l1.5-1.5M17.5 6.5L19 5"/></svg></button></div>
  <main id="main"></main>
  <p class="priv">Verificación pública. No se muestran datos de contacto ni de quien emitió el documento.</p>
  <div class="mock"><span>Solo mockup · estado de la página</span><div class="seg" id="seg" role="group"></div></div>
</div>

<script>
var IC={ok:'<circle cx="12" cy="12" r="9"/><path d="M8 12.5l3 3 5-6"/>',clock:'<circle cx="12" cy="12" r="9"/><path d="M12 7v5l3 2"/>',ban:'<circle cx="12" cy="12" r="9"/><path d="M5.6 5.6l12.8 12.8"/>',q:'<circle cx="12" cy="12" r="9"/><path d="M9.5 9.5a2.5 2.5 0 114 2c-.9.6-1.5 1-1.5 2M12 17h.01"/>',hour:'<path d="M7 3h10M7 21h10M8 3c0 5 8 5 8 9s-8 4-8 9M16 3c0 5-8 5-8 9s8 4 8 9"/>',wifi:'<path d="M2 9a15 15 0 0120 0M5.5 12.5a10 10 0 0113 0M9 16a5 5 0 016 0M12 19.5h.01M3 3l18 18"/>',chev:'<path d="M6 9l6 6 6-6"/>'};
function ic(n){return '<svg class="i" viewBox="0 0 24 24" aria-hidden="true">'+IC[n]+'</svg>'}
var S={st:'valid-egreso',open:false,msg:''};
var STATES=[['valid-egreso','Válido · egreso'],['valid-regular','Válido · regular'],['expired','Vencido'],['revoked','Revocado'],['notfound','No encontrado'],['limited','Demasiadas consultas'],['error','Error de red'],['loading','Cargando']];
var CODE='7QK3-M9XH-2VBN-4T8R',NOW='06/11/2026 14:32';
function row(l,v,m){return '<div><dt>'+l+'</dt><dd'+(m?' class="mono"':'')+'>'+v+'</dd></div>'}
function other(){return '<div class="other"><button type="button" id="ob" aria-expanded="'+S.open+'">Verificar otro código '+ic('chev')+'</button>'+(S.open?'<form id="vf"><label for="cd" style="position:absolute;left:-9999px">Código del documento</label><input type="text" id="cd" placeholder="Ej. 7QK3-M9XH-2VBN-4T8R" autocomplete="off" inputmode="text" maxlength="24"><button class="btn pri" type="submit">Verificar</button></form><p class="hint">Está impreso debajo del QR. Con o sin guiones.</p>'+(S.msg?'<p class="hint" role="status" style="color:var(--ink)">'+S.msg+'</p>':''):'')+'</div>'}
function doc(kind){
 var eg=kind==='egreso';
 return '<h2 class="kind">'+(eg?'Certificado de egreso':'Constancia de alumno regular')+'</h2><div class="name">Pérez, Ana</div><dl>'
 +row('Documento','DNI *****678',1)
 +(eg?row('Título','Tecnicatura Superior en Enfermería'):row('Carrera','Tecnicatura Superior en Enfermería'))
 +(eg?row('Fecha de egreso','15/07/2026',1)+row('Registro','N.º 1.284 · 1.860 horas',1):row('Emitida','06/11/2026',1))
 +'@@</dl>'}
function view(){
 var s=S.st,h='';
 if(s==='loading')return '<div class="glass" aria-busy="true"><div class="verdict v-nu"><div class="circle sk"></div><div style="flex:1;display:flex;flex-direction:column;gap:8px"><div class="sk" style="height:26px;width:60%"></div><div class="sk" style="height:14px;width:85%"></div></div></div><div style="padding:20px;display:flex;flex-direction:column;gap:14px"><div class="sk" style="height:24px;width:50%"></div><div class="sk" style="height:18px"></div><div class="sk" style="height:18px"></div><div class="sk" style="height:18px"></div></div></div>';
 if(s==='error')return '<div class="glass" role="alert"><div class="verdict v-nu"><div class="circle">'+ic('wifi')+'</div><div><h1>No pudimos verificar</h1><p>Es un problema de conexión. Probá de nuevo.</p></div></div><div class="other"><button class="btn pri" id="rt" style="align-self:flex-start">Reintentar</button></div>'+other()+'</div>';
 if(s==='limited')return '<div class="glass" role="status"><div class="verdict v-wn"><div class="circle">'+ic('hour')+'</div><div><h1>Demasiadas consultas</h1><p>Probá de nuevo en unos minutos.</p></div></div>'+other()+'</div>';
 if(s==='notfound')return '<div class="glass" role="status"><div class="verdict v-nu"><div class="circle">'+ic('q')+'</div><div><h1>Sin resultados</h1><p>No encontramos un documento con este código. Revisá que esté completo.</p></div></div>'+other().replace('aria-expanded="false"','aria-expanded="false"')+'</div>';
 var v={'valid-egreso':['v-ok','ok','Válido','Documento auténtico.','egreso'],'valid-regular':['v-ok','ok','Válido','Documento auténtico y vigente.','regular'],'expired':['v-wn','clock','Vencido','Venció el 06/10/2026. Ya no acredita la condición de alumno regular.','regular'],'revoked':['v-er','ban','Revocado','El instituto lo anuló. Ya no acredita el título.','egreso']}[s];
 var d=doc(v[4]),extra='';
 if(v[4]==='regular')extra=row(s==='expired'?'Venció':'Vigente hasta',s==='expired'?'06/10/2026':'06/12/2026',1);
 if(s==='revoked')extra=row('Revocado el','02/11/2026',1);
 if(s==='expired')d=d.replace('06/11/2026','06/09/2026');
 d=d.replace('@@',extra);
 return '<div class="glass"><div class="verdict '+v[0]+'" role="status"><div class="circle">'+ic(v[1])+'</div><div><h1>'+v[2]+'</h1><p>'+v[3]+'</p></div></div>'+d
 +'<div class="foot"><span>Código <b class="mono">'+CODE+'</b></span><span>Consultado el '+NOW+'</span></div>'+other()+'</div>'}
var TITLES={'valid-egreso':'Válido','valid-regular':'Válido','expired':'Vencido','revoked':'Revocado','notfound':'Sin resultados','limited':'Demasiadas consultas','error':'Error','loading':'Verificando'};
function render(){
 document.getElementById('main').innerHTML=view();
 document.title=TITLES[S.st]+' · Verificar certificado';
 document.getElementById('seg').innerHTML=STATES.map(function(x){return '<button data-st="'+x[0]+'" aria-pressed="'+(S.st===x[0])+'">'+x[1]+'</button>'}).join('');
 var ob=document.getElementById('ob');if(ob)ob.onclick=function(){S.open=!S.open;S.msg='';render();var c=document.getElementById('cd');if(c)c.focus()};
 var vf=document.getElementById('vf');if(vf)vf.onsubmit=function(e){e.preventDefault();var c=document.getElementById('cd').value.replace(/[^A-Za-z0-9]/g,'').toUpperCase();
  if(c==='7QK3M9XH2VBN4T8R'){S.st='valid-egreso';S.open=false;S.msg=''}else{S.st='notfound';S.msg='No encontramos un documento con este código. Revisá que esté completo.'}render()};
 var rt=document.getElementById('rt');if(rt)rt.onclick=function(){S.st='loading';render();setTimeout(function(){S.st='valid-egreso';render()},900)};
}
document.getElementById('seg').addEventListener('click',function(e){var b=e.target.closest('[data-st]');if(b){S.st=b.dataset.st;S.open=false;S.msg='';render()}});
document.getElementById('tg').onclick=function(){var r=document.documentElement,d=r.getAttribute('data-theme')==='dark'||(!r.getAttribute('data-theme')&&matchMedia('(prefers-color-scheme: dark)').matches);r.setAttribute('data-theme',d?'light':'dark')};
render();
</script>

```
