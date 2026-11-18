---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Preceptor
rol: Preceptor
archivo original: PreceptorOfertaAcademica.dc.html
diseño: Vidrio Líquido (Dirección A)
estado: mockup aprobado, sin implementar
---

# Preceptor · Oferta académica (bandeja de ciclos)

Pantalla principal de oferta académica: bandeja de ciclos por carrera/curso con estado (Pendiente de aprobación / Aprobado · En curso / Cerrado), tabs Carreras/Cursos, y link a ciclos anteriores. Clickear una fila de Carreras lleva al Detalle de carrera; una fila de Cursos lleva al Detalle de curso (destinos distintos). Requiere una entidad ciclo/estado nueva, no existe hoy en el backend.

## Preview

<iframe src="file:///Users/gabriel/Documentos%20No%20SYNC/Obsidian-vault/agustina-bermejo-app/Dise%C3%B1o%20UI%20-%20Vidrio%20L%C3%ADquido/Pantallas/html/Preceptor%20%C2%B7%20Oferta%20acad%C3%A9mica%20%28bandeja%20de%20ciclos%29.html" style="width:720px; height:490px; border:1px solid #ccc; border-radius:12px;"></iframe>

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
    .navitem { transition: background 0.35s cubic-bezier(0.22,1,0.36,1), color 0.35s cubic-bezier(0.22,1,0.36,1), transform 0.35s cubic-bezier(0.22,1,0.36,1); }
    .navitem:hover { transform: translateX(3px); }
    .bell { transition: transform 0.25s cubic-bezier(0.22,1,0.36,1), background 0.25s ease; cursor:pointer; }
    .bell:hover { transform: scale(1.06); background: oklch(99% 0.004 240 / 0.9) !important; }
    .btn { transition: transform 0.3s cubic-bezier(0.22,1,0.36,1); cursor:pointer; }
    .btn:hover { transform: translateY(-2px) scale(1.02); }
    .btn-ghost { transition: background 0.25s ease; cursor:pointer; }
    .btn-ghost:hover { background: oklch(99% 0.004 240 / 0.9); }
    .row { transition: background 0.25s ease, transform 0.25s ease; cursor:pointer; }
    .row:hover { background: oklch(99% 0.004 240 / 0.55); }
    .row:hover .chev { transform: translateX(3px); }
    .chev { transition: transform 0.25s ease; }
    .badge { display:inline-flex; align-items:center; gap:6px; font-size:11.5px; font-weight:700; padding:5px 12px; border-radius:100px; }
  </style>
</helmet>

