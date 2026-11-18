---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Preceptor
rol: Preceptor
archivo original: OfertaCalendario.dc.html
diseño: Vidrio Líquido (Dirección A)
estado: mockup aprobado, sin implementar
---

# Preceptor · Calendario (vista secundaria)

No es la pantalla principal: se llega desde el toggle "Calendario" en el Detalle de carrera. Selector de aula por lista buscable (no tabs) para que escale a 20+ aulas, ordenada por menos libres primero.

## Preview

<iframe src="file:///Users/gabriel/Documentos%20No%20SYNC/Obsidian-vault/agustina-bermejo-app/Dise%C3%B1o%20UI%20-%20Vidrio%20L%C3%ADquido/Pantallas/html/Preceptor%20%C2%B7%20Calendario%20%28vista%20secundaria%29.html" style="width:720px; height:490px; border:1px solid #ccc; border-radius:12px;"></iframe>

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
    .btn-ghost { transition: background 0.25s ease; cursor:pointer; }
    .btn-ghost:hover { background: oklch(99% 0.004 240 / 0.9); }
    .dropdown { display:flex; align-items:center; gap:8px; background:var(--surface); border:1px solid var(--border); color:var(--ink); font-size:12.5px; font-weight:700; padding:8px 14px; border-radius:11px; cursor:pointer; }
    .search-box { display:flex; align-items:center; gap:8px; background:oklch(99% 0.004 240 / 0.5); border:1px solid var(--border); border-radius:10px; padding:8px 12px; }
    .aula-item { display:flex; align-items:center; justify-content:space-between; padding:8px 10px; border-radius:9px; cursor:pointer; font-size:12.5px; }
    .aula-item.active { background:var(--accent-soft); color:var(--accent); font-weight:700; }
    .aula-item:hover { background:oklch(99% 0.004 240 / 0.6); }
    .empty-slot { transition: background 0.25s ease, border-color 0.25s ease; cursor:pointer; }
    .empty-slot:hover { background: oklch(99% 0.004 240 / 0.5); border-color: var(--accent); }
    .slot { transition: transform 0.3s cubic-bezier(0.22,1,0.36,1); cursor:pointer; }
    .slot:hover { transform: translateY(-2px); }
  </style>
</helmet>

