---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Direcciones
rol: —
archivo original: DirectionB.dc.html
diseño: Vidrio Líquido (Dirección A)
estado: mockup aprobado, sin implementar
---

# Dirección B · Claridad Operativa

Minimalista y densa, tipo Linear/Notion. Tabla en vez de tarjetas, un solo acento, bordes finos en vez de sombra/blur. No elegida.

## Preview

<iframe src="file:///Users/gabriel/Documentos%20No%20SYNC/Obsidian-vault/agustina-bermejo-app/Dise%C3%B1o%20UI%20-%20Vidrio%20L%C3%ADquido/Pantallas/html/Direcci%C3%B3n%20B%20%C2%B7%20Claridad%20Operativa.html" style="width:720px; height:490px; border:1px solid #ccc; border-radius:12px;"></iframe>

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
  <link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Archivo:wght@500;600;700&family=Public+Sans:wght@400;500;600;700&display=swap">
  <style>
    * { box-sizing: border-box; }
    body { margin: 0; font-family: 'Public Sans', system-ui, sans-serif; }
    .op-root {
      --bg: oklch(98.2% 0.003 90);
      --surface: oklch(100% 0 0);
      --surface-sunken: oklch(97% 0.004 90);
      --border: oklch(89% 0.005 90);
      --ink: oklch(21% 0.006 90);
      --ink-soft: oklch(45% 0.006 90);
      --ink-faint: oklch(60% 0.005 90);
      --accent: oklch(52% 0.155 264);
      --accent-soft: oklch(94% 0.03 264);
      --success: oklch(56% 0.11 155);
      --success-bg: oklch(95% 0.035 155);
      --warning: oklch(63% 0.13 62);
      --warning-bg: oklch(95% 0.05 70);
    }
    a { color: var(--accent); }
    a:hover { color: oklch(45% 0.16 264); }
    .row { transition: background 0.15s ease; }
    .row:hover { background: var(--surface-sunken); }
    .navitem { transition: background 0.15s ease, color 0.15s ease; }
    .btn { transition: background 0.15s ease, border-color 0.15s ease; }
    .btn:hover { background: var(--surface-sunken); }
  </style>
</helmet>