<div class="liquid-root" style="position:relative; width:1440px; height:980px; overflow:hidden; font-family:'Manrope',sans-serif; color:var(--ink);">
  <div style="position:absolute; inset:0; background: linear-gradient(160deg, var(--bg1), var(--bg2) 55%, var(--bg3)); z-index:0;"></div>
  <div style="position:absolute; top:-160px; right:-120px; width:560px; height:560px; border-radius:50%; background: radial-gradient(circle, oklch(70% 0.12 290 / 0.35), transparent 70%); filter: blur(10px); z-index:0;"></div>
  <div style="position:absolute; bottom:-200px; left:220px; width:640px; height:640px; border-radius:50%; background: radial-gradient(circle, oklch(75% 0.1 200 / 0.3), transparent 70%); filter: blur(10px); z-index:0;"></div>

  <div style="position:relative; z-index:1; display:flex; height:100%; padding:20px; gap:20px;">

    <div class="card" style="width:232px; flex-shrink:0; display:flex; flex-direction:column; padding:24px 18px;">
      <div style="display:flex; align-items:center; gap:10px; padding:0 8px 24px;">
        <div style="width:34px; height:34px; border-radius:11px; background:linear-gradient(135deg, var(--accent), var(--accent-2)); display:flex; align-items:center; justify-content:center; color:white; font-family:'Sora',sans-serif; font-weight:700; font-size:15px;">AB</div>
        <div style="font-family:'Sora',sans-serif; font-weight:600; font-size:15px; letter-spacing:-0.01em;">Agustina Bermejo</div>
      </div>
      <div style="display:flex; flex-direction:column; gap:2px;">
        <div class="navitem" style="display:flex; align-items:center; gap:12px; padding:11px 14px; border-radius:14px; color:var(--ink-soft); font-weight:500; font-size:14px; cursor:pointer;">
          <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"><path d="M3 11l9-7 9 7"/><path d="M5 10v9a1 1 0 0 0 1 1h4v-6h4v6h4a1 1 0 0 0 1-1v-9"/></svg>
          Inicio
        </div>
        <div class="navitem" style="display:flex; align-items:center; gap:12px; padding:11px 14px; border-radius:14px; color:var(--ink-soft); font-weight:500; font-size:14px; cursor:pointer;">
          <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"><path d="M17 21v-2a4 4 0 0 0-4-4H7a4 4 0 0 0-4 4v2"/><circle cx="10" cy="7" r="4"/></svg>
          Alumnos
        </div>
        <div class="navitem" style="display:flex; align-items:center; gap:12px; padding:11px 14px; border-radius:14px; background:linear-gradient(135deg, var(--accent-soft), oklch(93% 0.03 290 / 0.5)); color:var(--accent); font-weight:600; font-size:14px;">
          <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="4" width="18" height="17" rx="2.5"/><path d="M3 9h18"/><path d="M8 3v3M16 3v3"/></svg>
          Oferta académica
        </div>
        <div class="navitem" style="display:flex; align-items:center; gap:12px; padding:11px 14px; border-radius:14px; color:var(--ink-soft); font-weight:500; font-size:14px; cursor:pointer;">
          <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"><path d="M9 3h6l1 3h3v3H5V6h3z"/><path d="M6 9v9a2 2 0 0 0 2 2h8a2 2 0 0 0 2-2V9"/><path d="M9 13h6M9 16.5h6"/></svg>
          Mesas de examen
        </div>
        <div class="navitem" style="display:flex; align-items:center; gap:12px; padding:11px 14px; border-radius:14px; color:var(--ink-soft); font-weight:500; font-size:14px; cursor:pointer;">
          <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="4.5" width="18" height="16" rx="3"/><path d="M8 3v3M16 3v3"/></svg>
          Períodos
        </div>
      </div>
      <div style="flex:1;"></div>
      <div class="navitem" style="display:flex; align-items:center; gap:12px; padding:11px 14px; border-radius:14px; color:var(--ink-faint); font-weight:500; font-size:14px; cursor:pointer;">
        <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"><path d="M9 21H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h4"/><path d="M16 17l5-5-5-5"/><path d="M21 12H9"/></svg>
        Cerrar sesión
      </div>
    </div>

    <div style="flex:1; display:flex; flex-direction:column; gap:16px; min-width:0;">

      <div style="display:flex; align-items:center; justify-content:space-between;">
        <div>
          <div style="font-family:'Sora',sans-serif; font-weight:700; font-size:24px; letter-spacing:-0.015em;">Oferta académica</div>
          <div style="color:var(--ink-soft); font-size:14px; margin-top:2px;">Ciclos por carrera y por curso, con su estado de aprobación</div>
        </div>
        <div style="display:flex; align-items:center; gap:12px;">
          <div class="btn" style="background:linear-gradient(135deg, var(--accent), var(--accent-2)); color:white; font-weight:700; font-size:13px; padding:11px 20px; border-radius:13px; display:flex; align-items:center; gap:8px;">
            <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 5v14M5 12h14"/></svg>
            Iniciar alta de ciclo
          </div>
          <div class="bell" style="position:relative; width:42px; height:42px; border-radius:14px; background:oklch(99% 0.004 240 / 0.6); border:1px solid var(--border); display:flex; align-items:center; justify-content:center;">
            <svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"><path d="M12 3a5 5 0 0 0-5 5v3.4c0 .6-.2 1.2-.6 1.7L5 15.4V17h14v-1.6l-1.4-2.3a2.7 2.7 0 0 1-.6-1.7V8a5 5 0 0 0-5-5z"/><path d="M10 20a2 2 0 0 0 4 0"/></svg>
            <span style="position:absolute; top:-3px; right:-3px; width:15px; height:15px; border-radius:50%; background:var(--danger); border:2px solid var(--bg1); display:flex; align-items:center; justify-content:center; color:white; font-size:8.5px; font-weight:700;">1</span>
          </div>
        </div>
      </div>

      <div style="display:flex; align-items:center; justify-content:space-between;">
        <div style="display:flex; background:oklch(99% 0.004 240 / 0.55); border:1px solid var(--border); border-radius:12px; padding:3px;">
          <div style="padding:7px 18px; border-radius:9px; background:var(--surface); font-size:12.5px; font-weight:700; color:var(--accent); box-shadow:0 1px 2px oklch(30% 0.03 260 / 0.08);">Carreras</div>
          <div style="padding:7px 18px; border-radius:9px; font-size:12.5px; font-weight:600; color:var(--ink-faint); cursor:pointer;">Cursos</div>
        </div>
        <div style="display:flex; align-items:center; gap:10px;">
          <div style="display:flex; align-items:center; gap:8px; background:var(--surface); border:1px solid var(--border); color:var(--ink); font-size:12.5px; font-weight:700; padding:8px 14px; border-radius:11px; cursor:pointer;">
            Ciclo actual: 2do cuatrimestre 2026
            <svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.3" stroke-linecap="round" stroke-linejoin="round" style="color:var(--ink-faint);"><path d="M6 9l6 6 6-6"/></svg>
          </div>
          <div style="font-size:12px; color:var(--accent); font-weight:700; cursor:pointer; text-decoration:underline; text-underline-offset:2px;">Ver ciclos anteriores</div>
        </div>
      </div>

      <div class="card" style="flex:1; padding:8px 8px 20px; display:flex; flex-direction:column; min-height:0; overflow:hidden;">

        <div style="display:grid; grid-template-columns: 1.8fr 1fr 1.1fr 0.8fr 1fr 32px; gap:12px; padding:16px 20px 12px; font-size:11px; font-weight:700; color:var(--ink-faint); text-transform:uppercase; letter-spacing:0.03em; border-bottom:1px solid var(--border);">
          <div>Carrera</div><div>Período</div><div>Estado</div><div>Comisiones</div><div>Última actualización</div><div></div>
        </div>

        <div style="display:flex; flex-direction:column; overflow-y:auto;">

          <div class="row" style="display:grid; grid-template-columns: 1.8fr 1fr 1.1fr 0.8fr 1fr 32px; gap:12px; align-items:center; padding:16px 20px; border-bottom:1px solid var(--border);">
            <div style="font-weight:700; font-size:13.5px;">Tecnicatura en Programación</div>
            <div style="font-size:12.5px; color:var(--ink-soft);">2do cuatr. 2026</div>
            <div><span class="badge" style="background:var(--warning-bg); color:var(--warning);"><svg width="11" height="11" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.3" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="9"/><path d="M12 7v6l4 2"/></svg>Pendiente de aprobación</span></div>
            <div style="font-size:12.5px; color:var(--ink-soft); font-weight:600;">5</div>
            <div style="font-size:12px; color:var(--ink-faint);">hace 2 días</div>
            <svg class="chev" width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round" style="color:var(--ink-faint);"><path d="M9 6l6 6-6 6"/></svg>
          </div>

          <div class="row" style="display:grid; grid-template-columns: 1.8fr 1fr 1.1fr 0.8fr 1fr 32px; gap:12px; align-items:center; padding:16px 20px; border-bottom:1px solid var(--border);">
            <div style="font-weight:700; font-size:13.5px;">Analista de Sistemas</div>
            <div style="font-size:12.5px; color:var(--ink-soft);">2do cuatr. 2026</div>
            <div><span class="badge" style="background:var(--warning-bg); color:var(--warning);"><svg width="11" height="11" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.3" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="9"/><path d="M12 7v6l4 2"/></svg>Pendiente de aprobación</span></div>
            <div style="font-size:12.5px; color:var(--ink-soft); font-weight:600;">3</div>
            <div style="font-size:12px; color:var(--ink-faint);">hace 5 días</div>
            <svg class="chev" width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round" style="color:var(--ink-faint);"><path d="M9 6l6 6-6 6"/></svg>
          </div>

          <div class="row" style="display:grid; grid-template-columns: 1.8fr 1fr 1.1fr 0.8fr 1fr 32px; gap:12px; align-items:center; padding:16px 20px; border-bottom:1px solid var(--border);">
            <div style="font-weight:700; font-size:13.5px;">Diseño Gráfico</div>
            <div style="font-size:12.5px; color:var(--ink-soft);">2do cuatr. 2026</div>
            <div><span class="badge" style="background:var(--success-bg); color:var(--success);"><svg width="11" height="11" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"><path d="M5 12l4 4 10-10"/></svg>Aprobado · En curso</span></div>
            <div style="font-size:12.5px; color:var(--ink-soft); font-weight:600;">6</div>
            <div style="font-size:12px; color:var(--ink-faint);">2 mar 2026</div>
            <svg class="chev" width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round" style="color:var(--ink-faint);"><path d="M9 6l6 6-6 6"/></svg>
          </div>

          <div class="row" style="display:grid; grid-template-columns: 1.8fr 1fr 1.1fr 0.8fr 1fr 32px; gap:12px; align-items:center; padding:16px 20px; border-bottom:1px solid var(--border); background:oklch(99% 0.004 240 / 0.28);">
            <div style="display:flex; align-items:center; gap:8px;"><svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" style="color:var(--ink-faint); flex-shrink:0;"><path d="M3 12a9 9 0 1 0 3-6.7"/><path d="M3 4v5h5"/></svg><div style="font-weight:700; font-size:13.5px; color:var(--ink-soft);">Tecnicatura en Programación</div></div>
            <div style="font-size:12.5px; color:var(--ink-faint);">1er cuatr. 2026 <span style="opacity:0.7;">(anterior)</span></div>
            <div><span class="badge" style="background:var(--neutral-bg); color:var(--neutral-ink);">Cerrado</span></div>
            <div style="font-size:12.5px; color:var(--ink-faint); font-weight:600;">6</div>
            <div style="font-size:12px; color:var(--ink-faint);">28 feb 2026</div>
            <svg class="chev" width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round" style="color:var(--ink-faint);"><path d="M9 6l6 6-6 6"/></svg>
          </div>

          <div class="row" style="display:grid; grid-template-columns: 1.8fr 1fr 1.1fr 0.8fr 1fr 32px; gap:12px; align-items:center; padding:16px 20px; background:oklch(99% 0.004 240 / 0.28);">
            <div style="display:flex; align-items:center; gap:8px;"><svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" style="color:var(--ink-faint); flex-shrink:0;"><path d="M3 12a9 9 0 1 0 3-6.7"/><path d="M3 4v5h5"/></svg><div style="font-weight:700; font-size:13.5px; color:var(--ink-soft);">Analista de Sistemas</div></div>
            <div style="font-size:12.5px; color:var(--ink-faint);">1er cuatr. 2026 <span style="opacity:0.7;">(anterior)</span></div>
            <div><span class="badge" style="background:var(--neutral-bg); color:var(--neutral-ink);">Cerrado</span></div>
            <div style="font-size:12.5px; color:var(--ink-faint); font-weight:600;">4</div>
            <div style="font-size:12px; color:var(--ink-faint);">27 feb 2026</div>
            <svg class="chev" width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round" style="color:var(--ink-faint);"><path d="M9 6l6 6-6 6"/></svg>
          </div>

        </div>
      </div>

    </div>
  </div>
</div>
</x-dc>
</body>
</html>

```
