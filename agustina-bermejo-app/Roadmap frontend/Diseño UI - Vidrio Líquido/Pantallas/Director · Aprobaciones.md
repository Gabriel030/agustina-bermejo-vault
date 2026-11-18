---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Director
rol: Director
archivo original: DirectorAprobaciones.dc.html
diseño: Vidrio Líquido (Dirección A)
estado: mockup en revisión — ampliado con un 3er tipo de trámite
---

# Director · Aprobaciones

RF-DI-03/05. Trámites de egreso (GraduationRequest) y excepciones (DirectorApprovalRequest) esperando decisión. **Actualizado (2026-08-29)**: se sumó un 3er KPI y una 3ra sección, "Configuración de evaluación pendiente" (Épica 3 Fase 5) — a diferencia de egresos/excepciones, acá no hay aprobar/rechazar inline en la fila (la decisión necesita ver fechas y esquema completo primero), cada fila tiene un botón "Ver y decidir" que lleva a [[Director · Revisar configuración de evaluación]]. Todavía no incluye la aprobación de ciclo académico (ver Alta de ciclo · Resumen) — sigue pendiente como un 4to tipo, ver la nota de extensión en [[Spec - Director, aprobaciones]].

## Preview

<iframe src="file:///Users/gabriel/Documentos%20No%20SYNC/Obsidian-vault/agustina-bermejo-app/Dise%C3%B1o%20UI%20-%20Vidrio%20L%C3%ADquido/Pantallas/html/Director%20%C2%B7%20Aprobaciones.html" style="width:720px; height:490px; border:1px solid #ccc; border-radius:12px;"></iframe>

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
    .card { background: var(--surface); backdrop-filter: blur(22px) saturate(160%); -webkit-backdrop-filter: blur(22px) saturate(160%); border: 1px solid var(--border); border-radius: 22px; box-shadow: 0 1px 2px oklch(30% 0.03 260 / 0.04), 0 12px 32px -12px oklch(30% 0.05 260 / 0.18); transition: transform 0.45s cubic-bezier(0.22,1,0.36,1), box-shadow 0.45s cubic-bezier(0.22,1,0.36,1); }
    .card:hover { transform: translateY(-3px); box-shadow: 0 1px 2px oklch(30% 0.03 260 / 0.05), 0 20px 40px -14px oklch(30% 0.08 250 / 0.28); }
    .navitem { transition: background 0.35s cubic-bezier(0.22,1,0.36,1), color 0.35s cubic-bezier(0.22,1,0.36,1), transform 0.35s cubic-bezier(0.22,1,0.36,1); }
    .navitem:hover { transform: translateX(3px); }
    .btn { transition: transform 0.3s cubic-bezier(0.22,1,0.36,1); }
    .btn:hover { transform: translateY(-2px) scale(1.015); }
    .btn-ghost:hover { background: oklch(99% 0.004 240 / 0.9); }
    .bell { transition: transform 0.25s cubic-bezier(0.22,1,0.36,1), background 0.25s ease; cursor:pointer; }
    .bell:hover { transform: scale(1.06); background: oklch(99% 0.004 240 / 0.9) !important; }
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
        <div class="navitem" style="display:flex; align-items:center; gap:12px; padding:11px 14px; border-radius:14px; background:linear-gradient(135deg, var(--accent-soft), oklch(93% 0.03 290 / 0.5)); color:var(--accent); font-weight:600; font-size:14px;">
          <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"><path d="M9 12.2l2 2 4-4.4"/><circle cx="12" cy="12" r="9"/></svg>
          Aprobaciones
        </div>
        <div class="navitem" style="display:flex; align-items:center; gap:12px; padding:11px 14px; border-radius:14px; color:var(--ink-soft); font-weight:500; font-size:14px; cursor:pointer;">
          <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"><path d="M17 21v-2a4 4 0 0 0-4-4H7a4 4 0 0 0-4 4v2"/><circle cx="10" cy="7" r="4"/></svg>
          Legajos
        </div>
        <div class="navitem" style="display:flex; align-items:center; gap:12px; padding:11px 14px; border-radius:14px; color:var(--ink-soft); font-weight:500; font-size:14px; cursor:pointer;">
          <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"><path d="M20 7h-9M14 17H5"/><circle cx="17" cy="17" r="3"/><circle cx="7" cy="7" r="3"/></svg>
          Personal
        </div>
      </div>
      <div style="flex:1;"></div>
      <div class="navitem" style="display:flex; align-items:center; gap:12px; padding:11px 14px; border-radius:14px; color:var(--ink-faint); font-weight:500; font-size:14px; cursor:pointer;">
        <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"><path d="M9 21H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h4"/><path d="M16 17l5-5-5-5"/><path d="M21 12H9"/></svg>
        Cerrar sesión
      </div>
    </div>

    <div style="flex:1; display:flex; flex-direction:column; gap:20px; min-width:0;">

      <div style="display:flex; align-items:center; justify-content:space-between;">
        <div>
          <div style="font-family:'Sora',sans-serif; font-weight:700; font-size:24px; letter-spacing:-0.015em;">Aprobaciones pendientes</div>
          <div style="color:var(--ink-soft); font-size:14px; margin-top:2px;">Trámites de egreso y excepciones esperando tu decisión</div>
        </div>
        <div class="bell" style="position:relative; width:42px; height:42px; border-radius:14px; background:oklch(99% 0.004 240 / 0.6); border:1px solid var(--border); display:flex; align-items:center; justify-content:center;">
          <svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"><path d="M12 3a5 5 0 0 0-5 5v3.4c0 .6-.2 1.2-.6 1.7L5 15.4V17h14v-1.6l-1.4-2.3a2.7 2.7 0 0 1-.6-1.7V8a5 5 0 0 0-5-5z"/><path d="M10 20a2 2 0 0 0 4 0"/></svg>
          <span style="position:absolute; top:-3px; right:-3px; width:15px; height:15px; border-radius:50%; background:var(--danger); border:2px solid var(--bg1); display:flex; align-items:center; justify-content:center; color:white; font-size:8.5px; font-weight:700;">1</span>
        </div>
      </div>

      <div style="display:grid; grid-template-columns: repeat(2, minmax(0, 1fr)); gap:16px;">
        <div class="card" style="padding:20px;">
          <div style="color:var(--ink-faint); font-size:12.5px; font-weight:600; letter-spacing:0.02em; text-transform:uppercase;">Egresos por aprobar</div>
          <div style="font-family:'Sora',sans-serif; font-weight:700; font-size:30px; margin-top:8px;">3</div>
        </div>
        <div class="card" style="padding:20px;">
          <div style="color:var(--ink-faint); font-size:12.5px; font-weight:600; letter-spacing:0.02em; text-transform:uppercase;">Excepciones por decidir</div>
          <div style="font-family:'Sora',sans-serif; font-weight:700; font-size:30px; margin-top:8px;">2</div>
        </div>
      </div>

      <div style="display:flex; gap:20px; flex:1; min-height:0;">

        <div class="card" style="flex:1; padding:22px; display:flex; flex-direction:column; min-width:0;">
          <div style="font-family:'Sora',sans-serif; font-weight:600; font-size:16px; margin-bottom:16px;">Trámites de egreso</div>
          <div style="display:flex; flex-direction:column; gap:12px;">

            <div style="padding:16px; border-radius:18px; background:oklch(99% 0.004 240 / 0.5);">
              <div style="display:flex; align-items:center; justify-content:space-between;">
                <div style="font-weight:700; font-size:14.5px;">Julián Herrera</div>
                <span style="background:var(--success-bg); color:var(--success); font-size:11px; font-weight:700; padding:4px 11px; border-radius:100px;">ADMIN_VERIFIED</span>
              </div>
              <div style="color:var(--ink-faint); font-size:12.5px; margin-top:3px;">Tecnicatura en Desarrollo de Software &middot; sin deuda</div>
              <div style="display:flex; gap:10px; margin-top:12px;">
                <div class="btn btn-ghost" style="border:1px solid var(--border); color:var(--ink-soft); font-weight:600; font-size:12.5px; padding:8px 16px; border-radius:10px; cursor:pointer;">Rechazar</div>
                <div class="btn" style="background:linear-gradient(135deg, var(--accent), var(--accent-2)); color:white; font-weight:700; font-size:12.5px; padding:8px 18px; border-radius:10px; cursor:pointer;">Aprobar egreso</div>
              </div>
            </div>

            <div style="padding:16px; border-radius:18px; background:oklch(99% 0.004 240 / 0.5);">
              <div style="display:flex; align-items:center; justify-content:space-between;">
                <div style="font-weight:700; font-size:14.5px;">Micaela Vega</div>
                <span style="background:var(--success-bg); color:var(--success); font-size:11px; font-weight:700; padding:4px 11px; border-radius:100px;">ADMIN_VERIFIED</span>
              </div>
              <div style="color:var(--ink-faint); font-size:12.5px; margin-top:3px;">Tecnicatura en Administración &middot; sin deuda</div>
              <div style="display:flex; gap:10px; margin-top:12px;">
                <div class="btn btn-ghost" style="border:1px solid var(--border); color:var(--ink-soft); font-weight:600; font-size:12.5px; padding:8px 16px; border-radius:10px; cursor:pointer;">Rechazar</div>
                <div class="btn" style="background:linear-gradient(135deg, var(--accent), var(--accent-2)); color:white; font-weight:700; font-size:12.5px; padding:8px 18px; border-radius:10px; cursor:pointer;">Aprobar egreso</div>
              </div>
            </div>

            <div style="padding:16px; border-radius:18px; background:oklch(99% 0.004 240 / 0.5); opacity:0.6;">
              <div style="display:flex; align-items:center; justify-content:space-between;">
                <div style="font-weight:700; font-size:14.5px;">Ezequiel Paz</div>
                <span style="background:var(--warning-bg); color:var(--warning); font-size:11px; font-weight:700; padding:4px 11px; border-radius:100px;">REQUESTED</span>
              </div>
              <div style="color:var(--ink-faint); font-size:12.5px; margin-top:3px;">Tecnicatura en Desarrollo de Software &middot; deuda pendiente de verificar</div>
            </div>

          </div>
        </div>

        <div class="card" style="flex:1; padding:22px; display:flex; flex-direction:column; min-width:0;">
          <div style="font-family:'Sora',sans-serif; font-weight:600; font-size:16px; margin-bottom:16px;">Excepciones del Director</div>
          <div style="display:flex; flex-direction:column; gap:12px;">

            <div style="padding:16px; border-radius:18px; background:oklch(99% 0.004 240 / 0.5);">
              <div style="display:flex; align-items:center; justify-content:space-between;">
                <div style="font-weight:700; font-size:14.5px;">Camila Ríos</div>
                <span style="background:var(--accent-soft); color:var(--accent); font-size:11px; font-weight:700; padding:4px 11px; border-radius:100px;">LATE_EXAM</span>
              </div>
              <div style="color:var(--ink-faint); font-size:12.5px; margin-top:6px; line-height:1.5;">"Llegó tarde a la mesa por paro de transporte, pide inscripción fuera de ventana."</div>
              <div style="display:flex; gap:10px; margin-top:12px;">
                <div class="btn btn-ghost" style="border:1px solid var(--border); color:var(--ink-soft); font-weight:600; font-size:12.5px; padding:8px 16px; border-radius:10px; cursor:pointer;">Rechazar</div>
                <div class="btn" style="background:linear-gradient(135deg, var(--accent), var(--accent-2)); color:white; font-weight:700; font-size:12.5px; padding:8px 18px; border-radius:10px; cursor:pointer;">Aprobar</div>
              </div>
            </div>

            <div style="padding:16px; border-radius:18px; background:oklch(99% 0.004 240 / 0.5);">
              <div style="display:flex; align-items:center; justify-content:space-between;">
                <div style="font-weight:700; font-size:14.5px;">Franco Cabral</div>
                <span style="background:var(--accent-soft); color:var(--accent); font-size:11px; font-weight:700; padding:4px 11px; border-radius:100px;">PREREQUISITE_WAIVER</span>
              </div>
              <div style="color:var(--ink-faint); font-size:12.5px; margin-top:6px; line-height:1.5;">"Cursó la equivalencia en otra institución, pide condonar la correlativa."</div>
              <div style="display:flex; gap:10px; margin-top:12px;">
                <div class="btn btn-ghost" style="border:1px solid var(--border); color:var(--ink-soft); font-weight:600; font-size:12.5px; padding:8px 16px; border-radius:10px; cursor:pointer;">Rechazar</div>
                <div class="btn" style="background:linear-gradient(135deg, var(--accent), var(--accent-2)); color:white; font-weight:700; font-size:12.5px; padding:8px 18px; border-radius:10px; cursor:pointer;">Aprobar</div>
              </div>
            </div>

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
