---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Direcciones
rol: —
archivo original: DirectionC.dc.html
diseño: Vidrio Líquido (Dirección A)
estado: mockup aprobado, sin implementar
---

# Dirección C · Aula Cálida

Cálida y humana, paleta ámbar + verde azulado sobre base crema. Tipografía serif itálica, tarjetas grandes y redondeadas. No elegida.

## Preview

<iframe src="file:///Users/gabriel/Documentos%20No%20SYNC/Obsidian-vault/agustina-bermejo-app/Dise%C3%B1o%20UI%20-%20Vidrio%20L%C3%ADquido/Pantallas/html/Direcci%C3%B3n%20C%20%C2%B7%20Aula%20C%C3%A1lida.html" style="width:720px; height:490px; border:1px solid #ccc; border-radius:12px;"></iframe>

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
  <link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Newsreader:ital,wght@0,500;0,600;0,700;1,500&family=Karla:wght@400;500;600;700&display=swap">
  <style>
    * { box-sizing: border-box; }
    body { margin: 0; font-family: 'Karla', system-ui, sans-serif; }
    .warm-root {
      --bg: oklch(96.5% 0.022 80);
      --surface: oklch(99% 0.012 80);
      --surface-sunken: oklch(94.5% 0.03 78);
      --border: oklch(89% 0.03 75);
      --ink: oklch(27% 0.03 55);
      --ink-soft: oklch(46% 0.03 55);
      --ink-faint: oklch(60% 0.025 60);
      --accent: oklch(72% 0.15 75);
      --accent-ink: oklch(38% 0.09 65);
      --accent-soft: oklch(92% 0.06 78);
      --teal: oklch(46% 0.09 168);
      --teal-soft: oklch(91% 0.045 168);
      --warning: oklch(64% 0.16 40);
      --warning-bg: oklch(93% 0.06 45);
    }
    a { color: var(--teal); }
    a:hover { color: oklch(38% 0.09 168); }
    .card {
      background: var(--surface);
      border: 1px solid var(--border);
      border-radius: 26px;
      box-shadow: 0 1px 0 oklch(40% 0.03 60 / 0.03), 0 14px 28px -16px oklch(40% 0.06 60 / 0.16);
      transition: transform 0.4s cubic-bezier(0.22, 1, 0.36, 1), box-shadow 0.4s cubic-bezier(0.22, 1, 0.36, 1);
    }
    .card:hover { transform: translateY(-2px); box-shadow: 0 1px 0 oklch(40% 0.03 60 / 0.03), 0 20px 34px -16px oklch(40% 0.08 60 / 0.22); }
    .navitem { transition: background 0.3s ease, color 0.3s ease, transform 0.3s cubic-bezier(0.22, 1, 0.36, 1); }
    .navitem:hover { transform: translateX(2px); }
    .btn { transition: transform 0.3s cubic-bezier(0.22, 1, 0.36, 1); }
    .btn:hover { transform: translateY(-2px); }
  </style>
</helmet>

