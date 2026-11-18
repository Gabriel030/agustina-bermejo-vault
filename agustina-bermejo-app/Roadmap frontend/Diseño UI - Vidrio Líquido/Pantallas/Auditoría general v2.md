---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Configuración › Auditoría (Director) / Plataforma › Auditoría
rol: Director, Dueño de plataforma
archivo original: Auditoría general v2.html
artifact: https://claude.ai/artifact/QUaAhTuxp4Tv5A2ga4vc7A
diseño: Dirección B
estado: mockup aprobado
fecha: 2026-11-18
---

# Auditoría general v2

Mockup aprobado de la pantalla Auditoría: tabla paginada de eventos con filtros (acción, rol, entidad, ID, actor, fechas) y panel de detalle antes/después con datos sensibles enmascarados. Estados: con datos, vacío, cargando, error y acceso denegado. Datos de ejemplo; en el HTML se reemplazaron por EJEMPLO-OCULTO los valores de ejemplo con aspecto de token, hash o clave.

Enlace al mockup: https://claude.ai/artifact/QUaAhTuxp4Tv5A2ga4vc7A

## HTML del mockup

```html
<!doctype html><html><head><meta charset=utf8><meta name=viewport content="width=device-width,initial-scale=1,viewport-fit=cover"><style>:root{color-scheme:light;box-sizing:border-box;padding-top:env(safe-area-inset-top,0px);padding-bottom:env(safe-area-inset-bottom,0px)}html{scroll-padding-top:env(safe-area-inset-top,0px)}body{margin:0;padding:0;font:14px -apple-system,BlinkMacSystemFont,sans-serif;background:#fff;color:#000}img{max-width:100%}[hidden]:not([hidden=until-found i]){display:none!important}</style></head><body>
<title>Auditoría General</title>
<meta name="claude:viewport-fit-sides" content="cover">
<style>
/* Layout: encabezado + filtros en una fila + tabla paginada; Sheet lateral (inferior en móvil). Tokens del diseño b. */
:root{
--bg:oklch(97.3% .003 265);--surface:oklch(100% 0 0);--head:oklch(96% .005 258);--border:oklch(92.1% .009 265);
--ink:oklch(23.3% .024 274);--soft:oklch(44.8% .034 270);--faint:oklch(51.5% .033 270);
--accent:oklch(50.2% .092 226);--accent-soft:oklch(94.8% .018 218);--on-accent:oklch(100% 0 0);
--ok-bg:oklch(95.2% .022 160);--ok:oklch(40.8% .082 160);--warn-bg:oklch(95.8% .038 85);--warn:oklch(45.4% .1 68);
--bad-bg:oklch(93.9% .025 27);--bad:oklch(49% .16 30);--neu-bg:oklch(94.2% .007 261);--neu:oklch(43.3% .032 271);
--hover:oklch(96.5% .006 258);--scrim:oklch(23.3% .024 274/.45);--sh:0 8px 24px -8px oklch(23% .024 274/.18);
--font:'Inter',system-ui,sans-serif;--mono:ui-monospace,SFMono-Regular,Menlo,monospace}
@media (prefers-color-scheme:dark){:root:not([data-theme="light"]){
--bg:oklch(19.2% .015 272);--surface:oklch(23.2% .02 272);--head:oklch(27% .023 270);--border:oklch(32.6% .026 270);
--ink:oklch(94.9% .008 271);--soft:oklch(78.7% .023 272);--faint:oklch(67.1% .029 272);
--accent:oklch(76.9% .104 218);--accent-soft:oklch(30% .037 222);--on-accent:oklch(19.2% .015 272);
--ok-bg:oklch(28.3% .045 154);--ok:oklch(76.1% .135 157);--warn-bg:oklch(29.1% .041 85);--warn:oklch(79.4% .134 81);
--bad-bg:oklch(27% .046 27);--bad:oklch(74% .126 28);--neu-bg:oklch(28.6% .023 271);--neu:oklch(78.7% .023 272);
--hover:oklch(26% .021 271);--scrim:oklch(0% 0 0/.6);--sh:0 8px 24px -8px rgb(0 0 0/.5);color-scheme:dark}}
:root[data-theme="dark"]{
--bg:oklch(19.2% .015 272);--surface:oklch(23.2% .02 272);--head:oklch(27% .023 270);--border:oklch(32.6% .026 270);
--ink:oklch(94.9% .008 271);--soft:oklch(78.7% .023 272);--faint:oklch(67.1% .029 272);
--accent:oklch(76.9% .104 218);--accent-soft:oklch(30% .037 222);--on-accent:oklch(19.2% .015 272);
--ok-bg:oklch(28.3% .045 154);--ok:oklch(76.1% .135 157);--warn-bg:oklch(29.1% .041 85);--warn:oklch(79.4% .134 81);
--bad-bg:oklch(27% .046 27);--bad:oklch(74% .126 28);--neu-bg:oklch(28.6% .023 271);--neu:oklch(78.7% .023 272);
--hover:oklch(26% .021 271);--scrim:oklch(0% 0 0/.6);--sh:0 8px 24px -8px rgb(0 0 0/.5);color-scheme:dark}
*{box-sizing:border-box}
body{background:var(--bg);color:var(--ink);font:14px/1.45 var(--font);padding-block:0;padding-left:max(16px,env(safe-area-inset-left,0px));padding-right:max(16px,env(safe-area-inset-right,0px))}
.wrap{max-width:1180px;margin:0 auto;padding-block:16px 40px;display:flex;flex-direction:column;gap:16px}
.demo{display:flex;flex-wrap:wrap;gap:8px 16px;align-items:center;font-size:12px;color:var(--faint);border:1px dashed var(--border);border-radius:8px;padding:8px 12px}
.demo select{font:inherit;color:var(--ink);background:var(--surface);border:1px solid var(--border);border-radius:6px;padding:3px 6px}
.demo b{font-weight:600;color:var(--soft)}
.shell{display:flex;flex-direction:column;gap:16px}
.crumb{font-size:12px;color:var(--faint)}
h1{margin:2px 0 0;font-size:22px;font-weight:600;letter-spacing:-.01em}
.bar{display:flex;flex-wrap:wrap;gap:8px;align-items:center}
.f{position:relative}
.ctl{font:inherit;height:40px;color:var(--ink);background:var(--surface);border:1px solid var(--border);border-radius:8px;padding:0 10px;min-width:0}
.ctl:focus-visible,button:focus-visible,tr:focus-visible,.card:focus-visible{outline:2px solid var(--accent);outline-offset:2px}
.ctl::placeholder{color:var(--faint)}
button.ctl{cursor:pointer;display:inline-flex;align-items:center;gap:6px}
button.ctl[aria-expanded=true],.ctl.on{border-color:var(--accent);background:var(--accent-soft)}
.cnt{background:var(--accent);color:var(--on-accent);border-radius:99px;font-size:11px;padding:0 6px;line-height:16px}
.pop{position:absolute;z-index:5;top:44px;left:0;width:300px;max-height:320px;overflow:auto;background:var(--surface);border:1px solid var(--border);border-radius:12px;box-shadow:var(--sh);padding:6px}
.pop label{display:flex;gap:8px;align-items:center;padding:7px 8px;border-radius:6px;cursor:pointer;font-size:13px}
.pop label:hover{background:var(--hover)}
.pop input{accent-color:var(--accent);width:16px;height:16px}
.sp{flex:1}
.cta{height:40px;padding:0 14px;border-radius:8px;border:1px solid color-mix(in oklch,var(--accent) 78%,black);background:var(--accent);color:var(--on-accent);font:600 14px var(--font);cursor:pointer}
.cta:hover{filter:brightness(.92)}
.dates{display:flex;gap:6px;align-items:center;color:var(--faint)}
.tbl{background:var(--surface);border:1px solid var(--border);border-radius:12px;overflow:hidden}
table{width:100%;border-collapse:collapse}
th{background:var(--head);text-align:left;font-size:12px;font-weight:600;color:var(--soft);padding:10px 14px;border-bottom:1px solid var(--border);white-space:nowrap}
td{padding:0 14px;height:52px;border-bottom:1px solid var(--border);vertical-align:middle}
tbody tr{cursor:pointer}
tbody tr:hover{background:var(--hover)}
tbody tr:last-child td{border-bottom:0}
tbody tr[data-sel]{background:var(--accent-soft)}
.t{white-space:nowrap;font-variant-numeric:tabular-nums}
.t small,.sub{display:block;color:var(--faint);font-size:12px}
.pill{display:inline-flex;align-items:center;gap:6px;border-radius:99px;padding:2px 10px;font-size:12px;font-weight:500;line-height:20px}
.pill::before{content:"";width:6px;height:6px;border-radius:50%;background:currentColor}
.neu{background:var(--neu-bg);color:var(--neu)}.ok{background:var(--ok-bg);color:var(--ok)}.warn{background:var(--warn-bg);color:var(--warn)}.bad{background:var(--bad-bg);color:var(--bad)}.acc{background:var(--accent-soft);color:var(--accent)}
.code{font-family:var(--mono);font-size:12px}
.reason{color:var(--soft);max-width:240px;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}
.foot{display:flex;align-items:center;justify-content:space-between;gap:8px;padding:10px 14px;border-top:1px solid var(--border);color:var(--faint);font-size:12px}
.pg{display:flex;gap:6px;align-items:center}
.pg button{height:44px;min-width:44px;padding:0 10px;border:1px solid var(--border);background:var(--surface);color:var(--ink);border-radius:8px;cursor:pointer;font:inherit}
.pg button:disabled{opacity:.45;cursor:default}
.state{display:flex;flex-direction:column;align-items:center;text-align:center;gap:6px;padding:56px 16px}
.state .ic{width:44px;height:44px;border-radius:50%;display:grid;place-items:center;background:var(--neu-bg);color:var(--neu);font-size:20px}
.state.err .ic{background:var(--bad-bg);color:var(--bad)}
.state h2{margin:6px 0 0;font-size:16px;font-weight:600}.state p{margin:0 0 8px;color:var(--soft);max-width:380px}
.sk{border-radius:6px;background:linear-gradient(90deg,var(--neu-bg),var(--hover),var(--neu-bg));background-size:200% 100%;animation:sh 1.4s infinite;height:14px}
@keyframes sh{to{background-position:-200% 0}}
@media (prefers-reduced-motion:reduce){.sk{animation:none}}
.scrim{position:fixed;inset:0;background:var(--scrim);z-index:20;display:none}
.sheet{position:fixed;z-index:21;top:0;right:0;bottom:0;width:min(560px,100%);background:var(--surface);border-left:1px solid var(--border);box-shadow:var(--sh);display:none;flex-direction:column;padding-top:env(safe-area-inset-top,0px)}
.open .scrim,.open .sheet{display:flex}.open .scrim{display:block}
.sh-h{display:flex;gap:12px;justify-content:space-between;align-items:flex-start;padding:16px 20px;border-bottom:1px solid var(--border)}
.sh-h h2{margin:6px 0 0;font-size:17px;font-weight:600}
.x{height:40px;width:40px;border:1px solid var(--border);background:var(--surface);color:var(--ink);border-radius:8px;cursor:pointer;font-size:18px}
.sh-b{padding:16px 20px;overflow:auto;display:flex;flex-direction:column;gap:16px;padding-bottom:max(24px,env(safe-area-inset-bottom,0px))}
dl{display:grid;grid-template-columns:110px 1fr;gap:8px 12px;margin:0}dt{color:var(--faint)}dd{margin:0;min-width:0;overflow-wrap:anywhere}
.cmp{display:grid;grid-template-columns:1fr 1fr;gap:12px}
.blk h3{margin:0 0 6px;font-size:12px;font-weight:600;color:var(--soft);text-transform:uppercase;letter-spacing:.04em}
pre{margin:0;background:var(--bg);border:1px solid var(--border);border-radius:8px;padding:10px;font:12px/1.5 var(--mono);overflow:auto;white-space:pre-wrap;overflow-wrap:anywhere;min-height:60px}
.mask{background:var(--warn-bg);color:var(--warn);border-radius:4px;padding:0 4px}
.note{font-size:12px;color:var(--faint);display:flex;gap:6px;align-items:center}
@media (max-width:760px){
.cmp{grid-template-columns:1fr}
.sheet{top:auto;left:0;width:100%;max-height:88%;border-left:0;border-top:1px solid var(--border);border-radius:16px 16px 0 0}
.bar .f,.bar .ctl,.bar .dates{flex:1 1 100%}.bar .f .ctl{width:100%}.pop{width:100%}
.dates .ctl{flex:1}
table,tbody,tr,td{display:block}thead{display:none}
tbody{display:flex;flex-direction:column}
tr.card{padding:12px 14px;border-bottom:1px solid var(--border);display:grid;grid-template-columns:1fr auto;gap:4px 8px}
tr.card td{padding:0;height:auto;border:0}
tr.card td.c-when{order:2;text-align:right}tr.card td.c-act{order:1}tr.card td.c-actor{order:3}tr.card td.c-role{order:3;text-align:right}tr.card td.c-ent{order:4;text-align:right}
tr.card td.c-reason{order:5;grid-column:1/-1}
.reason{max-width:none;white-space:normal}
dl{grid-template-columns:90px 1fr}
}
</style>
<div class="wrap">
 <div class="demo"><b>Solo mockup</b>
  <label>Rol <select id="role"><option value="dir">Director</option><option value="plat">Dueño de plataforma</option></select></label>
  <label>Estado <select id="st"><option value="data">Con datos</option><option value="empty">Vacío</option><option value="load">Cargando</option><option value="error">Error</option><option value="denied">Acceso denegado</option></select></label>
 </div>
 <div class="shell">
  <div><div class="crumb" id="crumb"></div><h1>Auditoría</h1></div>
  <div id="body"></div>
 </div>
</div>
<div id="layer"><div class="scrim" id="scrim"></div><aside class="sheet" id="sheet" role="dialog" aria-modal="true" aria-labelledby="sheetTitle"></aside></div>
<script>
const ACT={STAFF_WITHDRAWN:["Baja de personal","bad"],STAFF_REACTIVATED:["Reactivación de personal","ok"],STAFF_CREATED:["Alta de personal","ok"],PASSWORD_RESET_REQUESTED:["Reseteo de clave solicitado","warn"],PASSWORD_RESET_COMPLETED:["Reseteo de clave completado","warn"],PASSWORD_CHANGED:["Cambio de clave","warn"],STUDENT_WITHDRAWN:["Baja de alumno","bad"],STUDENT_REACTIVATED:["Reactivación de alumno","ok"],ENROLLMENT_WITHDRAWN_BY_STAFF:["Baja de inscripción","bad"],ENROLLMENT_SECTION_CHANGED_BY_STAFF:["Cambio de comisión","acc"],DATA_IMPORT_CREATED:["Importación creada","neu"],DATA_IMPORT_COMMITTED:["Importación confirmada","ok"],DATA_IMPORT_RETRIED:["Importación reintentada","neu"],DATA_IMPORT_SEALED:["Importación sellada","neu"],DATA_IMPORT_ROLLED_BACK:["Importación revertida","bad"],DATA_IMPORT_ROLLBACK_BLOCKED:["Reversión bloqueada","warn"],DATA_IMPORT_REPORT_DOWNLOADED:["Reporte descargado","neu"],CONTACT_CONSENT_GRANTED:["Consentimiento otorgado","ok"],CONTACT_CONSENT_REVOKED:["Consentimiento revocado","warn"],WAITLIST_PROMOTED_AUTOMATICALLY:["Promovido de lista de espera (auto)","ok"],WAITLIST_PROMOTED_BY_STAFF:["Promovido de lista de espera","ok"],WAITLIST_PRIORITIZED_BY_STAFF:["Priorizado en lista de espera","acc"],WAITLIST_REMOVED_BY_STAFF:["Quitado de lista de espera","bad"],WAITLIST_EXPIRED:["Lista de espera vencida","neu"],LEGACY_SYNC_FIXED:["","neu"]};
const ENT={PERSON:"Persona",STUDENT:"Alumno",SECTION_ENROLLMENT:"Inscripción a comisión",COURSE_SECTION_ENROLLMENT:"Inscripción a materia",PROGRAM_ENROLLMENT:"Inscripción a carrera",COURSE_ENROLLMENT:"Inscripción a cursada",DATA_IMPORT_BATCH:"Lote de importación"};
const ACTORS=[["Marcela Quiroga","Director"],["Julián Peralta","Administrativo"],["Sofía Benítez","Administrativo"],["Sistema","Sistema"],["Paula Ibáñez","Preceptor"],["Rubén Ledesma","Docente"],["Lucía Gómez","Alumno"],["Equipo Plataforma","Plataforma"]];
const ROLES=["Director","Administrativo","Preceptor","Docente","Alumno","Plataforma","Sistema"];
const RTONE={Director:"acc",Administrativo:"neu",Preceptor:"ok",Docente:"warn",Alumno:"neu",Plataforma:"acc",Sistema:"neu"};
const rt=r=>RTONE[r]||"neu";
const J=o=>JSON.stringify(o);
const R=[ // [action, actorIdx, entity, id, before, after, reason]
["ENROLLMENT_SECTION_CHANGED_BY_STAFF",1,"SECTION_ENROLLMENT",4821,J({sectionId:112,section:"Álgebra – Com. A"}),J({sectionId:118,section:"Álgebra – Com. C"}),"Superposición horaria con trabajo"],
["PASSWORD_RESET_REQUESTED",2,"PERSON",2210,null,J({email:"l.gomez@mail.com",resetToken:"EJEMPLO-OCULTO"}),"Pedido del alumno por mesa de ayuda"],
["STUDENT_WITHDRAWN",0,"STUDENT",1307,J({status:"ACTIVE"}),J({status:"WITHDRAWN"}),"Baja voluntaria presentada por nota"],
["DATA_IMPORT_COMMITTED",1,"DATA_IMPORT_BATCH",58,J({status:"VALIDATED",rows:240}),J({status:"COMMITTED",created:236,skipped:4}),null],
["DATA_IMPORT_REPORT_DOWNLOADED",1,"DATA_IMPORT_BATCH",58,null,null,null],
["ENROLLMENT_WITHDRAWN_BY_STAFF",4,"COURSE_ENROLLMENT",9022,J({status:"ENROLLED"}),J({status:"WITHDRAWN"}),"Deuda de matrícula sin regularizar"],
["PASSWORD_CHANGED",6,"PERSON",1844,J({passwordHash:"EJEMPLO-OCULTO"}),J({passwordHash:"EJEMPLO-OCULTO"}),null],
["WAITLIST_PROMOTED_AUTOMATICALLY",3,"SECTION_ENROLLMENT",5120,J({position:1,status:"WAITING"}),J({status:"ENROLLED"}),"Se liberó un cupo"],
["STAFF_CREATED",7,"PERSON",3301,null,J({name:"Rubén Ledesma",role:"DOCENTE",initialPassword:"EJEMPLO-OCULTO"}),"Alta de docente para 2º cuatrimestre"],
["DATA_IMPORT_ROLLED_BACK",7,"DATA_IMPORT_BATCH",57,J({status:"COMMITTED",created:118}),J({status:"ROLLED_BACK",created:0}),"Archivo con comisiones equivocadas"],
["CONTACT_CONSENT_REVOKED",2,"PERSON",2415,J({whatsapp:true}),J({whatsapp:false}),"El alumno lo pidió por correo"],
["WAITLIST_PRIORITIZED_BY_STAFF",5,"SECTION_ENROLLMENT",5133,J({position:6}),J({position:1}),"Caso de equidad aprobado por Dirección"],
["STUDENT_REACTIVATED",0,"STUDENT",1307,J({status:"WITHDRAWN"}),J({status:"ACTIVE"}),"Regularizó su situación"],
["DATA_IMPORT_ROLLBACK_BLOCKED",0,"DATA_IMPORT_BATCH",56,J({status:"SEALED"}),J({status:"SEALED"}),"Lote sellado: ya tiene notas cargadas"],
["PASSWORD_RESET_COMPLETED",6,"PERSON",2210,J({resetToken:"EJEMPLO-OCULTO"}),J({resetToken:null,passwordHash:"EJEMPLO-OCULTO"}),null],
["STAFF_WITHDRAWN",0,"PERSON",3188,J({status:"ACTIVE"}),J({status:"WITHDRAWN"}),"Renuncia presentada"],
["DATA_IMPORT_CREATED",1,"DATA_IMPORT_BATCH",58,null,"{estado: lote pendiente",null],
["ENROLLMENT_SECTION_CHANGED_BY_STAFF",2,"SECTION_ENROLLMENT",4790,J({section:"Contabilidad I – Com. B"}),J({section:"Contabilidad I – Com. D"}),"Cupo en la comisión nocturna"],
["WAITLIST_REMOVED_BY_STAFF",1,"SECTION_ENROLLMENT",5101,J({status:"WAITING"}),J({status:"REMOVED"}),"Alumno ya cursa otra comisión"],
["DATA_IMPORT_RETRIED",1,"DATA_IMPORT_BATCH",55,J({status:"FAILED"}),J({status:"VALIDATED"}),"Se corrigió el formato de fecha"],
["CONTACT_CONSENT_GRANTED",6,"PERSON",2601,J({email:false}),J({email:true}),null],
["WAITLIST_EXPIRED",3,"SECTION_ENROLLMENT",5077,J({status:"OFFERED"}),J({status:"EXPIRED"}),"Sin respuesta en 48 h"],
["ENROLLMENT_WITHDRAWN_BY_STAFF",0,"PROGRAM_ENROLLMENT",771,J({status:"ACTIVE"}),J({status:"WITHDRAWN"}),"Cambio de carrera"],
["STAFF_REACTIVATED",0,"PERSON",3188,J({status:"WITHDRAWN"}),J({status:"ACTIVE"}),"Retoma el cargo"],
["DATA_IMPORT_SEALED",0,"DATA_IMPORT_BATCH",55,J({status:"COMMITTED"}),J({status:"SEALED"}),null],
["WAITLIST_PROMOTED_BY_STAFF",2,"SECTION_ENROLLMENT",5090,J({status:"WAITING"}),J({status:"ENROLLED"}),"Cupo ampliado por Dirección"],
["PASSWORD_RESET_REQUESTED",2,"PERSON",1990,null,J({email:"m.rojas@mail.com",resetToken:"EJEMPLO-OCULTO"}),null],
["STUDENT_WITHDRAWN",4,"STUDENT",1522,J({status:"ACTIVE"}),J({status:"WITHDRAWN"}),"Mudanza a otra provincia"],
["SYNC_REPAIRED",3,"PERSON",1001,"(sin datos)","Registro normalizado por el proceso nocturno",null],
["DATA_IMPORT_COMMITTED",1,"DATA_IMPORT_BATCH",54,J({status:"VALIDATED"}),J({status:"COMMITTED",created:312}),null]];
const base=Date.UTC(2026,10,17,15,42);
const EV=R.map((r,i)=>({id:900-i,at:new Date(base-i*i*210000-i*3600000*1.7),action:r[0],actor:ACTORS[r[1]],ent:r[2],eid:r[3],before:r[4],after:r[5],reason:r[6]}));
const S={role:"dir",st:"data",page:1,acts:[],ent:"",eid:"",actor:"",from:"",to:"",pop:"",roles:[],sel:null};
const PER=10,$=s=>document.querySelector(s);
const esc=s=>String(s).replace(/[&<>"]/g,c=>({"&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;"}[c]));
const fd=d=>d.toLocaleDateString("es-AR",{day:"2-digit",month:"2-digit",year:"numeric",timeZone:"America/Argentina/Buenos_Aires"});
const ft=d=>d.toLocaleTimeString("es-AR",{hour:"2-digit",minute:"2-digit",hour12:false,timeZone:"America/Argentina/Buenos_Aires"})+" h";
const al=a=>ACT[a]&&ACT[a][0]?ACT[a][0]:a, tone=a=>(ACT[a]||["","neu"])[1];
const SENS=/pass|token|secret|clave|hash/i;
function fmt(v){
 if(v==null)return{html:'<span class="sub">Sin datos</span>'};
 let o;try{o=JSON.parse(v)}catch(e){const m=/(pass|token|secret|clave|hash)\S*\s*[:=]\s*\S+/i.test(v);return{html:m?esc(v).replace(/((pass|token|secret|clave|hash)\S*\s*[:=]\s*)\S+/gi,'$1<span class="mask">••••••••</span>'):esc(v),plain:true,masked:m}}
 let masked=false;
 const walk=x=>Array.isArray(x)?x.map(walk):x&&typeof x==="object"?Object.fromEntries(Object.entries(x).map(([k,val])=>SENS.test(k)&&val!=null?(masked=true,[k,"\u0000MASK\u0000"]):[k,walk(val)])):x;
 const t=JSON.stringify(walk(o),null,2);
 return{html:esc(t).replace(/\\u0000MASK\\u0000/g,'<span class="mask">••••••••</span>'),masked};
}
function filtered(){return EV.filter(e=>(!S.acts.length||S.acts.includes(e.action))&&(!S.roles.length||S.roles.includes(e.actor[1]))&&(!S.ent||e.ent===S.ent)&&(!S.eid||String(e.eid)===S.eid.trim())&&(!S.actor||e.actor[0].toLowerCase().includes(S.actor.toLowerCase()))&&(!S.from||e.at>=new Date(S.from+"T00:00:00Z"))&&(!S.to||e.at<=new Date(S.to+"T23:59:59Z")))}
const hasF=()=>S.acts.length||S.roles.length||S.ent||S.eid||S.actor||S.from||S.to;
function filters(){
 const actOpts=Object.keys(ACT).filter(k=>ACT[k][0]);
 return `<div class="bar">
 <div class="f"><button class="ctl ${S.acts.length?"on":""}" id="bAct" aria-expanded="${S.pop==="act"}" aria-haspopup="true">Acción ${S.acts.length?`<span class="cnt">${S.acts.length}</span>`:""} ▾</button>
 ${S.pop==="act"?`<div class="pop" data-k="act" role="group" aria-label="Acción">${actOpts.map(k=>`<label><input type="checkbox" id="act-${k}" value="${k}" ${S.acts.includes(k)?"checked":""}>${ACT[k][0]}</label>`).join("")}</div>`:""}</div>
 <div class="f"><button class="ctl ${S.roles.length?"on":""}" id="bRole" aria-expanded="${S.pop==="role"}" aria-haspopup="true">Rol ${S.roles.length?`<span class="cnt">${S.roles.length}</span>`:""} ▾</button>
 ${S.pop==="role"?`<div class="pop" data-k="role" role="group" aria-label="Rol del actor">${ROLES.map(k=>`<label><input type="checkbox" id="role-${k}" value="${k}" ${S.roles.includes(k)?"checked":""}>${k}</label>`).join("")}</div>`:""}</div>
 <select class="ctl" id="fEnt" aria-label="Tipo de entidad"><option value="">Entidad: todas</option>${Object.entries(ENT).map(([k,v])=>`<option value="${k}" ${S.ent===k?"selected":""}>${v}</option>`).join("")}</select>
 <input class="ctl" id="fEid" ${S.ent?"":"disabled"} inputmode="numeric" placeholder="ID de entidad" aria-label="ID de entidad" value="${esc(S.eid)}" style="width:130px">
 <input class="ctl" id="fActor" placeholder="Actor" aria-label="Actor" value="${esc(S.actor)}" style="width:160px">
 <div class="dates"><input class="ctl" type="date" id="fFrom" aria-label="Desde" value="${S.from}"> a <input class="ctl" type="date" id="fTo" aria-label="Hasta" value="${S.to}"></div>
 <span class="sp"></span>
 ${hasF()?`<button class="cta" id="clear">Limpiar filtros</button>`:""}</div>`}
function render(){
 $("#crumb").textContent=S.role==="dir"?"Configuración › Auditoría":"Plataforma › Auditoría";
 const b=$("#body");let h="";
 const keepFocus=document.activeElement&&document.activeElement.id;
 if(S.st==="denied"){b.innerHTML=`<div class="tbl"><div class="state" role="alert"><div class="ic" aria-hidden="true">!</div><h2>No tenés acceso a esta pantalla</h2><p>La auditoría está disponible solo para ${S.role==="dir"?"Dirección":"el dueño de la plataforma"}.</p></div></div>`;return}
 if(S.st==="error"){b.innerHTML=`<div class="tbl"><div class="state err" role="alert"><div class="ic" aria-hidden="true">!</div><h2>No pudimos cargar la auditoría</h2><p>Revisá tu conexión e intentá de nuevo.</p><button class="cta" id="retry">Reintentar</button></div></div>`;return}
 if(S.st==="load"){b.innerHTML=`<div class="tbl" role="status" aria-busy="true" aria-label="Cargando auditoría">${Array.from({length:7},()=>`<div style="display:grid;grid-template-columns:110px 1.2fr 1.4fr 1fr 1fr;gap:16px;padding:18px 14px;border-bottom:1px solid var(--border)"><div class="sk"></div><div class="sk"></div><div class="sk"></div><div class="sk"></div><div class="sk"></div></div>`).join("")}</div>`;return}
 if(S.st==="empty"){b.innerHTML=`<div class="tbl"><div class="state"><div class="ic">☰</div><h2>Todavía no hay actividad registrada</h2><p>Las bajas, cambios de comisión, reseteos de clave e importaciones van a aparecer acá.</p></div></div>`;return}
 const all=filtered(),pages=Math.max(1,Math.ceil(all.length/PER));S.page=Math.min(S.page,pages);
 const rows=all.slice((S.page-1)*PER,S.page*PER);
 h=`<div class="shell">${filters()}<div class="tbl">`;
 if(!all.length)h+=`<div class="state"><div class="ic">⌕</div><h2>Ningún evento coincide</h2><p>Probá con otros filtros o quitá alguno para ver más resultados.</p></div>`;
 else h+=`<table><thead><tr><th>Fecha y hora</th><th>Actor</th><th>Rol</th><th>Acción</th><th>Entidad</th><th>Motivo</th></tr></thead><tbody>${rows.map(e=>`<tr class="card" tabindex="0" role="button" aria-haspopup="dialog" aria-label="Ver detalle: ${esc(al(e.action))}, ${esc(e.actor[0])} (${esc(e.actor[1])}), ${fd(e.at)} ${ft(e.at)}" data-id="${e.id}" ${S.sel===e.id?'data-sel="1"':''}>
 <td class="c-when t">${fd(e.at)}<small>${ft(e.at)}</small></td>
 <td class="c-actor">${esc(e.actor[0])}</td>
 <td class="c-role"><span class="pill ${rt(e.actor[1])}">${esc(e.actor[1])}</span></td>
 <td class="c-act"><span class="pill ${tone(e.action)}">${esc(al(e.action))}</span></td>
 <td class="c-ent">${ENT[e.ent]||esc(e.ent)}<span class="sub code">#${e.eid}</span></td>
 <td class="c-reason reason">${e.reason?esc(e.reason):'<span class="sub">—</span>'}</td></tr>`).join("")}</tbody></table>
 <div class="foot"><span>${all.length} ${all.length===1?"evento":"eventos"}</span><div class="pg"><button id="prev" aria-label="Página anterior" ${S.page<=1?"disabled":""}>‹</button><span>${S.page} de ${pages}</span><button id="next" aria-label="Página siguiente" ${S.page>=pages?"disabled":""}>›</button></div></div>`;
 h+=`</div></div>`;b.innerHTML=h;
 if(keepFocus){const el=document.getElementById(keepFocus);if(el){el.focus();if(el.setSelectionRange&&el.type==="text"||el.tagName==="INPUT"&&!el.type)try{el.setSelectionRange(el.value.length,el.value.length)}catch(_){}}}
}
function openSheet(id){
 const e=EV.find(x=>x.id===id);S.sel=id;
 const b=fmt(e.before),a=fmt(e.after),m=b.masked||a.masked;
 $("#sheet").innerHTML=`<div class="sh-h"><div><span class="pill ${tone(e.action)}">${esc(al(e.action))}</span><h2 id="sheetTitle">${ENT[e.ent]||esc(e.ent)} #${e.eid}</h2></div><button class="x" id="close" aria-label="Cerrar">✕</button></div>
 <div class="sh-b"><dl><dt>Fecha y hora</dt><dd class="t">${fd(e.at)} · ${ft(e.at)}</dd><dt>Actor</dt><dd>${esc(e.actor[0])}</dd><dt>Rol</dt><dd><span class="pill ${rt(e.actor[1])}">${esc(e.actor[1])}</span></dd><dt>Motivo</dt><dd>${e.reason?esc(e.reason):'<span class="sub">Sin motivo registrado</span>'}</dd></dl>
 <div class="cmp"><div class="blk"><h3>Antes</h3><pre>${b.html}</pre></div><div class="blk"><h3>Después</h3><pre>${a.html}</pre></div></div>
 ${(b.plain||a.plain)?'<div class="note">Un valor no es JSON válido: se muestra como texto.</div>':""}
 ${m?'<div class="note"><span class="mask">••••••••</span> Contraseñas, tokens y hashes se ocultan antes de mostrarse.</div>':""}</div>`;
 $("#layer").classList.add("open");$(".wrap").inert=true;document.body.style.overflow="hidden";$("#close").focus();render();
}
function closeSheet(){$(".wrap").inert=false;document.body.style.overflow="";$("#layer").classList.remove("open");const id=S.sel;S.sel=null;render();const r=document.querySelector(`tr[data-id="${id}"]`);r&&r.focus()}
document.addEventListener("click",ev=>{const t=ev.target;
 if(t.closest("#close")||t.id==="scrim")return closeSheet();
 if(t.closest("#bAct")){S.pop=S.pop==="act"?"":"act";return render()}
 if(t.closest("#bRole")){S.pop=S.pop==="role"?"":"role";return render()}
 if(S.pop&&!t.closest(".pop")){S.pop="";render()}
 if(t.closest("#clear")){Object.assign(S,{acts:[],roles:[],ent:"",eid:"",actor:"",from:"",to:"",page:1});return render()}
 if(t.closest("#retry")){S.st="load";$("#st").value="load";render();setTimeout(()=>{S.st="data";$("#st").value="data";render()},900);return}
 if(t.closest("#prev")){S.page--;return render()}if(t.closest("#next")){S.page++;return render()}
 const tr=t.closest("tr[data-id]");if(tr)openSheet(+tr.dataset.id)});
document.addEventListener("keydown",ev=>{if(ev.key==="Escape"){if($("#layer").classList.contains("open"))closeSheet();else if(S.pop){const k=S.pop;S.pop="";render();$(k==="act"?"#bAct":"#bRole").focus()}}
 if((ev.key==="Enter"||ev.key===" ")&&ev.target.matches("tr[data-id]")){ev.preventDefault();openSheet(+ev.target.dataset.id)}});
document.addEventListener("change",ev=>{const t=ev.target;
 if(t.matches(".pop input")){const v=[...document.querySelectorAll(".pop input:checked")].map(i=>i.value);if(t.closest(".pop").dataset.k==="act")S.acts=v;else S.roles=v;S.page=1;render()}
 else if(t.id==="fEnt"){S.ent=t.value;S.page=1;render()}
 else if(t.id==="fFrom"){S.from=t.value;S.page=1;render()}else if(t.id==="fTo"){S.to=t.value;S.page=1;render()}
 else if(t.id==="role"){S.role=t.value;render()}else if(t.id==="st"){S.st=t.value;render()}});
document.addEventListener("input",ev=>{const t=ev.target;if(t.id==="fEid"||t.id==="fActor"){clearTimeout(window._d);window._d=setTimeout(()=>{if(t.id==="fEid")S.eid=t.value.replace(/\D/g,"");else S.actor=t.value;S.page=1;render()},300)}});
render();
</script>

</body></html>
```