<div class="liquid-root" style="position:relative; width:1440px; height:980px; overflow:hidden; font-family:'Manrope',sans-serif; color:var(--ink);">
  <div style="position:absolute; inset:0; background: linear-gradient(160deg, var(--bg1), var(--bg2) 55%, var(--bg3)); z-index:0;"></div>
  <div style="position:absolute; top:-160px; right:-120px; width:560px; height:560px; border-radius:50%; background: radial-gradient(circle, oklch(70% 0.12 290 / 0.35), transparent 70%); filter: blur(10px); z-index:0;"></div>

  <div style="position:relative; z-index:1; height:100%; padding:24px 40px; display:flex; flex-direction:column; gap:14px;">

    <div class="back"><svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.3" stroke-linecap="round" stroke-linejoin="round"><path d="M15 18l-6-6 6-6"/></svg> Volver a Oferta académica</div>

    <div style="display:flex; align-items:center; justify-content:space-between;">
      <div>
        <div style="font-family:'Sora',sans-serif; font-weight:700; font-size:22px; letter-spacing:-0.015em;">Diseño Gráfico <span style="color:var(--ink-faint); font-weight:500; font-size:15px;">&middot; 2do cuatrimestre 2026</span></div>
        <div style="color:var(--ink-soft); font-size:13px; margin-top:2px; display:flex; align-items:center; gap:6px;"><span class="badge" style="background:var(--success-bg); color:var(--success); font-size:11.5px; font-weight:700; padding:3px 10px; border-radius:100px;">Aprobado · En curso</span> Calendario semanal por aula</div>
      </div>
      <div style="display:flex; align-items:center; gap:10px;">
        <div class="btn-ghost" style="border:1px solid var(--border); color:var(--ink-soft); font-weight:700; font-size:12.5px; padding:9px 15px; border-radius:12px;">Ver comisiones (lista)</div>
      </div>
    </div>

    <div style="display:flex; gap:16px; flex:1; min-height:0;">

      <div class="card" style="width:270px; flex-shrink:0; padding:16px; display:flex; flex-direction:column; gap:10px;">
        <div class="search-box">
          <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round" style="color:var(--ink-faint);"><circle cx="11" cy="11" r="7"/><path d="M21 21l-4.3-4.3"/></svg>
          <span style="font-size:12.5px; color:var(--ink-faint);">Buscar aula&hellip;</span>
        </div>
        <div style="font-size:11px; font-weight:700; color:var(--ink-faint); text-transform:uppercase; letter-spacing:0.03em; padding:4px 6px 0;">Aulas &middot; 12</div>
        <div style="display:flex; flex-direction:column; gap:2px; overflow-y:auto;">
          <div class="aula-item active"><span>Aula 3</span><span style="opacity:0.7; font-weight:500;">6/15 libres</span></div>
          <div class="aula-item"><span>Aula 1</span><span style="color:var(--ink-faint); font-weight:500;">11/15 libres</span></div>
          <div class="aula-item"><span>Aula 2</span><span style="color:var(--ink-faint); font-weight:500;">4/15 libres</span></div>
          <div class="aula-item"><span>Aula 4</span><span style="color:var(--ink-faint); font-weight:500;">9/15 libres</span></div>
          <div class="aula-item"><span>Aula 5</span><span style="color:var(--ink-faint); font-weight:500;">13/15 libres</span></div>
          <div class="aula-item"><span>Laboratorio de Informática</span><span style="color:var(--danger); font-weight:600;">1/15 libres</span></div>
          <div class="aula-item"><span>Taller de Diseño A</span><span style="color:var(--ink-faint); font-weight:500;">7/15 libres</span></div>
          <div class="aula-item"><span>Taller de Diseño B</span><span style="color:var(--ink-faint); font-weight:500;">10/15 libres</span></div>
          <div class="aula-item"><span>Aula 6</span><span style="color:var(--ink-faint); font-weight:500;">12/15 libres</span></div>
          <div class="aula-item"><span>Aula 7</span><span style="color:var(--ink-faint); font-weight:500;">8/15 libres</span></div>
        </div>
        <div style="margin-top:auto; padding-top:10px; border-top:1px solid var(--border); font-size:11px; color:var(--ink-faint);">Ordenadas por menos libres primero — así se ven antes las que están más ajustadas.</div>
      </div>

      <div class="card" style="flex:1; padding:18px 20px; display:flex; flex-direction:column; min-height:0;">
        <div style="display:flex; align-items:center; justify-content:space-between; padding-bottom:10px;">
          <div style="font-weight:700; font-size:13px;">Aula 3 <span style="color:var(--ink-faint); font-weight:500;">&middot; cap. 30</span></div>
          <div style="font-size:11px; color:var(--ink-faint); display:flex; align-items:center; gap:14px;">
            <span style="display:flex; align-items:center; gap:5px;"><span style="width:8px;height:8px;border-radius:3px;background:var(--accent-soft); border:1px solid oklch(78% 0.06 225);"></span>Ocupada</span>
            <span style="display:flex; align-items:center; gap:5px;"><span style="width:8px;height:8px;border-radius:3px;border:1.5px dashed var(--border);"></span>Libre</span>
          </div>
        </div>

        <div style="display:grid; grid-template-columns: 56px repeat(5, minmax(0,1fr)); gap:5px; flex:1; min-height:0;">
          <div></div>
          <div style="text-align:center; font-weight:700; font-size:11px; color:var(--ink-soft); padding-bottom:5px;">Lunes</div>
          <div style="text-align:center; font-weight:700; font-size:11px; color:var(--ink-soft); padding-bottom:5px;">Martes</div>
          <div style="text-align:center; font-weight:700; font-size:11px; color:var(--ink-soft); padding-bottom:5px;">Miércoles</div>
          <div style="text-align:center; font-weight:700; font-size:11px; color:var(--ink-soft); padding-bottom:5px;">Jueves</div>
          <div style="text-align:center; font-weight:700; font-size:11px; color:var(--ink-soft); padding-bottom:5px;">Viernes</div>

          <div style="display:flex; align-items:center; justify-content:flex-end; padding-right:6px; color:var(--ink-faint); font-size:10px; font-weight:600;">08–10</div>
          <div class="empty-slot" style="border:1.5px dashed var(--border); border-radius:8px;"></div>
          <div class="empty-slot" style="border:1.5px dashed var(--border); border-radius:8px;"></div>
          <div class="empty-slot" style="border:1.5px dashed var(--border); border-radius:8px;"></div>
          <div class="empty-slot" style="border:1.5px dashed var(--border); border-radius:8px;"></div>
          <div class="empty-slot" style="border:1.5px dashed var(--border); border-radius:8px;"></div>

          <div style="display:flex; align-items:center; justify-content:flex-end; padding-right:6px; color:var(--ink-faint); font-size:10px; font-weight:600;">10–12</div>
          <div class="empty-slot" style="border:1.5px dashed var(--border); border-radius:8px;"></div>
          <div class="empty-slot" style="border:1.5px dashed var(--border); border-radius:8px;"></div>
          <div class="empty-slot" style="border:1.5px dashed var(--border); border-radius:8px;"></div>
          <div class="empty-slot" style="border:1.5px dashed var(--border); border-radius:8px;"></div>
          <div class="empty-slot" style="border:1.5px dashed var(--border); border-radius:8px;"></div>

          <div style="display:flex; align-items:center; justify-content:flex-end; padding-right:6px; color:var(--ink-faint); font-size:10px; font-weight:600;">14–16</div>
          <div class="empty-slot" style="border:1.5px dashed var(--border); border-radius:8px;"></div>
          <div class="empty-slot" style="border:1.5px dashed var(--border); border-radius:8px;"></div>
          <div class="empty-slot" style="border:1.5px dashed var(--border); border-radius:8px;"></div>
          <div class="empty-slot" style="border:1.5px dashed var(--border); border-radius:8px;"></div>
          <div class="empty-slot" style="border:1.5px dashed var(--border); border-radius:8px;"></div>

          <div style="display:flex; align-items:center; justify-content:flex-end; padding-right:6px; color:var(--ink-faint); font-size:10px; font-weight:600;">18–21</div>
          <div class="slot" style="background:var(--accent-soft); border:1px solid oklch(78% 0.06 225); border-radius:8px; padding:4px 8px; display:flex; flex-direction:column; justify-content:center;">
            <div style="font-weight:700; font-size:10px; color:var(--accent); white-space:nowrap; overflow:hidden; text-overflow:ellipsis;">Color y Composición</div>
            <div style="font-size:9px; color:var(--ink-soft);">Com. A &middot; Ferreyra</div>
          </div>
          <div class="empty-slot" style="border:1.5px dashed var(--border); border-radius:8px;"></div>
          <div class="slot" style="background:var(--accent-soft); border:1px solid oklch(78% 0.06 225); border-radius:8px; padding:4px 8px; display:flex; flex-direction:column; justify-content:center;">
            <div style="font-weight:700; font-size:10px; color:var(--accent); white-space:nowrap; overflow:hidden; text-overflow:ellipsis;">Color y Composición</div>
            <div style="font-size:9px; color:var(--ink-soft);">Com. A &middot; Ferreyra</div>
          </div>
          <div class="empty-slot" style="border:1.5px dashed var(--border); border-radius:8px;"></div>
          <div class="empty-slot" style="border:1.5px dashed var(--border); border-radius:8px;"></div>

          <div style="display:flex; align-items:center; justify-content:flex-end; padding-right:6px; color:var(--ink-faint); font-size:10px; font-weight:600;">19–22</div>
          <div class="empty-slot" style="border:1.5px dashed var(--border); border-radius:8px;"></div>
          <div class="empty-slot" style="border:1.5px dashed var(--border); border-radius:8px;"></div>
          <div class="slot" style="background:var(--accent-soft); border:1px solid oklch(78% 0.06 225); border-radius:8px; padding:4px 8px; display:flex; flex-direction:column; justify-content:center;">
            <div style="font-weight:700; font-size:10px; color:var(--accent); white-space:nowrap; overflow:hidden; text-overflow:ellipsis;">Historia del Diseño</div>
            <div style="font-size:9px; color:var(--ink-soft);">Com. B &middot; Roldán</div>
          </div>
          <div class="empty-slot" style="border:1.5px dashed var(--border); border-radius:8px;"></div>
          <div class="empty-slot" style="border:1.5px dashed var(--border); border-radius:8px;"></div>

        </div>
      </div>
    </div>

  </div>
</div>
</x-dc>
</body>
</html>

```
