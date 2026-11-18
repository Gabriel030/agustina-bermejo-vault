---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Preceptor
rol: Preceptor
archivo original: OfertaCicloDetalle.dc.html
diseño: Vidrio Líquido (Dirección A)
estado: mockup aprobado, sin implementar
---

# Preceptor · Detalle de carrera (materias)

Visualización pura (solo lectura), no edición inline. Una carrera contiene MATERIAS — cada fila es una materia/comisión con su docente, aula, horario y cupo. El lápiz de cada fila abre el flow de modificación (mismos pasos que Alta de ciclo, precargados) — no se edita en la tabla. El toggle "Lista / Calendario" arriba a la derecha lleva a la vista secundaria de calendario.

## Preview

<iframe src="file:///Users/gabriel/Documentos%20No%20SYNC/Obsidian-vault/agustina-bermejo-app/Dise%C3%B1o%20UI%20-%20Vidrio%20L%C3%ADquido/Pantallas/html/Preceptor%20%C2%B7%20Detalle%20de%20carrera%20%28materias%29.html" style="width:720px; height:490px; border:1px solid #ccc; border-radius:12px;"></iframe>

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
    .row { transition: background 0.25s ease; }
    .row:hover { background: oklch(99% 0.004 240 / 0.5); }
    .edit-icon { color:var(--ink-faint); transition:color 0.2s ease; cursor:pointer; }
    .edit-icon:hover { color:var(--accent); }
    .badge { display:inline-flex; align-items:center; gap:6px; font-size:11px; font-weight:700; padding:4px 10px; border-radius:100px; }
    .field { background:var(--surface); border:1px solid var(--border); border-radius:9px; padding:6px 10px; font-size:12px; font-weight:600; color:var(--ink); display:flex; align-items:center; gap:6px; cursor:pointer; }
  </style>
</helmet>

