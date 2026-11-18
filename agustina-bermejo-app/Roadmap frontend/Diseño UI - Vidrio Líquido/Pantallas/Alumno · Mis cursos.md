---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Alumno
rol: Alumno
archivo original: AlumnoMisCursos.dc.html
diseño: Vidrio Líquido (Dirección A)
estado: mockup aprobado, sin implementar
---

# Alumno · Mis cursos

Tabs En curso / Terminados. Mapea a CourseEnrollment (cursos cortos), distinto de ProgramEnrollment (carreras).

## Preview

<iframe src="file:///Users/gabriel/Documentos%20No%20SYNC/Obsidian-vault/agustina-bermejo-app/Dise%C3%B1o%20UI%20-%20Vidrio%20L%C3%ADquido/Pantallas/html/Alumno%20%C2%B7%20Mis%20cursos.html" style="width:720px; height:490px; border:1px solid #ccc; border-radius:12px;"></iframe>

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
    .tab { transition: color 0.3s ease; cursor:pointer; }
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

    <div style="flex:1; display:flex; flex-direction:column; gap:20px; min-width:0;">

      <div>
        <div style="display:flex; align-items:center; justify-content:space-between;">
          <div>
            <div style="font-family:'Sora',sans-serif; font-weight:700; font-size:24px; letter-spacing:-0.015em;">Mis cursos</div>
            <div style="color:var(--ink-soft); font-size:14px; margin-top:2px;">Cursos cortos y capacitaciones, fuera del plan de una carrera</div>
          </div>
          <div class="bell" style="position:relative; width:42px; height:42px; border-radius:14px; background:oklch(99% 0.004 240 / 0.6); border:1px solid var(--border); display:flex; align-items:center; justify-content:center;">
            <svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"><path d="M12 3a5 5 0 0 0-5 5v3.4c0 .6-.2 1.2-.6 1.7L5 15.4V17h14v-1.6l-1.4-2.3a2.7 2.7 0 0 1-.6-1.7V8a5 5 0 0 0-5-5z"/><path d="M10 20a2 2 0 0 0 4 0"/></svg>
            <span style="position:absolute; top:-3px; right:-3px; width:15px; height:15px; border-radius:50%; background:var(--danger); border:2px solid var(--bg1); display:flex; align-items:center; justify-content:center; color:white; font-size:8.5px; font-weight:700;">3</span>
          </div>
        </div>

      <div style="display:flex; gap:26px; border-bottom:1px solid var(--border); padding-bottom:2px;">
        <div class="tab" style="padding:8px 2px; font-weight:700; font-size:14.5px; color:var(--ink); border-bottom:2.5px solid var(--accent);">En curso</div>
        <div class="tab" style="padding:8px 2px; font-weight:600; font-size:14.5px; color:var(--ink-faint); border-bottom:2.5px solid transparent;">Terminados</div>
      </div>

      <div style="display:grid; grid-template-columns: repeat(3, minmax(0, 1fr)); gap:18px;">

        <div class="card" style="padding:22px; display:flex; flex-direction:column; gap:14px;">
          <div style="display:flex; align-items:center; justify-content:space-between;">
            <div style="width:40px; height:40px; border-radius:13px; background:var(--accent-soft); display:flex; align-items:center; justify-content:center; color:var(--accent);">
              <svg width="19" height="19" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="4" width="18" height="17" rx="2.5"/><path d="M3 9h18"/></svg>
            </div>
            <span style="background:var(--success-bg); color:var(--success); font-size:11.5px; font-weight:700; padding:5px 12px; border-radius:100px;">En curso</span>
          </div>
          <div>
            <div style="font-weight:700; font-size:15.5px;">Curso de Excel Avanzado</div>
            <div style="color:var(--ink-faint); font-size:12.5px; margin-top:3px;">Prof. Daniela Ortiz &middot; sábados</div>
          </div>
          <div>
            <div style="display:flex; justify-content:space-between; font-size:12px; color:var(--ink-faint); margin-bottom:6px;"><span>Progreso</span><span>60%</span></div>
            <div style="height:6px; border-radius:100px; background:oklch(93% 0.008 260);"><div style="width:60%; height:100%; border-radius:100px; background:linear-gradient(90deg, var(--accent), var(--accent-2));"></div></div>
          </div>
        </div>

        <div class="card" style="padding:22px; display:flex; flex-direction:column; gap:14px;">
          <div style="display:flex; align-items:center; justify-content:space-between;">
            <div style="width:40px; height:40px; border-radius:13px; background:var(--accent-soft); display:flex; align-items:center; justify-content:center; color:var(--accent);">
              <svg width="19" height="19" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="4" width="18" height="17" rx="2.5"/><path d="M3 9h18"/></svg>
            </div>
            <span style="background:var(--success-bg); color:var(--success); font-size:11.5px; font-weight:700; padding:5px 12px; border-radius:100px;">En curso</span>
          </div>
          <div>
            <div style="font-weight:700; font-size:15.5px;">Inglés Conversacional B1</div>
            <div style="color:var(--ink-faint); font-size:12.5px; margin-top:3px;">Prof. James Wilson &middot; martes y jueves</div>
          </div>
          <div>
            <div style="display:flex; justify-content:space-between; font-size:12px; color:var(--ink-faint); margin-bottom:6px;"><span>Progreso</span><span>35%</span></div>
            <div style="height:6px; border-radius:100px; background:oklch(93% 0.008 260);"><div style="width:35%; height:100%; border-radius:100px; background:linear-gradient(90deg, var(--accent), var(--accent-2));"></div></div>
          </div>
        </div>

        <div class="card" style="padding:22px; display:flex; flex-direction:column; align-items:center; justify-content:center; gap:10px; border-style:dashed; opacity:0.75; cursor:pointer;">
          <div style="width:40px; height:40px; border-radius:13px; background:oklch(93% 0.008 260); display:flex; align-items:center; justify-content:center; color:var(--ink-faint);">
            <svg width="19" height="19" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 5v14M5 12h14"/></svg>
          </div>
          <div style="color:var(--ink-faint); font-size:13px; font-weight:600;">Ver oferta de cursos</div>
        </div>

      </div>

    </div>
  </div>
</div>
</x-dc>
</body>
</html>

```
