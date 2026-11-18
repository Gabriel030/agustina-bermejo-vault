---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Direcciones
rol: —
archivo original: Main.dc.html
diseño: Vidrio Líquido (Dirección A)
estado: mockup aprobado, sin implementar
---

# Dirección A · Vidrio Líquido

Glassmorphism evolucionado (tendencia 2026): tarjetas traslúcidas con blur, fondo con gradiente mesh, hover con spring easing. Dirección elegida.

## Preview

<iframe src="file:///Users/gabriel/Documentos%20No%20SYNC/Obsidian-vault/agustina-bermejo-app/Dise%C3%B1o%20UI%20-%20Vidrio%20L%C3%ADquido/Pantallas/html/Direcci%C3%B3n%20A%20%C2%B7%20Vidrio%20L%C3%ADquido.html" style="width:720px; height:490px; border:1px solid #ccc; border-radius:12px;"></iframe>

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
      --bg1: oklch(96% 0.015 240);
      --bg2: oklch(92% 0.03 255);
      --bg3: oklch(94% 0.03 200);
      --surface: oklch(99% 0.004 240 / 0.62);
      --surface-strong: oklch(99% 0.004 240 / 0.86);
      --border: oklch(92% 0.015 240 / 0.7);
      --ink: oklch(26% 0.035 260);
      --ink-soft: oklch(46% 0.025 260);
      --ink-faint: oklch(62% 0.02 260);
      --accent: oklch(62% 0.135 225);
      --accent-2: oklch(64% 0.13 292);
      --accent-soft: oklch(93% 0.045 225);
      --success: oklch(64% 0.12 155);
      --success-bg: oklch(94% 0.05 155);
      --warning: oklch(72% 0.14 78);
      --warning-bg: oklch(95% 0.06 78);
    }
    a { color: var(--accent); }
    a:hover { color: var(--accent-2); }
    .card {
      background: var(--surface);
      backdrop-filter: blur(22px) saturate(160%);
      -webkit-backdrop-filter: blur(22px) saturate(160%);
      border: 1px solid var(--border);
      border-radius: 22px;
      box-shadow: 0 1px 2px oklch(30% 0.03 260 / 0.04), 0 12px 32px -12px oklch(30% 0.05 260 / 0.18);
      transition: transform 0.45s cubic-bezier(0.22, 1, 0.36, 1), box-shadow 0.45s cubic-bezier(0.22, 1, 0.36, 1);
    }
    .card:hover {
      transform: translateY(-3px);
      box-shadow: 0 1px 2px oklch(30% 0.03 260 / 0.05), 0 20px 40px -14px oklch(30% 0.08 250 / 0.28);
    }
    .navitem {
      transition: background 0.35s cubic-bezier(0.22, 1, 0.36, 1), color 0.35s cubic-bezier(0.22, 1, 0.36, 1), transform 0.35s cubic-bezier(0.22, 1, 0.36, 1);
    }
    .navitem:hover { transform: translateX(3px); }
    .pill { transition: transform 0.3s cubic-bezier(0.22, 1, 0.36, 1); }
    .btn { transition: transform 0.3s cubic-bezier(0.22, 1, 0.36, 1), box-shadow 0.3s cubic-bezier(0.22, 1, 0.36, 1); }
    .btn:hover { transform: translateY(-2px) scale(1.015); }
    .btn:active { transform: translateY(0) scale(0.98); }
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
        <div class="navitem" style="display:flex; align-items:center; gap:12px; padding:11px 14px; border-radius:14px; background:linear-gradient(135deg, var(--accent-soft), oklch(93% 0.03 290 / 0.5)); color:var(--accent); font-weight:600; font-size:14px;">
          <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"><path d="M3 11l9-7 9 7"/><path d="M5 10v9a1 1 0 0 0 1 1h4v-6h4v6h4a1 1 0 0 0 1-1v-9"/></svg>
          Inicio
        </div>
        <div class="navitem" style="display:flex; align-items:center; gap:12px; padding:11px 14px; border-radius:14px; color:var(--ink-soft); font-weight:500; font-size:14px; cursor:pointer;">
          <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"><path d="M4 5.5A2.5 2.5 0 0 1 6.5 3H20v15H6.5A2.5 2.5 0 0 0 4 20.5"/><path d="M4 5.5v15A2.5 2.5 0 0 0 6.5 23H20"/></svg>
          Mis materias
        </div>
        <div class="navitem" style="display:flex; align-items:center; gap:12px; padding:11px 14px; border-radius:14px; color:var(--ink-soft); font-weight:500; font-size:14px; cursor:pointer;">
          <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"><path d="M3 3v18h18"/><path d="M7 15l4-5 3 3 5-7"/></svg>
          Notas
        </div>
        <div class="navitem" style="display:flex; align-items:center; gap:12px; padding:11px 14px; border-radius:14px; color:var(--ink-soft); font-weight:500; font-size:14px; cursor:pointer;">
          <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="4.5" width="18" height="16" rx="3"/><path d="M3 9.5h18"/><path d="M9 13.2l1.7 1.7L14.5 11"/></svg>
          Asistencia
        </div>
        <div class="navitem" style="display:flex; align-items:center; gap:12px; padding:11px 14px; border-radius:14px; color:var(--ink-soft); font-weight:500; font-size:14px; cursor:pointer;">
          <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"><path d="M9 3h6l1 3h3v3H5V6h3z"/><path d="M6 9v9a2 2 0 0 0 2 2h8a2 2 0 0 0 2-2V9"/><path d="M9 13h6M9 16.5h6"/></svg>
          Mesas de examen
        </div>
        <div class="navitem" style="display:flex; align-items:center; gap:12px; padding:11px 14px; border-radius:14px; color:var(--ink-soft); font-weight:500; font-size:14px; cursor:pointer;">
          <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"><rect x="2.5" y="5.5" width="19" height="13" rx="2.5"/><path d="M2.5 10h19"/></svg>
          Pagos
        </div>
        <div class="navitem" style="display:flex; align-items:center; gap:12px; padding:11px 14px; border-radius:14px; color:var(--ink-soft); font-weight:500; font-size:14px; cursor:pointer;">
          <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"><path d="M7 3h8l4 4v14a1 1 0 0 1-1 1H7a1 1 0 0 1-1-1V4a1 1 0 0 1 1-1z"/><path d="M15 3v4h4"/><path d="M9 13h6M9 16.5h6"/></svg>
          Constancias
        </div>
        <div class="navitem" style="display:flex; align-items:center; gap:12px; padding:11px 14px; border-radius:14px; color:var(--ink-soft); font-weight:500; font-size:14px; cursor:pointer;">
          <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"><path d="M12 3l8 4v5c0 5-3.4 8.4-8 9-4.6-0.6-8-4-8-9V7z"/><path d="M9 12.2l2 2 4-4.4"/></svg>
          Trámite de egreso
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
          <div style="font-family:'Sora',sans-serif; font-weight:700; font-size:26px; letter-spacing:-0.015em;">Hola, Valentina</div>
          <div style="color:var(--ink-soft); font-size:14px; margin-top:2px;">Tecnicatura en Desarrollo de Software &middot; 2do cuatrimestre 2026</div>
        </div>
        <div style="display:flex; align-items:center; gap:14px;">
          <div class="card" style="width:42px; height:42px; border-radius:14px; display:flex; align-items:center; justify-content:center; cursor:pointer;">
            <svg width="19" height="19" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"><path d="M12 3a5 5 0 0 0-5 5v3.4c0 .6-.2 1.2-.6 1.7L5 15.4V17h14v-1.6l-1.4-2.3a2.7 2.7 0 0 1-.6-1.7V8a5 5 0 0 0-5-5z"/><path d="M10 20a2 2 0 0 0 4 0"/></svg>
          </div>
          <div style="width:42px; height:42px; border-radius:14px; background:linear-gradient(135deg, var(--accent), var(--accent-2)); display:flex; align-items:center; justify-content:center; color:white; font-family:'Sora',sans-serif; font-weight:700; font-size:14px;">VS</div>
        </div>
      </div>

      <div style="display:grid; grid-template-columns: repeat(4, minmax(0, 1fr)); gap:16px;">
        <div class="card" style="padding:20px;">
          <div style="color:var(--ink-faint); font-size:12.5px; font-weight:600; letter-spacing:0.02em; text-transform:uppercase;">Materias en curso</div>
          <div style="font-family:'Sora',sans-serif; font-weight:700; font-size:30px; margin-top:8px;">4</div>
        </div>
        <div class="card" style="padding:20px;">
          <div style="color:var(--ink-faint); font-size:12.5px; font-weight:600; letter-spacing:0.02em; text-transform:uppercase;">Promedio</div>
          <div style="font-family:'Sora',sans-serif; font-weight:700; font-size:30px; margin-top:8px;">8.2</div>
        </div>
        <div class="card" style="padding:20px;">
          <div style="color:var(--ink-faint); font-size:12.5px; font-weight:600; letter-spacing:0.02em; text-transform:uppercase;">Asistencia</div>
          <div style="font-family:'Sora',sans-serif; font-weight:700; font-size:30px; margin-top:8px;">91%</div>
        </div>
        <div class="card" style="padding:20px;">
          <div style="color:var(--ink-faint); font-size:12.5px; font-weight:600; letter-spacing:0.02em; text-transform:uppercase;">Estado de pago</div>
          <div style="display:flex; align-items:center; gap:8px; margin-top:10px;">
            <span class="pill" style="width:9px; height:9px; border-radius:50%; background:var(--warning);"></span>
            <span style="font-family:'Sora',sans-serif; font-weight:600; font-size:17px;">Cuota pendiente</span>
          </div>
        </div>
      </div>

      <div style="display:flex; gap:20px; flex:1; min-height:0;">

        <div class="card" style="flex:1.6; padding:22px 22px 10px; display:flex; flex-direction:column; min-width:0;">
          <div style="font-family:'Sora',sans-serif; font-weight:600; font-size:16px; margin-bottom:14px;">Mis materias</div>
          <div style="display:flex; flex-direction:column; gap:10px; overflow:hidden;">

            <div style="display:flex; align-items:center; justify-content:space-between; padding:13px 16px; border-radius:16px; background:oklch(99% 0.004 240 / 0.5);">
              <div>
                <div style="font-weight:600; font-size:14.5px;">Programación II</div>
                <div style="color:var(--ink-faint); font-size:12.5px; margin-top:2px;">Com. A &middot; Prof. Fernández</div>
              </div>
              <span style="background:var(--success-bg); color:var(--success); font-size:12px; font-weight:700; padding:5px 12px; border-radius:100px;">Regular</span>
            </div>

            <div style="display:flex; align-items:center; justify-content:space-between; padding:13px 16px; border-radius:16px; background:oklch(99% 0.004 240 / 0.5);">
              <div>
                <div style="font-weight:600; font-size:14.5px;">Base de Datos</div>
                <div style="color:var(--ink-faint); font-size:12.5px; margin-top:2px;">Com. B &middot; Prof. Nardelli</div>
              </div>
              <span style="background:var(--accent-soft); color:var(--accent); font-size:12px; font-weight:700; padding:5px 12px; border-radius:100px;">En curso</span>
            </div>

            <div style="display:flex; align-items:center; justify-content:space-between; padding:13px 16px; border-radius:16px; background:oklch(99% 0.004 240 / 0.5);">
              <div>
                <div style="font-weight:600; font-size:14.5px;">Redes y Comunicaciones</div>
                <div style="color:var(--ink-faint); font-size:12.5px; margin-top:2px;">Com. A &middot; Prof. Castillo</div>
              </div>
              <span style="background:var(--success-bg); color:var(--success); font-size:12px; font-weight:700; padding:5px 12px; border-radius:100px;">Regular</span>
            </div>

            <div style="display:flex; align-items:center; justify-content:space-between; padding:13px 16px; border-radius:16px; background:oklch(99% 0.004 240 / 0.5);">
              <div>
                <div style="font-weight:600; font-size:14.5px;">Inglés Técnico</div>
                <div style="color:var(--ink-faint); font-size:12.5px; margin-top:2px;">Com. C &middot; Prof. Ibarra</div>
              </div>
              <span style="background:var(--accent-soft); color:var(--accent); font-size:12px; font-weight:700; padding:5px 12px; border-radius:100px;">En curso</span>
            </div>

          </div>
        </div>

        <div class="card" style="flex:1; padding:22px; display:flex; flex-direction:column; min-width:0;">
          <div style="font-family:'Sora',sans-serif; font-weight:600; font-size:16px; margin-bottom:14px;">Próximos vencimientos</div>
          <div style="display:flex; flex-direction:column; gap:16px;">

            <div style="display:flex; gap:12px;">
              <div style="width:8px; height:8px; border-radius:50%; background:var(--warning); margin-top:6px; flex-shrink:0;"></div>
              <div>
                <div style="font-weight:600; font-size:13.5px;">Cuota 3 &middot; $15.000</div>
                <div style="color:var(--ink-faint); font-size:12.5px; margin-top:2px;">Vence el 30 de agosto</div>
              </div>
            </div>

            <div style="display:flex; gap:12px;">
              <div style="width:8px; height:8px; border-radius:50%; background:var(--accent); margin-top:6px; flex-shrink:0;"></div>
              <div>
                <div style="font-weight:600; font-size:13.5px;">Mesa de examen: Programación I</div>
                <div style="color:var(--ink-faint); font-size:12.5px; margin-top:2px;">15 de septiembre</div>
              </div>
            </div>

            <div style="display:flex; gap:12px;">
              <div style="width:8px; height:8px; border-radius:50%; background:var(--ink-faint); margin-top:6px; flex-shrink:0;"></div>
              <div>
                <div style="font-weight:600; font-size:13.5px;">Cierre de inscripción a comisiones</div>
                <div style="color:var(--ink-faint); font-size:12.5px; margin-top:2px;">3er cuatrimestre &middot; 20 de octubre</div>
              </div>
            </div>

          </div>
        </div>

      </div>

      <div style="display:flex; gap:16px;">
        <div class="card btn" style="flex:1; padding:16px 20px; display:flex; align-items:center; gap:14px; cursor:pointer;">
          <div style="width:38px; height:38px; border-radius:12px; background:var(--accent-soft); display:flex; align-items:center; justify-content:center; color:var(--accent); flex-shrink:0;">
            <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"><path d="M12 3v13"/><path d="M6.5 11.5L12 17l5.5-5.5"/><path d="M4 20h16"/></svg>
          </div>
          <div>
            <div style="font-weight:600; font-size:14px;">Descargar constancia</div>
            <div style="color:var(--ink-faint); font-size:12.5px;">Alumno regular, en PDF</div>
          </div>
        </div>
        <div class="card" style="flex:1; padding:16px 20px; display:flex; align-items:center; gap:14px; opacity:0.55;">
          <div style="width:38px; height:38px; border-radius:12px; background:oklch(93% 0.01 260); display:flex; align-items:center; justify-content:center; color:var(--ink-faint); flex-shrink:0;">
            <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"><path d="M12 3l8 4v5c0 5-3.4 8.4-8 9-4.6-0.6-8-4-8-9V7z"/></svg>
          </div>
          <div>
            <div style="font-weight:600; font-size:14px;">Solicitar trámite de egreso</div>
            <div style="color:var(--ink-faint); font-size:12.5px;">Todavía te faltan materias obligatorias</div>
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
