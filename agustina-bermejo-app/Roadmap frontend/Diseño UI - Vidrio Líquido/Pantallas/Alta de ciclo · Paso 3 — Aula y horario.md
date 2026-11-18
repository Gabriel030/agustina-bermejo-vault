---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Preceptor
rol: Preceptor
archivo original: AltaCicloPaso3.dc.html
diseño: Vidrio Líquido (Dirección A)
estado: mockup aprobado, sin implementar
---

# Alta de ciclo · Paso 3 — Aula y horario

El corazón de la feature: al fijar día+horario de una comisión, la columna derecha muestra en vivo qué aulas están libres justo en ese rango. Conflicto se resuelve ahí mismo, sin salir del paso. Se saltea si la modalidad definida en el Paso 1 es Virtual.

## Preview

<iframe src="file:///Users/gabriel/Documentos%20No%20SYNC/Obsidian-vault/agustina-bermejo-app/Dise%C3%B1o%20UI%20-%20Vidrio%20L%C3%ADquido/Pantallas/html/Alta%20de%20ciclo%20%C2%B7%20Paso%203%20%E2%80%94%20Aula%20y%20horario.html" style="width:720px; height:490px; border:1px solid #ccc; border-radius:12px;"></iframe>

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
    .btn-ghost { transition: background 0.25s ease; cursor:pointer; }
    .btn-ghost:hover { background: oklch(99% 0.004 240 / 0.9); }
    .field { background:var(--surface); border:1px solid var(--border); border-radius:11px; padding:9px 12px; font-size:12.5px; font-weight:600; color:var(--ink); display:flex; align-items:center; justify-content:space-between; cursor:pointer; }
    .day-chip { width:32px; height:32px; border-radius:9px; display:flex; align-items:center; justify-content:center; font-size:11.5px; font-weight:700; border:1px solid var(--border); color:var(--ink-soft); cursor:pointer; }
    .day-chip.on { background:var(--accent); color:white; border-color:var(--accent); }
    .free-cell { border:1.5px dashed var(--border); border-radius:6px; }
    .free-cell.avail { border:1.5px solid var(--success); background:var(--success-bg); }
    .free-cell.busy { background:var(--danger-bg); border:1px solid oklch(80% 0.08 25); }
    .free-cell.picked { background:var(--accent); border-color:var(--accent); }
  </style>
</helmet>

