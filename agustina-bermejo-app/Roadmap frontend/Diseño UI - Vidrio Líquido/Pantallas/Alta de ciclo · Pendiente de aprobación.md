---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Preceptor
rol: Preceptor
archivo original: AltaCicloResumen.dc.html
diseño: Vidrio Líquido (Dirección A)
estado: mockup aprobado, sin implementar
---

# Alta de ciclo · Pendiente de aprobación

Al terminar el paso 3 (o el paso 2 si es Virtual), el ciclo completo (no cada comisión suelta) queda en un estado nuevo de aprobación — RF-DI-02 hoy no tiene este flujo, es feature nueva. La fecha de apertura de inscripciones NO es nueva: reutiliza Term.enrollmentStart, ya validado por fecha en el backend.

## Preview

<iframe src="file:///Users/gabriel/Documentos%20No%20SYNC/Obsidian-vault/agustina-bermejo-app/Dise%C3%B1o%20UI%20-%20Vidrio%20L%C3%ADquido/Pantallas/html/Alta%20de%20ciclo%20%C2%B7%20Pendiente%20de%20aprobaci%C3%B3n.html" style="width:720px; height:490px; border:1px solid #ccc; border-radius:12px;"></iframe>

## Código fuente (.dc.html)

```html
<!doctype html>
<html>
<head>
  <meta charset="utf-8">
  <script src="./support.js"></script>
</head>
<body>
<x-dc>
<helmet>
  <link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Sora:wght@500;600;700&family=Manrope:wght@400;500;600;700&display=swap">
  <style>
    * { box-sizing: border-box; }
    body { margin: 0; font-family: 'Manrope', system-ui, sans-serif; }
    .liquid-root {
      --bg1: oklch(96% 0.015 240); --bg2: oklch(92% 0.03 255); --bg3: oklch(94% 0.03 200);
      --surface: oklch(99% 0.004 240 / 0.62); --border: oklch(92% 0.015 240 / 0.7);
      --ink: oklch(26% 0.035 260); --ink-soft: oklch(46% 0.025 260); --ink-faint: oklch(62% 0.02 260);
      --accent: oklch(62% 0.135 225); --accent-2: oklch(64% 0.13 292); --accent-soft: oklch(93% 0.045 225);
      --success: oklch(64% 0.12 155); --success-bg: oklch(94% 0.05 155);
      --warning: oklch(72% 0.14 78); --warning-bg: oklch(95% 0.06 78);
      --danger: oklch(62% 0.16 25); --danger-bg: oklch(94% 0.06 25);
      --neutral-bg: oklch(93% 0.008 260); --neutral-ink: oklch(45% 0.008 260);
    }
    a { color: var(--accent); }
    .card { background: var(--surface); backdrop-filter: blur(22px) saturate(160%); -webkit-backdrop-filter: blur(22px) saturate(160%); border: 1px solid var(--border); border-radius: 22px; box-shadow: 0 1px 2px oklch(30% 0.03 260 / 0.04), 0 12px 32px -12px oklch(30% 0.05 260 / 0.18); }
    .back { display:flex; align-items:center; gap:7px; color:var(--ink-soft); font-weight:600; font-size:13px; cursor:pointer; transition:color 0.25s ease; }
    .back:hover { color:var(--accent); }
    .btn { transition: transform 0.3s cubic-bezier(0.22,1,0.36,1); cursor:pointer; }
    .btn:hover { transform: translateY(-2px) scale(1.02); }
  </style>
</helmet>

<div class="liquid-root" style="position:relative; width:1440px; height:980px; overflow:hidden; font-family:'Manrope',sans-serif; color:var(--ink);">
  <div style="position:absolute; inset:0; background: linear-gradient(160deg, var(--bg1), var(--bg2) 55%, var(--bg3)); z-index:0;"></div>
  <div style="position:absolute; top:-160px; right:-120px; width:560px; height:560px; border-radius:50%; background: radial-gradient(circle, oklch(70% 0.12 290 / 0.35), transparent 70%); filter: blur(10px); z-index:0;"></div>

  <div style="position:relative; z-index:1; height:100%; padding:28px 64px; display:flex; flex-direction:column; gap:18px; max-width:920px; margin:0 auto;">

    <div class="back"><svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.3" stroke-linecap="round" stroke-linejoin="round"><path d="M15 18l-6-6 6-6"/></svg> Volver a Oferta académica</div>

    <div class="card" style="padding:28px 32px; display:flex; align-items:center; gap:18px; background:var(--warning-bg); border-color:oklch(85% 0.08 78);">
      <div style="width:52px; height:52px; border-radius:16px; background:var(--warning); display:flex; align-items:center; justify-content:center; flex-shrink:0;">
        <svg width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="white" stroke-width="2.3" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="9"/><path d="M12 7v6l4 2"/></svg>
      </div>
      <div>
        <div style="font-family:'Sora',sans-serif; font-weight:700; font-size:19px;">Ciclo enviado — pendiente de aprobación</div>
        <div style="font-size:13.5px; color:var(--ink-soft); margin-top:2px;">Tecnicatura en Programación · 2do cuatrimestre 2026. El Director tiene que aprobarlo antes de que las inscripciones se habiliten.</div>
      </div>
    </div>

    <div class="card" style="padding:22px 26px; display:flex; flex-direction:column; gap:14px;">
      <div style="display:flex; align-items:center; justify-content:space-between;">
        <div style="font-weight:700; font-size:14px;">Resumen del ciclo</div>
        <div style="font-size:12px; color:var(--ink-faint); font-weight:600;">5 comisiones &middot; 4 materias &middot; 4 aulas</div>
      </div>

      <div style="display:grid; grid-template-columns: 1.4fr 1fr 1.3fr 1fr; gap:10px; padding:0 4px 4px; font-size:10.5px; font-weight:700; color:var(--ink-faint); text-transform:uppercase; letter-spacing:0.03em; border-bottom:1px solid var(--border);">
        <div style="padding-bottom:8px;">Comisión</div><div style="padding-bottom:8px;">Docente</div><div style="padding-bottom:8px;">Día y horario</div><div style="padding-bottom:8px;">Aula</div>
      </div>

      <div style="display:flex; flex-direction:column; gap:2px;">
        <div style="display:grid; grid-template-columns: 1.4fr 1fr 1.3fr 1fr; gap:10px; padding:9px 4px; font-size:12.5px; align-items:center;">
          <div style="font-weight:700;">Programación II · A</div><div style="color:var(--ink-soft);">Fernández</div><div style="color:var(--ink-soft);">Lu / Mi 18–21</div><div style="color:var(--ink-soft);">Aula 3</div>
        </div>
        <div style="display:grid; grid-template-columns: 1.4fr 1fr 1.3fr 1fr; gap:10px; padding:9px 4px; font-size:12.5px; align-items:center;">
          <div style="font-weight:700;">Programación II · B</div><div style="color:var(--ink-soft);">Ibáñez</div><div style="color:var(--ink-soft);">Lu / Mi 18–21</div><div style="color:var(--ink-soft);">Laboratorio</div>
        </div>
        <div style="display:grid; grid-template-columns: 1.4fr 1fr 1.3fr 1fr; gap:10px; padding:9px 4px; font-size:12.5px; align-items:center;">
          <div style="font-weight:700;">Redes II · A</div><div style="color:var(--ink-soft);">Castillo</div><div style="color:var(--ink-soft);">Mi 19–22</div><div style="color:var(--ink-soft);">Aula 1</div>
        </div>
        <div style="display:grid; grid-template-columns: 1.4fr 1fr 1.3fr 1fr; gap:10px; padding:9px 4px; font-size:12.5px; align-items:center;">
          <div style="font-weight:700;">Base de Datos · B</div><div style="color:var(--ink-soft);">Nardelli</div><div style="color:var(--ink-soft);">Mi 19–22</div><div style="color:var(--ink-soft);">Aula 2</div>
        </div>
        <div style="display:grid; grid-template-columns: 1.4fr 1fr 1.3fr 1fr; gap:10px; padding:9px 4px; font-size:12.5px; align-items:center;">
          <div style="font-weight:700;">Sistemas Operativos · A</div><div style="color:var(--ink-soft);">Castillo</div><div style="color:var(--ink-soft);">Ma / Ju 14–16</div><div style="color:var(--ink-soft);">Aula 3</div>
        </div>
      </div>
    </div>

    <div class="card" style="padding:20px 24px; display:flex; flex-direction:column; gap:12px;">
      <div style="font-weight:700; font-size:14px;">Cuándo se abren las inscripciones</div>
      <div style="display:flex; align-items:center; gap:14px;">
        <div style="width:40px; height:40px; border-radius:13px; background:var(--accent-soft); display:flex; align-items:center; justify-content:center; flex-shrink:0;">
          <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="var(--accent)" stroke-width="2.1" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="4.5" width="18" height="16" rx="3"/><path d="M8 3v3M16 3v3"/></svg>
        </div>
        <div style="font-size:13px; color:var(--ink-soft); line-height:1.5;">Ya definido en el período <b style="color:var(--ink);">2do cuatrimestre 2026</b>: inscripciones del <b style="color:var(--ink);">2 al 14 de marzo de 2026</b>. No hace falta nada extra acá — apenas el Director apruebe el ciclo, se van a abrir solas ese día para las 5 comisiones de arriba.</div>
      </div>
    </div>

    <div style="display:flex; align-items:center; justify-content:flex-end; gap:12px;">
      <div class="btn" style="background:linear-gradient(135deg, var(--accent), var(--accent-2)); color:white; font-weight:700; font-size:13px; padding:12px 26px; border-radius:13px;">Ir a Oferta académica</div>
    </div>

  </div>
</div>
</x-dc>
</body>
</html>

```