<div class="liquid-root" style="position:relative; width:1440px; height:980px; overflow:hidden; font-family:'Manrope',sans-serif; color:var(--ink);">
  <div style="position:absolute; inset:0; background: linear-gradient(160deg, var(--bg1), var(--bg2) 55%, var(--bg3)); z-index:0;"></div>
  <div style="position:absolute; top:-160px; right:-120px; width:560px; height:560px; border-radius:50%; background: radial-gradient(circle, oklch(70% 0.12 290 / 0.35), transparent 70%); filter: blur(10px); z-index:0;"></div>

  <div style="position:relative; z-index:1; height:100%; padding:26px 56px; display:flex; flex-direction:column; gap:14px; max-width:1180px; margin:0 auto;">

    <div class="back"><svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.3" stroke-linecap="round" stroke-linejoin="round"><path d="M15 18l-6-6 6-6"/></svg> Volver a Oferta académica</div>

    <div style="display:flex; align-items:flex-start; justify-content:space-between;">
      <div>
        <div style="font-family:'Sora',sans-serif; font-weight:700; font-size:22px; letter-spacing:-0.015em;">Diseño Gráfico <span style="color:var(--ink-faint); font-weight:500; font-size:15px;">&middot; 2do cuatrimestre 2026</span></div>
        <div style="margin-top:6px;"><span class="badge" style="background:var(--success-bg); color:var(--success);"><svg width="11" height="11" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"><path d="M5 12l4 4 10-10"/></svg>Aprobado · En curso</span></div>
      </div>
      <div style="display:flex; align-items:center; gap:10px;">
        <div style="display:flex; background:oklch(99% 0.004 240 / 0.55); border:1px solid var(--border); border-radius:11px; padding:3px;">
          <div style="padding:7px 15px; border-radius:8px; background:var(--surface); font-size:12px; font-weight:700; color:var(--accent);">Lista</div>
          <div style="padding:7px 15px; border-radius:8px; font-size:12px; font-weight:600; color:var(--ink-faint); cursor:pointer;">Calendario</div>
        </div>
        <div class="btn-ghost" style="border:1px solid var(--border); color:var(--ink-soft); font-weight:700; font-size:12.5px; padding:9px 16px; border-radius:12px; display:flex; align-items:center; gap:7px;">
          <svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 5v14M5 12h14"/></svg>
          Agregar materia
        </div>
      </div>
    </div>

    <div style="display:flex; align-items:start; gap:8px; background:var(--warning-bg); border:1px solid oklch(85% 0.08 78); border-radius:14px; padding:11px 16px;">
      <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round" style="color:var(--warning); flex-shrink:0; margin-top:1px;"><path d="M12 9v4M12 17h.01"/><circle cx="12" cy="12" r="9"/></svg>
      <div style="font-size:12px; color:var(--warning); font-weight:600; line-height:1.5;">Este ciclo ya está aprobado y en curso. Editar una comisión (aula, día/horario o docente) abre un flow de modificación — igual al de alta, pero precargado — y esa comisión vuelve a Pendiente de aprobación hasta que el Director la revise. El resto del ciclo sigue En curso mientras tanto.</div>
    </div>

    <div class="card" style="flex:1; padding:6px 6px 16px; display:flex; flex-direction:column; min-height:0; overflow:hidden;">

      <div style="display:grid; grid-template-columns: 1.5fr 1.1fr 1.1fr 0.9fr 1.2fr 0.6fr 30px; gap:10px; padding:16px 18px 10px; font-size:10.5px; font-weight:700; color:var(--ink-faint); text-transform:uppercase; letter-spacing:0.03em; border-bottom:1px solid var(--border);">
        <div>Materia / comisión</div><div>Titular</div><div>Adjunto</div><div>Aula</div><div>Día y horario</div><div>Cupo</div><div></div>
      </div>

      <div style="display:flex; flex-direction:column; overflow-y:auto;">

        <div class="row" style="display:grid; grid-template-columns: 1.5fr 1.1fr 1.1fr 0.9fr 1.2fr 0.6fr 30px; gap:10px; align-items:center; padding:13px 18px; border-bottom:1px solid var(--border);">
          <div style="font-weight:700; font-size:12.5px;">Color y Composición <span style="color:var(--ink-faint); font-weight:600;">· A</span></div>
          <div style="font-size:12px; color:var(--ink-soft);">Ferreyra, Noelia</div>
          <div style="font-size:12px; color:var(--ink-faint);">—</div>
          <div style="font-size:12px; color:var(--ink-soft);">Aula 3</div>
          <div style="font-size:12px; color:var(--ink-soft);">Lu / Mi 18–21</div>
          <div style="font-size:12px; color:var(--ink-soft); font-weight:600;">24/30</div>
          <svg class="edit-icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.1" stroke-linecap="round" stroke-linejoin="round"><path d="M12 20h9"/><path d="M16.5 3.5a2.1 2.1 0 0 1 3 3L7 19l-4 1 1-4z"/></svg>
        </div>

        <div class="row" style="display:grid; grid-template-columns: 1.5fr 1.1fr 1.1fr 0.9fr 1.2fr 0.6fr 30px; gap:10px; align-items:center; padding:13px 18px; border-bottom:1px solid var(--border);">
          <div style="font-weight:700; font-size:12.5px;">Historia del Diseño <span style="color:var(--ink-faint); font-weight:600;">· B</span></div>
          <div style="font-size:12px; color:var(--ink-soft);">Roldán, Pablo</div>
          <div style="font-size:12px; color:var(--ink-faint);">—</div>
          <div style="font-size:12px; color:var(--ink-soft);">Aula 3</div>
          <div style="font-size:12px; color:var(--ink-soft);">Mi 19–22</div>
          <div style="font-size:12px; color:var(--ink-soft); font-weight:600;">18/25</div>
          <svg class="edit-icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.1" stroke-linecap="round" stroke-linejoin="round"><path d="M12 20h9"/><path d="M16.5 3.5a2.1 2.1 0 0 1 3 3L7 19l-4 1 1-4z"/></svg>
        </div>

        <div class="row" style="display:grid; grid-template-columns: 1.5fr 1.1fr 1.1fr 0.9fr 1.2fr 0.6fr 30px; gap:10px; align-items:center; padding:13px 18px; border-bottom:1px solid var(--border);">
          <div style="font-weight:700; font-size:12.5px;">Historia del Diseño <span style="color:var(--ink-faint); font-weight:600;">· A</span></div>
          <div style="font-size:12px; color:var(--ink-soft);">Roldán, Pablo</div>
          <div style="font-size:12px; color:var(--ink-faint);">—</div>
          <div style="font-size:12px; color:var(--ink-soft);">Aula 1</div>
          <div style="font-size:12px; color:var(--ink-soft);">Ma / Ju 10–12</div>
          <div style="font-size:12px; color:var(--ink-soft); font-weight:600;">22/25</div>
          <svg class="edit-icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.1" stroke-linecap="round" stroke-linejoin="round"><path d="M12 20h9"/><path d="M16.5 3.5a2.1 2.1 0 0 1 3 3L7 19l-4 1 1-4z"/></svg>
        </div>

        <div class="row" style="display:grid; grid-template-columns: 1.5fr 1.1fr 1.1fr 0.9fr 1.2fr 0.6fr 30px; gap:10px; align-items:center; padding:13px 18px; border-bottom:1px solid var(--border);">
          <div style="font-weight:700; font-size:12.5px;">Tipografía I <span style="color:var(--ink-faint); font-weight:600;">· A</span></div>
          <div style="font-size:12px; color:var(--ink-soft);">Ferreyra, Noelia</div>
          <div style="font-size:12px; color:var(--ink-soft);">Vidal, Carla</div>
          <div style="font-size:12px; color:var(--ink-soft);">Taller de Diseño A</div>
          <div style="font-size:12px; color:var(--ink-soft);">Vi 14–18</div>
          <div style="font-size:12px; color:var(--ink-soft); font-weight:600;">30/30</div>
          <svg class="edit-icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.1" stroke-linecap="round" stroke-linejoin="round"><path d="M12 20h9"/><path d="M16.5 3.5a2.1 2.1 0 0 1 3 3L7 19l-4 1 1-4z"/></svg>
        </div>

        <div class="row" style="display:grid; grid-template-columns: 1.5fr 1.1fr 1.1fr 0.9fr 1.2fr 0.6fr 30px; gap:10px; align-items:center; padding:13px 18px; border-bottom:1px solid var(--border);">
          <div style="font-weight:700; font-size:12.5px;">Dibujo Técnico <span style="color:var(--ink-faint); font-weight:600;">· A</span></div>
          <div style="font-size:12px; color:var(--ink-soft);">Vidal, Carla</div>
          <div style="font-size:12px; color:var(--ink-faint);">—</div>
          <div style="font-size:12px; color:var(--ink-soft);">Taller de Diseño B</div>
          <div style="font-size:12px; color:var(--ink-soft);">Lu / Mi 08–10</div>
          <div style="font-size:12px; color:var(--ink-soft); font-weight:600;">19/25</div>
          <svg class="edit-icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.1" stroke-linecap="round" stroke-linejoin="round"><path d="M12 20h9"/><path d="M16.5 3.5a2.1 2.1 0 0 1 3 3L7 19l-4 1 1-4z"/></svg>
        </div>

        <div class="row" style="display:grid; grid-template-columns: 1.5fr 1.1fr 1.1fr 0.9fr 1.2fr 0.6fr 30px; gap:10px; align-items:center; padding:13px 18px;">
          <div style="font-weight:700; font-size:12.5px;">Producción Editorial <span style="color:var(--ink-faint); font-weight:600;">· A</span></div>
          <div style="font-size:12px; color:var(--ink-soft);">Ferreyra, Noelia</div>
          <div style="font-size:12px; color:var(--ink-faint);">—</div>
          <div style="font-size:12px; color:var(--ink-soft);">Aula 4</div>
          <div style="font-size:12px; color:var(--ink-soft);">Vi 18–21</div>
          <div style="font-size:12px; color:var(--ink-soft); font-weight:600;">15/25</div>
          <svg class="edit-icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.1" stroke-linecap="round" stroke-linejoin="round"><path d="M12 20h9"/><path d="M16.5 3.5a2.1 2.1 0 0 1 3 3L7 19l-4 1 1-4z"/></svg>
        </div>

      </div>
    </div>

  </div>
</div>
</x-dc>
</body>
</html>

```
