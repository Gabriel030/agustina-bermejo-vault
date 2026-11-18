---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Preceptor
rol: Preceptor
archivo original: PreceptorNuevaComision.dc.html
diseño: Vidrio Líquido (Dirección A)
estado: mockup aprobado, sin implementar
---

# Preceptor · Nueva comisión (conflicto)

Alta rápida de UNA comisión suelta (fuera del flow de ciclo), mismo motor de validación de conflicto que el paso 3 del wizard de Alta de ciclo.

## Preview

<iframe src="file:///Users/gabriel/Documentos%20No%20SYNC/Obsidian-vault/agustina-bermejo-app/Dise%C3%B1o%20UI%20-%20Vidrio%20L%C3%ADquido/Pantallas/html/Preceptor%20%C2%B7%20Nueva%20comisi%C3%B3n%20%28conflicto%29.html" style="width:720px; height:490px; border:1px solid #ccc; border-radius:12px;"></iframe>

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
    .back { transition: gap 0.3s cubic-bezier(0.22,1,0.36,1), color 0.25s ease; cursor:pointer; }
    .back:hover { gap: 10px; color: var(--ink); }
    .field { border:1px solid var(--border); border-radius:12px; padding:11px 14px; background:oklch(99% 0.004 240 / 0.5); font-size:13.5px; transition: border-color 0.25s ease; }
    .field:hover { border-color: oklch(75% 0.03 240); }
    .day-chip { transition: background 0.25s ease, color 0.25s ease, transform 0.2s ease; cursor:pointer; }
    .day-chip:hover { transform: translateY(-1px); }
    .btn { transition: transform 0.3s cubic-bezier(0.22,1,0.36,1); }
    .btn:hover { transform: translateY(-2px) scale(1.015); }
    .btn-ghost { transition: background 0.25s ease; cursor:pointer; }
    .btn-ghost:hover { background: oklch(99% 0.004 240 / 0.85); }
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

      <div class="back" style="display:flex; align-items:center; gap:6px; color:var(--ink-soft); font-weight:600; font-size:13.5px;">
        <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="M15 18l-6-6 6-6"/></svg>
        Volver a Oferta académica
      </div>

      <div>
        <div style="font-family:'Sora',sans-serif; font-weight:700; font-size:24px; letter-spacing:-0.015em;">Nueva comisión</div>
        <div style="color:var(--ink-soft); font-size:14px; margin-top:2px;">2do cuatrimestre 2026</div>
      </div>

      <div class="card" style="flex:1; padding:26px 30px; max-width:760px;">

        <div style="display:grid; grid-template-columns: 1fr 1fr; gap:16px; margin-bottom:16px;">
          <div>
            <div style="font-size:12.5px; font-weight:600; color:var(--ink-soft); margin-bottom:6px;">Materia</div>
            <div class="field">Estructura de Datos</div>
          </div>
          <div>
            <div style="font-size:12.5px; font-weight:600; color:var(--ink-soft); margin-bottom:6px;">Nombre de la comisión</div>
            <div class="field">Comisión B</div>
          </div>
        </div>

        <div style="display:grid; grid-template-columns: 1fr 1fr; gap:16px; margin-bottom:16px;">
          <div>
            <div style="font-size:12.5px; font-weight:600; color:var(--ink-soft); margin-bottom:6px;">Docente titular</div>
            <div class="field">Salomone</div>
          </div>
          <div>
            <div style="font-size:12.5px; font-weight:600; color:var(--ink-soft); margin-bottom:6px;">Docente adjunto <span style="color:var(--ink-faint); font-weight:500;">(opcional)</span></div>
            <div class="field" style="color:var(--ink-faint);">Sin asignar</div>
          </div>
        </div>

        <div style="display:grid; grid-template-columns: 1fr 1fr; gap:16px; margin-bottom:16px;">
          <div>
            <div style="font-size:12.5px; font-weight:600; color:var(--ink-soft); margin-bottom:6px;">Cupo</div>
            <div class="field">30</div>
          </div>
          <div>
            <div style="font-size:12.5px; font-weight:600; color:var(--ink-soft); margin-bottom:6px;">Aula</div>
            <div class="field" style="display:flex; align-items:center; justify-content:space-between;">
              Aula 3 &middot; cap. 30
              <svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round" style="color:var(--ink-faint);"><path d="M6 9l6 6 6-6"/></svg>
            </div>
          </div>
        </div>

        <div style="margin-bottom:16px;">
          <div style="font-size:12.5px; font-weight:600; color:var(--ink-soft); margin-bottom:8px;">Horario</div>
          <div style="display:flex; align-items:center; gap:8px;">
            <div class="day-chip" style="background:var(--accent); color:white; font-size:12px; font-weight:700; width:34px; height:34px; border-radius:10px; display:flex; align-items:center; justify-content:center;">Lu</div>
            <div class="day-chip" style="color:var(--ink-faint); background:oklch(93% 0.008 260); font-size:12px; font-weight:700; width:34px; height:34px; border-radius:10px; display:flex; align-items:center; justify-content:center;">Ma</div>
            <div class="day-chip" style="background:var(--danger); color:white; font-size:12px; font-weight:700; width:34px; height:34px; border-radius:10px; display:flex; align-items:center; justify-content:center;">Mi</div>
            <div class="day-chip" style="color:var(--ink-faint); background:oklch(93% 0.008 260); font-size:12px; font-weight:700; width:34px; height:34px; border-radius:10px; display:flex; align-items:center; justify-content:center;">Ju</div>
            <div class="day-chip" style="color:var(--ink-faint); background:oklch(93% 0.008 260); font-size:12px; font-weight:700; width:34px; height:34px; border-radius:10px; display:flex; align-items:center; justify-content:center;">Vi</div>
            <div style="flex:1;"></div>
            <div class="field" style="width:90px; text-align:center; padding:9px;">19:00</div>
            <span style="color:var(--ink-faint); font-size:13px;">a</span>
            <div class="field" style="width:90px; text-align:center; padding:9px;">22:00</div>
          </div>
        </div>

        <div style="display:flex; align-items:flex-start; gap:12px; padding:14px 16px; border-radius:14px; background:var(--danger-bg); border:1px solid oklch(80% 0.08 25); margin-bottom:20px;">
          <svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round" style="color:var(--danger); flex-shrink:0; margin-top:1px;"><path d="M10.3 3.9L1.8 18a2 2 0 0 0 1.7 3h17a2 2 0 0 0 1.7-3L13.7 3.9a2 2 0 0 0-3.4 0z"/><path d="M12 9v4M12 17h.01"/></svg>
          <div>
            <div style="font-weight:700; font-size:13px; color:var(--danger);">Aula 3 ya está ocupada ese horario</div>
            <div style="font-size:12.5px; color:var(--danger); margin-top:2px; opacity:0.9;">Miércoles 19:00–22:00 la usa <strong>Redes II</strong> (Com. A, Prof. Castillo). Elegí otra aula, otro horario, o cambiá la comisión que ya está.</div>
          </div>
        </div>

        <div style="display:flex; gap:12px;">
          <div class="btn-ghost" style="border:1px solid var(--border); color:var(--ink-soft); font-weight:700; font-size:13.5px; padding:13px 22px; border-radius:14px; text-align:center; cursor:pointer;">
            Cancelar
          </div>
          <div style="flex:1; background:oklch(93% 0.008 260); color:var(--ink-faint); font-weight:700; font-size:13.5px; padding:13px; border-radius:14px; text-align:center; cursor:not-allowed;">
            Guardar comisión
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
