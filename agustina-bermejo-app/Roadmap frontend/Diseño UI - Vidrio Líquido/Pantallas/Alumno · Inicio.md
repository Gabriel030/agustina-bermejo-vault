---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Alumno
rol: Alumno
archivo original: AlumnoInicio.dc.html
diseño: Vidrio Líquido (Dirección A)
estado: mockup aprobado, sin implementar
---

# Alumno · Inicio

Banner institucional + info general + feed "Novedades" (recordatorios automáticos + avisos del Docente, activa RF-DO-08 que estaba pospuesto — entidad nueva chica) + "De tu interés" v1 simple (cursos no cursados, sin modelo de preferencias todavía).

## Preview

<iframe src="file:///Users/gabriel/Documentos%20No%20SYNC/Obsidian-vault/agustina-bermejo-app/Dise%C3%B1o%20UI%20-%20Vidrio%20L%C3%ADquido/Pantallas/html/Alumno%20%C2%B7%20Inicio.html" style="width:720px; height:490px; border:1px solid #ccc; border-radius:12px;"></iframe>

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
      --accent-2-soft: oklch(93% 0.035 292);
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
    .dot { transition: width 0.35s cubic-bezier(0.22,1,0.36,1), background 0.35s ease; }
    .arrow { transition: background 0.25s ease, transform 0.25s ease; cursor:pointer; }
    .arrow:hover { background: oklch(100% 0 0 / 0.35); transform: scale(1.06); }
    .feed-item { transition: background 0.25s ease, transform 0.3s cubic-bezier(0.22,1,0.36,1); }
    .feed-item:hover { background: oklch(99% 0.004 240 / 0.8); transform: translateX(2px); }
    .interest-card { transition: transform 0.35s cubic-bezier(0.22,1,0.36,1), box-shadow 0.35s cubic-bezier(0.22,1,0.36,1); cursor:pointer; }
    .interest-card:hover { transform: translateY(-3px); box-shadow: 0 14px 26px -12px oklch(30% 0.08 250 / 0.22); }
    .scroller::-webkit-scrollbar { height: 0; }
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
        <div class="navitem" style="display:flex; align-items:center; gap:12px; padding:11px 14px; border-radius:14px; background:linear-gradient(135deg, var(--accent-soft), oklch(93% 0.03 290 / 0.5)); color:var(--accent); font-weight:600; font-size:14px;">
          <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"><path d="M3 11l9-7 9 7"/><path d="M5 10v9a1 1 0 0 0 1 1h4v-6h4v6h4a1 1 0 0 0 1-1v-9"/></svg>
          Inicio
        </div>
        <div class="navitem" style="display:flex; align-items:center; gap:12px; padding:11px 14px; border-radius:14px; color:var(--ink-soft); font-weight:500; font-size:14px; cursor:pointer;">
          <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="4" width="18" height="17" rx="2.5"/><path d="M3 9h18"/><path d="M8 3v3M16 3v3"/></svg>
          Mis cursos
        </div>
        <div class="navitem" style="display:flex; align-items:center; gap:12px; padding:11px 14px; border-radius:14px; color:var(--ink-soft); font-weight:500; font-size:14px; cursor:pointer;">
          <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"><path d="M12 3l8 4v5c0 5-3.4 8.4-8 9-4.6-0.6-8-4-8-9V7z"/><path d="M9 12.2l2 2 4-4.4"/></svg>
          Mis carreras
        </div>
        <div style="height:1px; background:var(--border); margin:8px 10px;"></div>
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
          <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"><path d="M9 21H5a2 2 0 0 1-2-2v-1a5 5 0 0 1 5-5h1"/><circle cx="9" cy="7" r="4"/><path d="M15 3l6 3-6 3-6-3z"/><path d="M21 6v5c0 3-2.7 5.5-6 6.5-3.3-1-6-3.5-6-6.5V6"/></svg>
          Trámite de egreso
        </div>
      </div>

      <div style="flex:1;"></div>
      <div class="navitem" style="display:flex; align-items:center; gap:12px; padding:11px 14px; border-radius:14px; color:var(--ink-soft); font-weight:500; font-size:14px; cursor:pointer;">
        <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="3"/><path d="M19.4 15a1.65 1.65 0 0 0 .33 1.82l.06.06a2 2 0 1 1-2.83 2.83l-.06-.06a1.65 1.65 0 0 0-1.82-.33 1.65 1.65 0 0 0-1 1.51V21a2 2 0 0 1-4 0v-.09A1.65 1.65 0 0 0 9 19.4a1.65 1.65 0 0 0-1.82.33l-.06.06a2 2 0 1 1-2.83-2.83l.06-.06A1.65 1.65 0 0 0 4.68 15a1.65 1.65 0 0 0-1.51-1H3a2 2 0 0 1 0-4h.09A1.65 1.65 0 0 0 4.6 9a1.65 1.65 0 0 0-.33-1.82l-.06-.06a2 2 0 1 1 2.83-2.83l.06.06A1.65 1.65 0 0 0 9 4.6a1.65 1.65 0 0 0 1-1.51V3a2 2 0 0 1 4 0v.09a1.65 1.65 0 0 0 1 1.51 1.65 1.65 0 0 0 1.82-.33l.06-.06a2 2 0 1 1 2.83 2.83l-.06.06A1.65 1.65 0 0 0 19.4 9a1.65 1.65 0 0 0 1.51 1H21a2 2 0 0 1 0 4h-.09a1.65 1.65 0 0 0-1.51 1z"/></svg>
        Opciones
      </div>
      <div class="navitem" style="display:flex; align-items:center; gap:12px; padding:11px 14px; border-radius:14px; color:var(--ink-faint); font-weight:500; font-size:14px; cursor:pointer;">
        <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"><path d="M9 21H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h4"/><path d="M16 17l5-5-5-5"/><path d="M21 12H9"/></svg>
        Cerrar sesión
      </div>
    </div>

    <div style="flex:1; display:flex; flex-direction:column; gap:16px; min-width:0; overflow:hidden;">

      <div class="card" style="position:relative; height:132px; padding:0; overflow:hidden; flex-shrink:0; background:linear-gradient(120deg, oklch(58% 0.14 230), oklch(60% 0.15 270));">
        <div style="position:absolute; inset:0; background: radial-gradient(circle at 80% 20%, oklch(100% 0 0 / 0.18), transparent 55%);"></div>
        <div style="position:relative; z-index:1; height:100%; display:flex; flex-direction:column; justify-content:center; padding:24px 40px; color:white; max-width:680px;">
          <div style="font-size:11.5px; font-weight:700; letter-spacing:0.08em; text-transform:uppercase; opacity:0.85; margin-bottom:6px;">Novedad institucional</div>
          <div style="font-family:'Sora',sans-serif; font-weight:700; font-size:21px; letter-spacing:-0.01em; margin-bottom:4px;">Inscripción al 3er cuatrimestre ya está abierta</div>
          <div style="font-size:13px; opacity:0.9;">Del 1 al 20 de octubre &middot; consultá la oferta de comisiones en tu carrera</div>
        </div>
        <div class="arrow" style="position:absolute; left:14px; top:50%; transform:translateY(-50%); width:30px; height:30px; border-radius:10px; background:oklch(100% 0 0 / 0.18); display:flex; align-items:center; justify-content:center; color:white;">
          <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="M15 18l-6-6 6-6"/></svg>
        </div>
        <div class="arrow" style="position:absolute; right:14px; top:50%; transform:translateY(-50%); width:30px; height:30px; border-radius:10px; background:oklch(100% 0 0 / 0.18); display:flex; align-items:center; justify-content:center; color:white;">
          <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="M9 18l6-6-6-6"/></svg>
        </div>
        <div style="position:absolute; bottom:12px; left:0; right:0; display:flex; justify-content:center; gap:6px;">
          <div class="dot" style="width:18px; height:5px; border-radius:100px; background:white;"></div>
          <div class="dot" style="width:5px; height:5px; border-radius:100px; background:oklch(100% 0 0 / 0.45);"></div>
          <div class="dot" style="width:5px; height:5px; border-radius:100px; background:oklch(100% 0 0 / 0.45);"></div>
        </div>
      </div>

      <div class="card" style="padding:14px 24px; display:flex; align-items:center; gap:0; flex-shrink:0;">
        <div style="width:42px; height:42px; border-radius:14px; background:linear-gradient(135deg, var(--accent), var(--accent-2)); display:flex; align-items:center; justify-content:center; color:white; font-family:'Sora',sans-serif; font-weight:700; font-size:15px; flex-shrink:0;">VS</div>
        <div style="margin-left:14px; padding-right:24px; border-right:1px solid var(--border);">
          <div style="font-family:'Sora',sans-serif; font-weight:700; font-size:14.5px;">Valentina Suárez</div>
          <div style="color:var(--ink-faint); font-size:11.5px; margin-top:1px;">Legajo N° 4521</div>
        </div>
        <div style="margin-left:24px; padding-right:24px; border-right:1px solid var(--border);">
          <div style="color:var(--ink-faint); font-size:10.5px; font-weight:600; text-transform:uppercase; letter-spacing:0.02em;">Carrera</div>
          <div style="font-weight:600; font-size:12.5px; margin-top:2px;">Tec. en Desarrollo de Software</div>
        </div>
        <div style="margin-left:24px; padding-right:24px; border-right:1px solid var(--border); display:flex; align-items:center; gap:6px;">
          <span style="width:7px; height:7px; border-radius:50%; background:var(--success);"></span>
          <span style="font-weight:600; font-size:12.5px;">Alumno regular</span>
        </div>
        <div style="margin-left:24px; display:flex; align-items:center; gap:6px;">
          <span style="width:7px; height:7px; border-radius:50%; background:var(--warning);"></span>
          <span style="font-weight:600; font-size:12.5px;">Cuota pendiente</span>
        </div>
        <div style="flex:1;"></div>
        <div class="bell" style="position:relative; width:34px; height:34px; border-radius:12px; background:oklch(99% 0.004 240 / 0.6); border:1px solid var(--border); display:flex; align-items:center; justify-content:center;">
          <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"><path d="M12 3a5 5 0 0 0-5 5v3.4c0 .6-.2 1.2-.6 1.7L5 15.4V17h14v-1.6l-1.4-2.3a2.7 2.7 0 0 1-.6-1.7V8a5 5 0 0 0-5-5z"/><path d="M10 20a2 2 0 0 0 4 0"/></svg>
          <span style="position:absolute; top:-3px; right:-3px; width:14px; height:14px; border-radius:50%; background:var(--danger); border:2px solid var(--bg1); display:flex; align-items:center; justify-content:center; color:white; font-size:8px; font-weight:700;">3</span>
        </div>
      </div>

      <div style="display:flex; gap:16px; flex:1; min-height:0;">

        <div class="card" style="flex:1.6; padding:20px 22px; display:flex; flex-direction:column; min-width:0;">
          <div style="display:flex; align-items:center; justify-content:space-between; margin-bottom:12px;">
            <div style="font-family:'Sora',sans-serif; font-weight:600; font-size:15px;">Novedades</div>
            <a href="#" style="font-size:12px; font-weight:600;">Ver todas</a>
          </div>
          <div style="display:flex; flex-direction:column; gap:6px; overflow:hidden;">

            <div class="feed-item" style="display:flex; gap:12px; padding:10px 10px; border-radius:14px;">
              <div style="width:32px; height:32px; border-radius:10px; background:var(--accent-2-soft); color:var(--accent-2); display:flex; align-items:center; justify-content:center; flex-shrink:0;">
                <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"><path d="M4 4h16v13H7l-3 3z"/></svg>
              </div>
              <div style="min-width:0;">
                <div style="display:flex; align-items:center; gap:8px;">
                  <span style="background:var(--accent-2-soft); color:var(--accent-2); font-size:10px; font-weight:700; padding:2px 8px; border-radius:100px; text-transform:uppercase; letter-spacing:0.02em;">Aviso del docente</span>
                  <span style="color:var(--ink-faint); font-size:11px;">hace 2 horas</span>
                </div>
                <div style="font-weight:600; font-size:13px; margin-top:4px;">Prof. Fernández &middot; Programación II</div>
                <div style="color:var(--ink-soft); font-size:12.5px; margin-top:1px;">Se pospone el TP3 al lunes 1/9.</div>
              </div>
            </div>

            <div class="feed-item" style="display:flex; gap:12px; padding:10px 10px; border-radius:14px;">
              <div style="width:32px; height:32px; border-radius:10px; background:var(--accent-soft); color:var(--accent); display:flex; align-items:center; justify-content:center; flex-shrink:0;">
                <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="4.5" width="18" height="16" rx="3"/><path d="M3 9.5h18M8 3v3M16 3v3"/></svg>
              </div>
              <div style="min-width:0;">
                <div style="display:flex; align-items:center; gap:8px;">
                  <span style="background:var(--accent-soft); color:var(--accent); font-size:10px; font-weight:700; padding:2px 8px; border-radius:100px; text-transform:uppercase; letter-spacing:0.02em;">Recordatorio</span>
                  <span style="color:var(--ink-faint); font-size:11px;">en 3 días</span>
                </div>
                <div style="font-weight:600; font-size:13px; margin-top:4px;">Mesa de examen: Programación I</div>
                <div style="color:var(--ink-soft); font-size:12.5px; margin-top:1px;">15 de septiembre, estás anotado/a.</div>
              </div>
            </div>

            <div class="feed-item" style="display:flex; gap:12px; padding:10px 10px; border-radius:14px;">
              <div style="width:32px; height:32px; border-radius:10px; background:var(--warning-bg); color:var(--warning); display:flex; align-items:center; justify-content:center; flex-shrink:0;">
                <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"><rect x="2.5" y="5.5" width="19" height="13" rx="2.5"/><path d="M2.5 10h19"/></svg>
              </div>
              <div style="min-width:0;">
                <div style="display:flex; align-items:center; gap:8px;">
                  <span style="background:var(--warning-bg); color:var(--warning); font-size:10px; font-weight:700; padding:2px 8px; border-radius:100px; text-transform:uppercase; letter-spacing:0.02em;">Recordatorio</span>
                  <span style="color:var(--ink-faint); font-size:11px;">en 4 días</span>
                </div>
                <div style="font-weight:600; font-size:13px; margin-top:4px;">Cuota 3 vence pronto</div>
                <div style="color:var(--ink-soft); font-size:12.5px; margin-top:1px;">$15.000 &middot; vence el 30 de agosto.</div>
              </div>
            </div>

            <div class="feed-item" style="display:flex; gap:12px; padding:10px 10px; border-radius:14px;">
              <div style="width:32px; height:32px; border-radius:10px; background:var(--accent-2-soft); color:var(--accent-2); display:flex; align-items:center; justify-content:center; flex-shrink:0;">
                <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"><path d="M4 4h16v13H7l-3 3z"/></svg>
              </div>
              <div style="min-width:0;">
                <div style="display:flex; align-items:center; gap:8px;">
                  <span style="background:var(--accent-2-soft); color:var(--accent-2); font-size:10px; font-weight:700; padding:2px 8px; border-radius:100px; text-transform:uppercase; letter-spacing:0.02em;">Aviso del docente</span>
                  <span style="color:var(--ink-faint); font-size:11px;">ayer</span>
                </div>
                <div style="font-weight:600; font-size:13px; margin-top:4px;">Prof. Nardelli &middot; Base de Datos</div>
                <div style="color:var(--ink-soft); font-size:12.5px; margin-top:1px;">Subí material nuevo para la próxima clase.</div>
              </div>
            </div>

          </div>
        </div>

        <div style="flex:1; display:flex; flex-direction:column; gap:16px; min-width:0;">
          <div style="display:grid; grid-template-columns: 1fr 1fr; gap:12px;">
            <div class="card" style="padding:16px 18px;">
              <div style="color:var(--ink-faint); font-size:11px; font-weight:600; text-transform:uppercase;">En curso</div>
              <div style="font-family:'Sora',sans-serif; font-weight:700; font-size:24px; margin-top:6px;">4</div>
            </div>
            <div class="card" style="padding:16px 18px;">
              <div style="color:var(--ink-faint); font-size:11px; font-weight:600; text-transform:uppercase;">Promedio</div>
              <div style="font-family:'Sora',sans-serif; font-weight:700; font-size:24px; margin-top:6px;">8.2</div>
            </div>
          </div>
          <div class="card" style="padding:16px 18px;">
            <div style="color:var(--ink-faint); font-size:11px; font-weight:600; text-transform:uppercase;">Asistencia</div>
            <div style="font-family:'Sora',sans-serif; font-weight:700; font-size:24px; margin-top:6px;">91%</div>
          </div>
          <div class="card btn" style="padding:16px 18px; display:flex; align-items:center; gap:12px; cursor:pointer;">
            <div style="width:34px; height:34px; border-radius:11px; background:var(--accent-soft); display:flex; align-items:center; justify-content:center; color:var(--accent); flex-shrink:0;">
              <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"><path d="M12 3v13"/><path d="M6.5 11.5L12 17l5.5-5.5"/><path d="M4 20h16"/></svg>
            </div>
            <div>
              <div style="font-weight:600; font-size:12.5px;">Descargar constancia</div>
              <div style="color:var(--ink-faint); font-size:11px;">Alumno regular</div>
            </div>
          </div>
        </div>

      </div>

      <div style="flex-shrink:0;">
        <div style="display:flex; align-items:center; justify-content:space-between; margin-bottom:10px;">
          <div style="font-family:'Sora',sans-serif; font-weight:600; font-size:15px;">De tu interés</div>
          <a href="#" style="font-size:12px; font-weight:600;">Ver todos los cursos</a>
        </div>
        <div class="scroller" style="display:flex; gap:14px; overflow-x:auto;">

          <div class="card interest-card" style="min-width:240px; padding:16px 18px; display:flex; flex-direction:column; gap:10px;">
            <div style="width:34px; height:34px; border-radius:11px; background:var(--accent-2-soft); color:var(--accent-2); display:flex; align-items:center; justify-content:center;">
              <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"><path d="M12 20l-8-4V8l8-4 8 4v8z"/><path d="M4 8l8 4 8-4"/><path d="M12 12v8"/></svg>
            </div>
            <div>
              <div style="font-weight:700; font-size:13.5px;">Diseño UX/UI</div>
              <div style="color:var(--ink-faint); font-size:11.5px; margin-top:2px;">Curso corto &middot; 8 semanas</div>
            </div>
          </div>

          <div class="card interest-card" style="min-width:240px; padding:16px 18px; display:flex; flex-direction:column; gap:10px;">
            <div style="width:34px; height:34px; border-radius:11px; background:var(--accent-2-soft); color:var(--accent-2); display:flex; align-items:center; justify-content:center;">
              <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"><path d="M4 5.5A2.5 2.5 0 0 1 6.5 3H20v15H6.5A2.5 2.5 0 0 0 4 20.5"/></svg>
            </div>
            <div>
              <div style="font-weight:700; font-size:13.5px;">Inglés Técnico II</div>
              <div style="color:var(--ink-faint); font-size:11.5px; margin-top:2px;">Curso corto &middot; 12 semanas</div>
            </div>
          </div>

          <div class="card interest-card" style="min-width:240px; padding:16px 18px; display:flex; flex-direction:column; gap:10px;">
            <div style="width:34px; height:34px; border-radius:11px; background:var(--accent-2-soft); color:var(--accent-2); display:flex; align-items:center; justify-content:center;">
              <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"><path d="M12 3a5 5 0 0 0-5 5v3.4c0 .6-.2 1.2-.6 1.7L5 15.4V17h14v-1.6l-1.4-2.3a2.7 2.7 0 0 1-.6-1.7V8a5 5 0 0 0-5-5z"/></svg>
            </div>
            <div>
              <div style="font-weight:700; font-size:13.5px;">Taller de Oratoria</div>
              <div style="color:var(--ink-faint); font-size:11.5px; margin-top:2px;">Curso corto &middot; 4 semanas</div>
            </div>
          </div>

          <div class="card interest-card" style="min-width:240px; padding:16px 18px; display:flex; flex-direction:column; gap:10px;">
            <div style="width:34px; height:34px; border-radius:11px; background:var(--accent-2-soft); color:var(--accent-2); display:flex; align-items:center; justify-content:center;">
              <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="4" width="18" height="17" rx="2.5"/><path d="M3 9h18"/></svg>
            </div>
            <div>
              <div style="font-weight:700; font-size:13.5px;">Excel Avanzado</div>
              <div style="color:var(--ink-faint); font-size:11.5px; margin-top:2px;">Curso corto &middot; 6 semanas</div>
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
