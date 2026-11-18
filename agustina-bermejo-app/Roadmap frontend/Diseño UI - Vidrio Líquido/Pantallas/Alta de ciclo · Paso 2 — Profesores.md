---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Preceptor
rol: Preceptor
archivo original: AltaCicloPaso2.dc.html
diseño: Vidrio Líquido (Dirección A)
estado: mockup aprobado, sin implementar
---

# Alta de ciclo · Paso 2 — Profesores

Titular obligatorio por comisión (adjunto opcional) antes de poder avanzar — mapea a SubjectSectionInstructor con roles LEAD/ASSISTANT, ya existe el modelo, falta el flujo de carga en lote.

## Preview

<iframe src="file:///Users/gabriel/Documentos%20No%20SYNC/Obsidian-vault/agustina-bermejo-app/Dise%C3%B1o%20UI%20-%20Vidrio%20L%C3%ADquido/Pantallas/html/Alta%20de%20ciclo%20%C2%B7%20Paso%202%20%E2%80%94%20Profesores.html" style="width:720px; height:490px; border:1px solid #ccc; border-radius:12px;"></iframe>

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
  </style>
</helmet>

<div class="liquid-root" style="position:relative; width:1440px; height:980px; overflow:hidden; font-family:'Manrope',sans-serif; color:var(--ink);">
  <div style="position:absolute; inset:0; background: linear-gradient(160deg, var(--bg1), var(--bg2) 55%, var(--bg3)); z-index:0;"></div>
  <div style="position:absolute; top:-160px; right:-120px; width:560px; height:560px; border-radius:50%; background: radial-gradient(circle, oklch(70% 0.12 290 / 0.35), transparent 70%); filter: blur(10px); z-index:0;"></div>

  <div style="position:relative; z-index:1; height:100%; padding:28px 64px; display:flex; flex-direction:column; gap:18px; max-width:1000px; margin:0 auto;">

    <div class="back"><svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.3" stroke-linecap="round" stroke-linejoin="round"><path d="M15 18l-6-6 6-6"/></svg> Volver a Materias</div>

    <div>
      <div style="font-family:'Sora',sans-serif; font-weight:700; font-size:23px; letter-spacing:-0.015em;">Alta de ciclo — 2do cuatrimestre 2026</div>
      <div style="color:var(--ink-soft); font-size:13.5px; margin-top:2px;">Paso 2 de 3 &middot; Asigná un docente titular a cada comisión</div>
    </div>

    <div style="display:flex; align-items:center; gap:0;">
      <div style="display:flex; align-items:center; gap:9px;"><div style="width:26px; height:26px; border-radius:50%; background:var(--success); color:white; display:flex; align-items:center; justify-content:center;"><svg width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="white" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"><path d="M5 12l4 4 10-10"/></svg></div><span style="font-weight:700; font-size:12.5px; color:var(--ink-soft);">Materias</span></div>
      <div style="width:56px; height:2px; background:var(--success); margin:0 10px;"></div>
      <div style="display:flex; align-items:center; gap:9px;"><div style="width:26px; height:26px; border-radius:50%; background:var(--accent); color:white; display:flex; align-items:center; justify-content:center; font-weight:700; font-size:12px;">2</div><span style="font-weight:700; font-size:12.5px;">Profesores</span></div>
      <div style="width:56px; height:2px; background:var(--border); margin:0 10px;"></div>
      <div style="display:flex; align-items:center; gap:9px;"><div style="width:26px; height:26px; border-radius:50%; background:var(--neutral-bg); color:var(--ink-faint); display:flex; align-items:center; justify-content:center; font-weight:700; font-size:12px;">3</div><span style="font-weight:600; font-size:12.5px; color:var(--ink-faint);">Aula y horario</span></div>
    </div>

    <div class="card" style="flex:1; padding:18px 22px; display:flex; flex-direction:column; min-height:0;">
      <div style="display:grid; grid-template-columns: 1.6fr 1fr 1fr; gap:10px; padding:0 12px 10px; font-size:11px; font-weight:700; color:var(--ink-faint); text-transform:uppercase; letter-spacing:0.03em;">
        <div>Comisión</div><div>Titular</div><div>Adjunto (opcional)</div>
      </div>

      <div style="display:flex; flex-direction:column; gap:8px; overflow-y:auto;">

        <div style="display:grid; grid-template-columns: 1.6fr 1fr 1fr; gap:10px; align-items:center; padding:11px 12px; border-radius:13px; background:oklch(99% 0.004 240 / 0.4);">
          <div><div style="font-weight:700; font-size:13px;">Programación II <span style="color:var(--ink-faint); font-weight:600;">&middot; Com. A</span></div></div>
          <div class="field">Fernández, Lucía <svg width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.3" stroke-linecap="round" stroke-linejoin="round" style="color:var(--ink-faint);"><path d="M6 9l6 6 6-6"/></svg></div>
          <div class="field" style="color:var(--ink-faint); font-weight:500;">Sin asignar <svg width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.3" stroke-linecap="round" stroke-linejoin="round" style="color:var(--ink-faint);"><path d="M6 9l6 6 6-6"/></svg></div>
        </div>

        <div style="display:grid; grid-template-columns: 1.6fr 1fr 1fr; gap:10px; align-items:center; padding:11px 12px; border-radius:13px; background:oklch(99% 0.004 240 / 0.4);">
          <div><div style="font-weight:700; font-size:13px;">Programación II <span style="color:var(--ink-faint); font-weight:600;">&middot; Com. B</span></div></div>
          <div class="field">Ibáñez, Martín <svg width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.3" stroke-linecap="round" stroke-linejoin="round" style="color:var(--ink-faint);"><path d="M6 9l6 6 6-6"/></svg></div>
          <div class="field" style="color:var(--ink-faint); font-weight:500;">Sin asignar <svg width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.3" stroke-linecap="round" stroke-linejoin="round" style="color:var(--ink-faint);"><path d="M6 9l6 6 6-6"/></svg></div>
        </div>

        <div style="display:grid; grid-template-columns: 1.6fr 1fr 1fr; gap:10px; align-items:center; padding:11px 12px; border-radius:13px; background:var(--warning-bg); border:1px solid oklch(85% 0.08 78);">
          <div><div style="font-weight:700; font-size:13px;">Redes II <span style="color:var(--ink-faint); font-weight:600;">&middot; Com. A</span></div></div>
          <div class="field" style="border-color:var(--warning); color:var(--warning); font-weight:700;">Elegir docente <svg width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.3" stroke-linecap="round" stroke-linejoin="round"><path d="M6 9l6 6 6-6"/></svg></div>
          <div class="field" style="color:var(--ink-faint); font-weight:500;">Sin asignar <svg width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.3" stroke-linecap="round" stroke-linejoin="round" style="color:var(--ink-faint);"><path d="M6 9l6 6 6-6"/></svg></div>
        </div>

        <div style="display:grid; grid-template-columns: 1.6fr 1fr 1fr; gap:10px; align-items:center; padding:11px 12px; border-radius:13px; background:oklch(99% 0.004 240 / 0.4);">
          <div><div style="font-weight:700; font-size:13px;">Base de Datos <span style="color:var(--ink-faint); font-weight:600;">&middot; Com. B</span></div></div>
          <div class="field">Nardelli, Sofía <svg width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.3" stroke-linecap="round" stroke-linejoin="round" style="color:var(--ink-faint);"><path d="M6 9l6 6 6-6"/></svg></div>
          <div class="field" style="color:var(--ink-faint); font-weight:500;">Sin asignar <svg width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.3" stroke-linecap="round" stroke-linejoin="round" style="color:var(--ink-faint);"><path d="M6 9l6 6 6-6"/></svg></div>
        </div>

        <div style="display:grid; grid-template-columns: 1.6fr 1fr 1fr; gap:10px; align-items:center; padding:11px 12px; border-radius:13px; background:oklch(99% 0.004 240 / 0.4);">
          <div><div style="font-weight:700; font-size:13px;">Sistemas Operativos <span style="color:var(--ink-faint); font-weight:600;">&middot; Com. A</span></div></div>
          <div class="field">Castillo, Diego <svg width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.3" stroke-linecap="round" stroke-linejoin="round" style="color:var(--ink-faint);"><path d="M6 9l6 6 6-6"/></svg></div>
          <div class="field" style="color:var(--ink-faint); font-weight:500;">Sin asignar <svg width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.3" stroke-linecap="round" stroke-linejoin="round" style="color:var(--ink-faint);"><path d="M6 9l6 6 6-6"/></svg></div>
        </div>

      </div>

      <div style="display:flex; align-items:center; gap:8px; padding-top:12px; margin-top:4px; border-top:1px solid var(--border);">
        <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round" style="color:var(--warning); flex-shrink:0;"><path d="M12 9v4M12 17h.01"/><circle cx="12" cy="12" r="9"/></svg>
        <div style="font-size:12px; color:var(--warning); font-weight:600;">Redes II · Com. A todavía no tiene titular — no vas a poder avanzar al paso 3 hasta asignarlo.</div>
      </div>
    </div>

    <div style="display:flex; align-items:center; justify-content:space-between; gap:12px; padding-top:2px;">
      <div class="btn-ghost" style="border:1px solid var(--border); color:var(--ink-soft); font-weight:700; font-size:13px; padding:12px 22px; border-radius:13px;">Atrás</div>
      <div class="btn" style="background:oklch(72% 0.02 260 / 0.5); color:white; font-weight:700; font-size:13px; padding:12px 26px; border-radius:13px; display:flex; align-items:center; gap:8px; opacity:0.6; cursor:not-allowed;">
        Siguiente: Aula y horario
        <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.3" stroke-linecap="round" stroke-linejoin="round"><path d="M9 6l6 6-6 6"/></svg>
      </div>
    </div>

  </div>
</div>
</x-dc>
</body>
</html>

```