<div class="op-root" style="width:1440px; height:980px; background:var(--bg); color:var(--ink); font-family:'Public Sans',sans-serif; display:flex;">

  <div style="width:224px; flex-shrink:0; border-right:1px solid var(--border); display:flex; flex-direction:column; padding:22px 14px;">
    <div style="display:flex; align-items:center; gap:9px; padding:0 8px 22px;">
      <div style="width:26px; height:26px; border-radius:7px; background:var(--accent); display:flex; align-items:center; justify-content:center; color:white; font-family:'Archivo',sans-serif; font-weight:700; font-size:12px;">AB</div>
      <div style="font-family:'Archivo',sans-serif; font-weight:700; font-size:13.5px; letter-spacing:-0.005em;">Agustina Bermejo</div>
    </div>

    <div style="display:flex; flex-direction:column; gap:1px;">
      <div class="navitem" style="display:flex; align-items:center; gap:11px; padding:9px 12px; border-radius:8px; background:var(--accent-soft); color:var(--accent); font-weight:600; font-size:13.5px;">
        <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M3 11l9-7 9 7"/><path d="M5 10v9a1 1 0 0 0 1 1h4v-6h4v6h4a1 1 0 0 0 1-1v-9"/></svg>
        Inicio
      </div>
      <div class="navitem" style="display:flex; align-items:center; gap:11px; padding:9px 12px; border-radius:8px; color:var(--ink-soft); font-weight:500; font-size:13.5px; cursor:pointer;">
        <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M4 5.5A2.5 2.5 0 0 1 6.5 3H20v15H6.5A2.5 2.5 0 0 0 4 20.5"/><path d="M4 5.5v15A2.5 2.5 0 0 0 6.5 23H20"/></svg>
        Mis materias
      </div>
      <div class="navitem" style="display:flex; align-items:center; gap:11px; padding:9px 12px; border-radius:8px; color:var(--ink-soft); font-weight:500; font-size:13.5px; cursor:pointer;">
        <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M3 3v18h18"/><path d="M7 15l4-5 3 3 5-7"/></svg>
        Notas
      </div>
      <div class="navitem" style="display:flex; align-items:center; gap:11px; padding:9px 12px; border-radius:8px; color:var(--ink-soft); font-weight:500; font-size:13.5px; cursor:pointer;">
        <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="4.5" width="18" height="16" rx="3"/><path d="M3 9.5h18"/><path d="M9 13.2l1.7 1.7L14.5 11"/></svg>
        Asistencia
      </div>
      <div class="navitem" style="display:flex; align-items:center; gap:11px; padding:9px 12px; border-radius:8px; color:var(--ink-soft); font-weight:500; font-size:13.5px; cursor:pointer;">
        <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M9 3h6l1 3h3v3H5V6h3z"/><path d="M6 9v9a2 2 0 0 0 2 2h8a2 2 0 0 0 2-2V9"/><path d="M9 13h6M9 16.5h6"/></svg>
        Mesas de examen
      </div>
      <div class="navitem" style="display:flex; align-items:center; gap:11px; padding:9px 12px; border-radius:8px; color:var(--ink-soft); font-weight:500; font-size:13.5px; cursor:pointer;">
        <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="2.5" y="5.5" width="19" height="13" rx="2.5"/><path d="M2.5 10h19"/></svg>
        Pagos
      </div>
      <div class="navitem" style="display:flex; align-items:center; gap:11px; padding:9px 12px; border-radius:8px; color:var(--ink-soft); font-weight:500; font-size:13.5px; cursor:pointer;">
        <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M7 3h8l4 4v14a1 1 0 0 1-1 1H7a1 1 0 0 1-1-1V4a1 1 0 0 1 1-1z"/><path d="M15 3v4h4"/><path d="M9 13h6M9 16.5h6"/></svg>
        Constancias
      </div>
      <div class="navitem" style="display:flex; align-items:center; gap:11px; padding:9px 12px; border-radius:8px; color:var(--ink-soft); font-weight:500; font-size:13.5px; cursor:pointer;">
        <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 3l8 4v5c0 5-3.4 8.4-8 9-4.6-0.6-8-4-8-9V7z"/><path d="M9 12.2l2 2 4-4.4"/></svg>
        Trámite de egreso
      </div>
    </div>

    <div style="flex:1;"></div>
    <div class="navitem" style="display:flex; align-items:center; gap:11px; padding:9px 12px; border-radius:8px; color:var(--ink-faint); font-weight:500; font-size:13.5px; cursor:pointer;">
      <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M9 21H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h4"/><path d="M16 17l5-5-5-5"/><path d="M21 12H9"/></svg>
      Cerrar sesión
    </div>
  </div>

  <div style="flex:1; display:flex; flex-direction:column; padding:26px 32px; gap:20px; min-width:0;">

    <div style="display:flex; align-items:center; justify-content:space-between;">
      <div>
        <div style="font-family:'Archivo',sans-serif; font-weight:700; font-size:21px; letter-spacing:-0.01em;">Hola, Valentina</div>
        <div style="color:var(--ink-soft); font-size:13px; margin-top:2px;">Tecnicatura en Desarrollo de Software &middot; 2do cuatrimestre 2026</div>
      </div>
      <div style="display:flex; align-items:center; gap:12px;">
        <div class="btn" style="width:36px; height:36px; border:1px solid var(--border); border-radius:9px; display:flex; align-items:center; justify-content:center; cursor:pointer;">
          <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"><path d="M12 3a5 5 0 0 0-5 5v3.4c0 .6-.2 1.2-.6 1.7L5 15.4V17h14v-1.6l-1.4-2.3a2.7 2.7 0 0 1-.6-1.7V8a5 5 0 0 0-5-5z"/><path d="M10 20a2 2 0 0 0 4 0"/></svg>
        </div>
        <div style="width:36px; height:36px; border-radius:9px; background:var(--accent); display:flex; align-items:center; justify-content:center; color:white; font-family:'Archivo',sans-serif; font-weight:700; font-size:12.5px;">VS</div>
      </div>
    </div>

    <div style="display:grid; grid-template-columns: repeat(4, minmax(0, 1fr)); gap:1px; background:var(--border); border:1px solid var(--border); border-radius:10px; overflow:hidden;">
      <div style="background:var(--surface); padding:16px 18px;">
        <div style="color:var(--ink-faint); font-size:11.5px; font-weight:600; letter-spacing:0.03em; text-transform:uppercase;">Materias en curso</div>
        <div style="font-family:'Archivo',sans-serif; font-weight:700; font-size:24px; margin-top:6px;">4</div>
      </div>
      <div style="background:var(--surface); padding:16px 18px;">
        <div style="color:var(--ink-faint); font-size:11.5px; font-weight:600; letter-spacing:0.03em; text-transform:uppercase;">Promedio</div>
        <div style="font-family:'Archivo',sans-serif; font-weight:700; font-size:24px; margin-top:6px;">8.2</div>
      </div>
      <div style="background:var(--surface); padding:16px 18px;">
        <div style="color:var(--ink-faint); font-size:11.5px; font-weight:600; letter-spacing:0.03em; text-transform:uppercase;">Asistencia</div>
        <div style="font-family:'Archivo',sans-serif; font-weight:700; font-size:24px; margin-top:6px;">91%</div>
      </div>
      <div style="background:var(--surface); padding:16px 18px;">
        <div style="color:var(--ink-faint); font-size:11.5px; font-weight:600; letter-spacing:0.03em; text-transform:uppercase;">Estado de pago</div>
        <div style="display:flex; align-items:center; gap:7px; margin-top:8px;">
          <span style="width:7px; height:7px; border-radius:50%; background:var(--warning);"></span>
          <span style="font-family:'Archivo',sans-serif; font-weight:700; font-size:14.5px;">Cuota pendiente</span>
        </div>
      </div>
    </div>

    <div style="display:flex; gap:20px; flex:1; min-height:0;">

      <div style="flex:1.6; border:1px solid var(--border); border-radius:10px; overflow:hidden; display:flex; flex-direction:column; min-width:0;">
        <div style="padding:13px 18px; border-bottom:1px solid var(--border); font-family:'Archivo',sans-serif; font-weight:700; font-size:13.5px;">Mis materias</div>
        <div style="display:grid; grid-template-columns: 2fr 1fr 1fr; padding:9px 18px; font-size:11px; font-weight:600; color:var(--ink-faint); text-transform:uppercase; letter-spacing:0.03em; border-bottom:1px solid var(--border);">
          <div>Materia</div><div>Docente</div><div>Estado</div>
        </div>

        <div class="row" style="display:grid; grid-template-columns: 2fr 1fr 1fr; align-items:center; padding:12px 18px; border-bottom:1px solid var(--border); font-size:13.5px;">
          <div style="font-weight:600;">Programación II <span style="color:var(--ink-faint); font-weight:400;">&middot; Com. A</span></div>
          <div style="color:var(--ink-soft);">Fernández</div>
          <div><span style="background:var(--success-bg); color:var(--success); font-size:11.5px; font-weight:700; padding:3px 9px; border-radius:5px;">Regular</span></div>
        </div>
        <div class="row" style="display:grid; grid-template-columns: 2fr 1fr 1fr; align-items:center; padding:12px 18px; border-bottom:1px solid var(--border); font-size:13.5px;">
          <div style="font-weight:600;">Base de Datos <span style="color:var(--ink-faint); font-weight:400;">&middot; Com. B</span></div>
          <div style="color:var(--ink-soft);">Nardelli</div>
          <div><span style="background:var(--accent-soft); color:var(--accent); font-size:11.5px; font-weight:700; padding:3px 9px; border-radius:5px;">En curso</span></div>
        </div>
        <div class="row" style="display:grid; grid-template-columns: 2fr 1fr 1fr; align-items:center; padding:12px 18px; border-bottom:1px solid var(--border); font-size:13.5px;">
          <div style="font-weight:600;">Redes y Comunicaciones <span style="color:var(--ink-faint); font-weight:400;">&middot; Com. A</span></div>
          <div style="color:var(--ink-soft);">Castillo</div>
          <div><span style="background:var(--success-bg); color:var(--success); font-size:11.5px; font-weight:700; padding:3px 9px; border-radius:5px;">Regular</span></div>
        </div>
        <div class="row" style="display:grid; grid-template-columns: 2fr 1fr 1fr; align-items:center; padding:12px 18px; font-size:13.5px;">
          <div style="font-weight:600;">Inglés Técnico <span style="color:var(--ink-faint); font-weight:400;">&middot; Com. C</span></div>
          <div style="color:var(--ink-soft);">Ibarra</div>
          <div><span style="background:var(--accent-soft); color:var(--accent); font-size:11.5px; font-weight:700; padding:3px 9px; border-radius:5px;">En curso</span></div>
        </div>
      </div>

      <div style="flex:1; border:1px solid var(--border); border-radius:10px; padding:16px 18px; display:flex; flex-direction:column; min-width:0;">
        <div style="font-family:'Archivo',sans-serif; font-weight:700; font-size:13.5px; margin-bottom:14px;">Próximos vencimientos</div>
        <div style="display:flex; flex-direction:column;">

          <div style="display:flex; gap:11px; padding:10px 0; border-bottom:1px solid var(--border);">
            <div style="width:6px; height:6px; border-radius:50%; background:var(--warning); margin-top:6px; flex-shrink:0;"></div>
            <div>
              <div style="font-weight:600; font-size:13px;">Cuota 3 &middot; $15.000</div>
              <div style="color:var(--ink-faint); font-size:12px; margin-top:1px;">Vence el 30 de agosto</div>
            </div>
          </div>

          <div style="display:flex; gap:11px; padding:10px 0; border-bottom:1px solid var(--border);">
            <div style="width:6px; height:6px; border-radius:50%; background:var(--accent); margin-top:6px; flex-shrink:0;"></div>
            <div>
              <div style="font-weight:600; font-size:13px;">Mesa: Programación I</div>
              <div style="color:var(--ink-faint); font-size:12px; margin-top:1px;">15 de septiembre</div>
            </div>
          </div>

          <div style="display:flex; gap:11px; padding:10px 0;">
            <div style="width:6px; height:6px; border-radius:50%; background:var(--ink-faint); margin-top:6px; flex-shrink:0;"></div>
            <div>
              <div style="font-weight:600; font-size:13px;">Cierre de inscripción</div>
              <div style="color:var(--ink-faint); font-size:12px; margin-top:1px;">3er cuatrimestre &middot; 20 de octubre</div>
            </div>
          </div>

        </div>
      </div>

    </div>

    <div style="display:flex; gap:14px;">
      <div class="btn" style="flex:1; border:1px solid var(--border); border-radius:9px; padding:13px 16px; display:flex; align-items:center; gap:12px; cursor:pointer;">
        <div style="width:32px; height:32px; border-radius:8px; background:var(--accent-soft); display:flex; align-items:center; justify-content:center; color:var(--accent); flex-shrink:0;">
          <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 3v13"/><path d="M6.5 11.5L12 17l5.5-5.5"/><path d="M4 20h16"/></svg>
        </div>
        <div>
          <div style="font-weight:600; font-size:13px;">Descargar constancia</div>
          <div style="color:var(--ink-faint); font-size:11.5px;">Alumno regular, en PDF</div>
        </div>
      </div>
      <div style="flex:1; border:1px solid var(--border); border-radius:9px; padding:13px 16px; display:flex; align-items:center; gap:12px; opacity:0.5;">
        <div style="width:32px; height:32px; border-radius:8px; background:var(--surface-sunken); display:flex; align-items:center; justify-content:center; color:var(--ink-faint); flex-shrink:0;">
          <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 3l8 4v5c0 5-3.4 8.4-8 9-4.6-0.6-8-4-8-9V7z"/></svg>
        </div>
        <div>
          <div style="font-weight:600; font-size:13px;">Solicitar egreso</div>
          <div style="color:var(--ink-faint); font-size:11.5px;">Te faltan materias obligatorias</div>
        </div>
      </div>
    </div>

  </div>
</div>
</x-dc>
</body>
</html>

```