<div class="liquid-root" style="position:relative; width:1440px; height:980px; overflow:hidden; font-family:'Manrope',sans-serif; color:var(--ink);">
  <div style="position:absolute; inset:0; background: linear-gradient(160deg, var(--bg1), var(--bg2) 55%, var(--bg3)); z-index:0;"></div>
  <div style="position:absolute; top:-160px; right:-120px; width:560px; height:560px; border-radius:50%; background: radial-gradient(circle, oklch(70% 0.12 290 / 0.35), transparent 70%); filter: blur(10px); z-index:0;"></div>

  <div style="position:relative; z-index:1; height:100%; padding:26px 56px; display:flex; flex-direction:column; gap:14px;">

    <div class="back"><svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.3" stroke-linecap="round" stroke-linejoin="round"><path d="M15 18l-6-6 6-6"/></svg> Volver a Profesores</div>

    <div style="display:flex; align-items:flex-end; justify-content:space-between;">
      <div>
        <div style="font-family:'Sora',sans-serif; font-weight:700; font-size:22px; letter-spacing:-0.015em;">Alta de ciclo — 2do cuatrimestre 2026</div>
        <div style="color:var(--ink-soft); font-size:13px; margin-top:2px;">Paso 3 de 3 &middot; Asigná aula, día y horario a cada comisión</div>
      </div>
      <div style="display:flex; align-items:center; gap:0;">
        <div style="display:flex; align-items:center; gap:8px;"><div style="width:24px; height:24px; border-radius:50%; background:var(--success); color:white; display:flex; align-items:center; justify-content:center;"><svg width="11" height="11" viewBox="0 0 24 24" fill="none" stroke="white" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"><path d="M5 12l4 4 10-10"/></svg></div><span style="font-weight:600; font-size:12px; color:var(--ink-soft);">Materias</span></div>
        <div style="width:40px; height:2px; background:var(--success); margin:0 8px;"></div>
        <div style="display:flex; align-items:center; gap:8px;"><div style="width:24px; height:24px; border-radius:50%; background:var(--success); color:white; display:flex; align-items:center; justify-content:center;"><svg width="11" height="11" viewBox="0 0 24 24" fill="none" stroke="white" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"><path d="M5 12l4 4 10-10"/></svg></div><span style="font-weight:600; font-size:12px; color:var(--ink-soft);">Profesores</span></div>
        <div style="width:40px; height:2px; background:var(--success); margin:0 8px;"></div>
        <div style="display:flex; align-items:center; gap:8px;"><div style="width:24px; height:24px; border-radius:50%; background:var(--accent); color:white; display:flex; align-items:center; justify-content:center; font-weight:700; font-size:11px;">3</div><span style="font-weight:700; font-size:12px;">Aula y horario</span></div>
      </div>
    </div>

    <div style="display:flex; gap:16px; flex:1; min-height:0;">

      <div class="card" style="width:340px; flex-shrink:0; padding:18px; display:flex; flex-direction:column; gap:14px; overflow-y:auto;">
        <div style="font-weight:700; font-size:12.5px; color:var(--ink-faint); text-transform:uppercase; letter-spacing:0.03em;">Comisión seleccionada</div>
        <div style="font-weight:700; font-size:15px;">Redes II <span style="color:var(--ink-faint); font-weight:600; font-size:12.5px;">&middot; Com. A &middot; Castillo</span></div>

        <div>
          <div style="font-size:11.5px; font-weight:700; color:var(--ink-soft); margin-bottom:6px;">Día</div>
          <div style="display:flex; gap:6px;">
            <div class="day-chip">Lu</div><div class="day-chip">Ma</div><div class="day-chip on">Mi</div><div class="day-chip">Ju</div><div class="day-chip">Vi</div>
          </div>
        </div>
        <div style="display:flex; gap:10px;">
          <div style="flex:1;"><div style="font-size:11.5px; font-weight:700; color:var(--ink-soft); margin-bottom:6px;">Desde</div><div class="field">19:00</div></div>
          <div style="flex:1;"><div style="font-size:11.5px; font-weight:700; color:var(--ink-soft); margin-bottom:6px;">Hasta</div><div class="field">22:00</div></div>
        </div>
        <div>
          <div style="font-size:11.5px; font-weight:700; color:var(--ink-soft); margin-bottom:6px;">Aula</div>
          <div class="field" style="border-color:var(--danger); color:var(--danger); font-weight:700;">Aula 3 (ocupada) <svg width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.3" stroke-linecap="round" stroke-linejoin="round"><path d="M6 9l6 6 6-6"/></svg></div>
        </div>

        <div style="display:flex; align-items:flex-start; gap:8px; background:var(--danger-bg); border:1px solid oklch(80% 0.08 25); border-radius:12px; padding:10px 12px;">
          <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round" style="color:var(--danger); flex-shrink:0; margin-top:1px;"><circle cx="12" cy="12" r="9"/><path d="M12 8v5M12 16h.01"/></svg>
          <div style="font-size:11.5px; color:var(--danger); font-weight:600; line-height:1.4;">Aula 3 ya está tomada Miércoles 19–22 por <b>Base de Datos · Com. B</b>. Elegí otra aula u otro horario — abajo se ven las libres en ese mismo rango.</div>
        </div>

        <div style="flex:1;"></div>
        <div style="font-size:11px; color:var(--ink-faint);">4 de 5 comisiones ya tienen aula y horario asignado.</div>
      </div>

      <div class="card" style="flex:1; padding:18px 20px; display:flex; flex-direction:column; min-height:0;">
        <div style="display:flex; align-items:center; justify-content:space-between; margin-bottom:10px;">
          <div style="font-weight:700; font-size:13px;">Aulas libres &middot; Miércoles 19–22</div>
          <div style="font-size:11px; color:var(--ink-faint); display:flex; align-items:center; gap:14px;">
            <span style="display:flex; align-items:center; gap:5px;"><span style="width:8px;height:8px;border-radius:3px;background:var(--success-bg); border:1.5px solid var(--success);"></span>Libre ahora</span>
            <span style="display:flex; align-items:center; gap:5px;"><span style="width:8px;height:8px;border-radius:3px;background:var(--danger-bg); border:1px solid oklch(80% 0.08 25);"></span>Ocupada</span>
          </div>
        </div>

        <div style="display:grid; grid-template-columns: 130px 1fr; gap:8px; flex:1; min-height:0;">
          <div style="display:flex; flex-direction:column; gap:8px; justify-content:flex-start; padding-top:4px;">
            <div style="font-size:12px; font-weight:700; padding:9px 0;">Aula 1 <span style="color:var(--ink-faint); font-weight:500;">cap. 25</span></div>
            <div style="font-size:12px; font-weight:700; padding:9px 0;">Aula 2 <span style="color:var(--ink-faint); font-weight:500;">cap. 25</span></div>
            <div style="font-size:12px; font-weight:700; padding:9px 0;">Aula 3 <span style="color:var(--ink-faint); font-weight:500;">cap. 30</span></div>
            <div style="font-size:12px; font-weight:700; padding:9px 0;">Laboratorio <span style="color:var(--ink-faint); font-weight:500;">cap. 20</span></div>
          </div>
          <div style="display:flex; flex-direction:column; gap:8px; justify-content:flex-start;">
            <div class="free-cell avail" style="padding:9px 12px; font-size:11.5px; font-weight:700; color:var(--success); display:flex; align-items:center; gap:6px; cursor:pointer;"><svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round"><path d="M5 12l4 4 10-10"/></svg>Libre — usar esta aula</div>
            <div class="free-cell avail" style="padding:9px 12px; font-size:11.5px; font-weight:700; color:var(--success); display:flex; align-items:center; gap:6px; cursor:pointer;"><svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round"><path d="M5 12l4 4 10-10"/></svg>Libre — usar esta aula</div>
            <div class="free-cell busy picked" style="padding:9px 12px; font-size:11.5px; font-weight:700; color:white;">Base de Datos · Com. B (seleccionada, en conflicto)</div>
            <div class="free-cell busy" style="padding:9px 12px; font-size:11.5px; font-weight:700; color:var(--danger);">Inglés Técnico II · Com. A</div>
          </div>
        </div>

        <div style="margin-top:14px; padding-top:14px; border-top:1px solid var(--border);">
          <div style="font-size:12px; font-weight:700; color:var(--ink-soft); margin-bottom:8px;">Comisiones de este ciclo &middot; estado</div>
          <div style="display:flex; flex-wrap:wrap; gap:8px;">
            <div style="display:flex; align-items:center; gap:6px; background:var(--success-bg); color:var(--success); font-size:11.5px; font-weight:700; padding:6px 12px; border-radius:100px;"><svg width="11" height="11" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"><path d="M5 12l4 4 10-10"/></svg>Programación II · A</div>
            <div style="display:flex; align-items:center; gap:6px; background:var(--success-bg); color:var(--success); font-size:11.5px; font-weight:700; padding:6px 12px; border-radius:100px;"><svg width="11" height="11" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"><path d="M5 12l4 4 10-10"/></svg>Programación II · B</div>
            <div style="display:flex; align-items:center; gap:6px; background:var(--success-bg); color:var(--success); font-size:11.5px; font-weight:700; padding:6px 12px; border-radius:100px;"><svg width="11" height="11" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"><path d="M5 12l4 4 10-10"/></svg>Base de Datos · B</div>
            <div style="display:flex; align-items:center; gap:6px; background:var(--success-bg); color:var(--success); font-size:11.5px; font-weight:700; padding:6px 12px; border-radius:100px;"><svg width="11" height="11" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"><path d="M5 12l4 4 10-10"/></svg>Sistemas Operativos · A</div>
            <div style="display:flex; align-items:center; gap:6px; background:var(--danger-bg); color:var(--danger); font-size:11.5px; font-weight:700; padding:6px 12px; border-radius:100px;"><svg width="11" height="11" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.3" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="9"/><path d="M12 8v5M12 16h.01"/></svg>Redes II · A — conflicto</div>
          </div>
        </div>
      </div>
    </div>

    <div style="display:flex; align-items:center; justify-content:space-between; gap:12px;">
      <div class="btn-ghost" style="border:1px solid var(--border); color:var(--ink-soft); font-weight:700; font-size:13px; padding:11px 20px; border-radius:13px;">Atrás</div>
      <div class="btn" style="background:oklch(72% 0.02 260 / 0.5); color:white; font-weight:700; font-size:13px; padding:11px 24px; border-radius:13px; display:flex; align-items:center; gap:8px; opacity:0.6; cursor:not-allowed;">
        Enviar a aprobación
        <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.3" stroke-linecap="round" stroke-linejoin="round"><path d="M9 6l6 6-6 6"/></svg>
      </div>
    </div>

  </div>
</div>
</x-dc>
</body>
</html>

```