<div class="warm-root" style="width:1440px; height:980px; background:var(--bg); color:var(--ink); font-family:'Karla',sans-serif; display:flex; padding:22px; gap:22px;">

  <div class="card" style="width:236px; flex-shrink:0; display:flex; flex-direction:column; padding:26px 18px; background:linear-gradient(175deg, var(--surface), var(--surface-sunken) 130%);">
    <div style="display:flex; align-items:center; gap:11px; padding:0 8px 26px;">
      <div style="width:36px; height:36px; border-radius:12px; background:var(--accent); display:flex; align-items:center; justify-content:center; color:var(--accent-ink); font-family:'Newsreader',serif; font-weight:700; font-size:16px;">AB</div>
      <div style="font-family:'Newsreader',serif; font-weight:600; font-size:16.5px;">Agustina Bermejo</div>
    </div>

    <div style="display:flex; flex-direction:column; gap:3px;">
      <div class="navitem" style="display:flex; align-items:center; gap:12px; padding:11px 14px; border-radius:16px; background:var(--accent-soft); color:var(--accent-ink); font-weight:700; font-size:14px;">
        <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="M3 11l9-7 9 7"/><path d="M5 10v9a1 1 0 0 0 1 1h4v-6h4v6h4a1 1 0 0 0 1-1v-9"/></svg>
        Inicio
      </div>
      <div class="navitem" style="display:flex; align-items:center; gap:12px; padding:11px 14px; border-radius:16px; color:var(--ink-soft); font-weight:500; font-size:14px; cursor:pointer;">
        <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="M4 5.5A2.5 2.5 0 0 1 6.5 3H20v15H6.5A2.5 2.5 0 0 0 4 20.5"/><path d="M4 5.5v15A2.5 2.5 0 0 0 6.5 23H20"/></svg>
        Mis materias
      </div>
      <div class="navitem" style="display:flex; align-items:center; gap:12px; padding:11px 14px; border-radius:16px; color:var(--ink-soft); font-weight:500; font-size:14px; cursor:pointer;">
        <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="M3 3v18h18"/><path d="M7 15l4-5 3 3 5-7"/></svg>
        Notas
      </div>
      <div class="navitem" style="display:flex; align-items:center; gap:12px; padding:11px 14px; border-radius:16px; color:var(--ink-soft); font-weight:500; font-size:14px; cursor:pointer;">
        <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="4.5" width="18" height="16" rx="3"/><path d="M3 9.5h18"/><path d="M9 13.2l1.7 1.7L14.5 11"/></svg>
        Asistencia
      </div>
      <div class="navitem" style="display:flex; align-items:center; gap:12px; padding:11px 14px; border-radius:16px; color:var(--ink-soft); font-weight:500; font-size:14px; cursor:pointer;">
        <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="M9 3h6l1 3h3v3H5V6h3z"/><path d="M6 9v9a2 2 0 0 0 2 2h8a2 2 0 0 0 2-2V9"/><path d="M9 13h6M9 16.5h6"/></svg>
        Mesas de examen
      </div>
      <div class="navitem" style="display:flex; align-items:center; gap:12px; padding:11px 14px; border-radius:16px; color:var(--ink-soft); font-weight:500; font-size:14px; cursor:pointer;">
        <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><rect x="2.5" y="5.5" width="19" height="13" rx="2.5"/><path d="M2.5 10h19"/></svg>
        Pagos
      </div>
      <div class="navitem" style="display:flex; align-items:center; gap:12px; padding:11px 14px; border-radius:16px; color:var(--ink-soft); font-weight:500; font-size:14px; cursor:pointer;">
        <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="M7 3h8l4 4v14a1 1 0 0 1-1 1H7a1 1 0 0 1-1-1V4a1 1 0 0 1 1-1z"/><path d="M15 3v4h4"/><path d="M9 13h6M9 16.5h6"/></svg>
        Constancias
      </div>
      <div class="navitem" style="display:flex; align-items:center; gap:12px; padding:11px 14px; border-radius:16px; color:var(--ink-soft); font-weight:500; font-size:14px; cursor:pointer;">
        <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="M12 3l8 4v5c0 5-3.4 8.4-8 9-4.6-0.6-8-4-8-9V7z"/><path d="M9 12.2l2 2 4-4.4"/></svg>
        Trámite de egreso
      </div>
    </div>

    <div style="flex:1;"></div>
    <div class="navitem" style="display:flex; align-items:center; gap:12px; padding:11px 14px; border-radius:16px; color:var(--ink-faint); font-weight:500; font-size:14px; cursor:pointer;">
      <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="M9 21H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h4"/><path d="M16 17l5-5-5-5"/><path d="M21 12H9"/></svg>
      Cerrar sesión
    </div>
  </div>

  <div style="flex:1; display:flex; flex-direction:column; gap:20px; min-width:0;">

    <div class="card" style="padding:26px 30px; display:flex; align-items:center; justify-content:space-between; background:linear-gradient(120deg, var(--accent-soft), var(--surface) 60%);">
      <div>
        <div style="font-family:'Newsreader',serif; font-style:italic; font-weight:600; font-size:29px; letter-spacing:-0.005em;">Hola, Valentina</div>
        <div style="color:var(--ink-soft); font-size:14px; margin-top:4px;">Tecnicatura en Desarrollo de Software &middot; 2do cuatrimestre 2026</div>
      </div>
      <div style="display:flex; align-items:center; gap:14px;">
        <div style="width:44px; height:44px; border-radius:15px; background:var(--surface); border:1px solid var(--border); display:flex; align-items:center; justify-content:center; cursor:pointer;">
          <svg width="19" height="19" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="M12 3a5 5 0 0 0-5 5v3.4c0 .6-.2 1.2-.6 1.7L5 15.4V17h14v-1.6l-1.4-2.3a2.7 2.7 0 0 1-.6-1.7V8a5 5 0 0 0-5-5z"/><path d="M10 20a2 2 0 0 0 4 0"/></svg>
        </div>
        <div style="width:44px; height:44px; border-radius:15px; background:var(--teal); display:flex; align-items:center; justify-content:center; color:white; font-family:'Newsreader',serif; font-weight:700; font-size:15px;">VS</div>
      </div>
    </div>

    <div style="display:grid; grid-template-columns: repeat(4, minmax(0, 1fr)); gap:16px;">
      <div class="card" style="padding:20px 22px;">
        <div style="color:var(--ink-faint); font-size:12.5px; font-weight:600;">Materias en curso</div>
        <div style="font-family:'Newsreader',serif; font-weight:700; font-size:32px; margin-top:8px;">4</div>
      </div>
      <div class="card" style="padding:20px 22px;">
        <div style="color:var(--ink-faint); font-size:12.5px; font-weight:600;">Promedio</div>
        <div style="font-family:'Newsreader',serif; font-weight:700; font-size:32px; margin-top:8px;">8.2</div>
      </div>
      <div class="card" style="padding:20px 22px;">
        <div style="color:var(--ink-faint); font-size:12.5px; font-weight:600;">Asistencia</div>
        <div style="font-family:'Newsreader',serif; font-weight:700; font-size:32px; margin-top:8px;">91%</div>
      </div>
      <div class="card" style="padding:20px 22px; background:var(--warning-bg); border-color:oklch(80% 0.08 45);">
        <div style="color:var(--ink-faint); font-size:12.5px; font-weight:600;">Estado de pago</div>
        <div style="font-family:'Newsreader',serif; font-weight:700; font-size:19px; margin-top:8px; color:var(--warning);">Cuota pendiente</div>
      </div>
    </div>

    <div style="display:flex; gap:20px; flex:1; min-height:0;">

      <div class="card" style="flex:1.6; padding:24px; display:flex; flex-direction:column; min-width:0;">
        <div style="font-family:'Newsreader',serif; font-weight:600; font-size:18px; margin-bottom:16px;">Mis materias</div>
        <div style="display:flex; flex-direction:column; gap:12px;">

          <div style="display:flex; align-items:center; justify-content:space-between; padding:15px 18px; border-radius:18px; background:var(--surface-sunken);">
            <div>
              <div style="font-weight:700; font-size:15px;">Programación II</div>
              <div style="color:var(--ink-faint); font-size:12.5px; margin-top:2px;">Com. A &middot; Prof. Fernández</div>
            </div>
            <span style="background:var(--teal-soft); color:var(--teal); font-size:12px; font-weight:700; padding:6px 13px; border-radius:100px;">Regular</span>
          </div>

          <div style="display:flex; align-items:center; justify-content:space-between; padding:15px 18px; border-radius:18px; background:var(--surface-sunken);">
            <div>
              <div style="font-weight:700; font-size:15px;">Base de Datos</div>
              <div style="color:var(--ink-faint); font-size:12.5px; margin-top:2px;">Com. B &middot; Prof. Nardelli</div>
            </div>
            <span style="background:var(--accent-soft); color:var(--accent-ink); font-size:12px; font-weight:700; padding:6px 13px; border-radius:100px;">En curso</span>
          </div>

          <div style="display:flex; align-items:center; justify-content:space-between; padding:15px 18px; border-radius:18px; background:var(--surface-sunken);">
            <div>
              <div style="font-weight:700; font-size:15px;">Redes y Comunicaciones</div>
              <div style="color:var(--ink-faint); font-size:12.5px; margin-top:2px;">Com. A &middot; Prof. Castillo</div>
            </div>
            <span style="background:var(--teal-soft); color:var(--teal); font-size:12px; font-weight:700; padding:6px 13px; border-radius:100px;">Regular</span>
          </div>

          <div style="display:flex; align-items:center; justify-content:space-between; padding:15px 18px; border-radius:18px; background:var(--surface-sunken);">
            <div>
              <div style="font-weight:700; font-size:15px;">Inglés Técnico</div>
              <div style="color:var(--ink-faint); font-size:12.5px; margin-top:2px;">Com. C &middot; Prof. Ibarra</div>
            </div>
            <span style="background:var(--accent-soft); color:var(--accent-ink); font-size:12px; font-weight:700; padding:6px 13px; border-radius:100px;">En curso</span>
          </div>

        </div>
      </div>

      <div class="card" style="flex:1; padding:24px; display:flex; flex-direction:column; min-width:0;">
        <div style="font-family:'Newsreader',serif; font-weight:600; font-size:18px; margin-bottom:16px;">Próximos vencimientos</div>
        <div style="display:flex; flex-direction:column; gap:18px;">

          <div style="display:flex; gap:13px;">
            <div style="width:9px; height:9px; border-radius:50%; background:var(--warning); margin-top:6px; flex-shrink:0;"></div>
            <div>
              <div style="font-weight:700; font-size:14px;">Cuota 3 &middot; $15.000</div>
              <div style="color:var(--ink-faint); font-size:12.5px; margin-top:2px;">Vence el 30 de agosto</div>
            </div>
          </div>

          <div style="display:flex; gap:13px;">
            <div style="width:9px; height:9px; border-radius:50%; background:var(--teal); margin-top:6px; flex-shrink:0;"></div>
            <div>
              <div style="font-weight:700; font-size:14px;">Mesa de examen: Programación I</div>
              <div style="color:var(--ink-faint); font-size:12.5px; margin-top:2px;">15 de septiembre</div>
            </div>
          </div>

          <div style="display:flex; gap:13px;">
            <div style="width:9px; height:9px; border-radius:50%; background:var(--ink-faint); margin-top:6px; flex-shrink:0;"></div>
            <div>
              <div style="font-weight:700; font-size:14px;">Cierre de inscripción</div>
              <div style="color:var(--ink-faint); font-size:12.5px; margin-top:2px;">3er cuatrimestre &middot; 20 de octubre</div>
            </div>
          </div>

        </div>
      </div>

    </div>

    <div style="display:flex; gap:16px;">
      <div class="card btn" style="flex:1; padding:17px 20px; display:flex; align-items:center; gap:14px; cursor:pointer; background:linear-gradient(120deg, var(--accent-soft), var(--surface) 70%);">
        <div style="width:40px; height:40px; border-radius:14px; background:var(--accent); display:flex; align-items:center; justify-content:center; color:var(--accent-ink); flex-shrink:0;">
          <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"><path d="M12 3v13"/><path d="M6.5 11.5L12 17l5.5-5.5"/><path d="M4 20h16"/></svg>
        </div>
        <div>
          <div style="font-weight:700; font-size:14.5px;">Descargar constancia</div>
          <div style="color:var(--ink-faint); font-size:12.5px;">Alumno regular, en PDF</div>
        </div>
      </div>
      <div class="card" style="flex:1; padding:17px 20px; display:flex; align-items:center; gap:14px; opacity:0.55;">
        <div style="width:40px; height:40px; border-radius:14px; background:var(--surface-sunken); display:flex; align-items:center; justify-content:center; color:var(--ink-faint); flex-shrink:0;">
          <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"><path d="M12 3l8 4v5c0 5-3.4 8.4-8 9-4.6-0.6-8-4-8-9V7z"/></svg>
        </div>
        <div>
          <div style="font-weight:700; font-size:14.5px;">Solicitar trámite de egreso</div>
          <div style="color:var(--ink-faint); font-size:12.5px;">Todavía te faltan materias obligatorias</div>
        </div>
      </div>
    </div>

  </div>
</div>
</x-dc>
</body>
</html>

```
