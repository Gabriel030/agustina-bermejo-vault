---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Mis solicitudes
rol: Autoservicio (autenticado, sin rol/carrera todavía, o Alumno consultando su historial)
archivo original: MisSolicitudes.dc.html
diseño: Vidrio Líquido (Dirección A)
estado: mockup propuesto — falta aprobación final del usuario
---

# Mis solicitudes

Bandeja de solicitudes de alta a carrera del propio alumno (`GET
/me/program-enrollment-applications`) — mismo patrón visual que la bandeja
de ciclos de [[Preceptor · Oferta académica (bandeja de ciclos)]] (grid con
columnas, badge de estado, chevron para entrar al detalle), simplificado a
las 3 columnas que el DTO real expone: Carrera (`programName`), Solicitada
(`requestedAt`) y Estado (`status`: PENDING/APPROVED/REJECTED). Clickear una
fila lleva a [[Detalle de solicitud]].

Sin tabs Carreras/Cursos (a diferencia de la bandeja de Oferta Académica):
`ProgramEnrollmentApplicationController` solo cubre carreras — la
inscripción a curso es directa, sin solicitud que rastrear (ver Spec
funcional de Épica 7, decisión de la Fase 1).

## Preview

<iframe src="file:///Users/gabriel/Documentos%20No%20SYNC/Obsidian-vault/agustina-bermejo-app/Dise%C3%B1o%20UI%20-%20Vidrio%20L%C3%ADquido/Pantallas/html/Mis%20solicitudes.html" style="width:720px; height:490px; border:1px solid #ccc; border-radius:12px;"></iframe>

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
      --surface: oklch(99% 0.004 240 / 0.68); --border: oklch(92% 0.015 240 / 0.7);
      --ink: oklch(26% 0.035 260); --ink-soft: oklch(46% 0.025 260); --ink-faint: oklch(62% 0.02 260);
      --accent: oklch(62% 0.135 225); --accent-2: oklch(64% 0.13 292); --accent-soft: oklch(93% 0.045 225);
      --success: oklch(64% 0.12 155); --success-bg: oklch(94% 0.05 155);
      --warning: oklch(72% 0.14 78); --warning-bg: oklch(95% 0.06 78);
      --danger: oklch(62% 0.16 25); --danger-bg: oklch(94% 0.06 25);
    }
    .card { background: var(--surface); backdrop-filter: blur(24px) saturate(160%); -webkit-backdrop-filter: blur(24px) saturate(160%); border: 1px solid var(--border); border-radius: 22px; box-shadow: 0 1px 2px oklch(30% 0.03 260 / 0.04), 0 20px 50px -18px oklch(30% 0.08 260 / 0.26); }
    .navitem { transition: transform 0.25s cubic-bezier(0.22,1,0.36,1), background 0.25s ease; }
    .navitem:hover { transform: translateX(3px); }
    .row { transition: background 0.25s ease, transform 0.25s ease; cursor:pointer; }
    .row:hover { background: oklch(99% 0.004 240 / 0.55); }
    .row:hover .chev { transform: translateX(3px); }
    .chev { transition: transform 0.25s ease; }
    .badge { display:inline-flex; align-items:center; gap:6px; font-size:11.5px; font-weight:700; padding:5px 12px; border-radius:100px; }
  </style>
</helmet>

<div class="liquid-root" style="position:relative; width:1440px; height:980px; overflow:hidden; font-family:'Manrope',sans-serif; color:var(--ink); display:flex;">

  <div style="position:absolute; inset:0; background: linear-gradient(160deg, var(--bg1), var(--bg2) 55%, var(--bg3)); z-index:0;"></div>
  <div style="position:absolute; top:-160px; right:-120px; width:560px; height:560px; border-radius:50%; background: radial-gradient(circle, oklch(70% 0.12 290 / 0.35), transparent 70%); filter: blur(14px); z-index:0;"></div>

  <!-- Sidebar reducido: sin rol asignado, solo Catálogo + Mis solicitudes -->
  <div class="card" style="position:relative; z-index:1; width:220px; margin:20px 0 20px 20px; padding:24px 18px; display:flex; flex-direction:column; gap:6px;">
    <div style="display:flex; align-items:center; gap:10px; margin-bottom:22px; padding:0 6px;">
      <div style="width:34px; height:34px; border-radius:11px; background:linear-gradient(135deg, var(--accent), var(--accent-2)); display:flex; align-items:center; justify-content:center; color:white; font-family:'Sora',sans-serif; font-weight:700; font-size:13px;">SR</div>
      <div style="font-family:'Sora',sans-serif; font-weight:700; font-size:14px;">Sofía Ramírez</div>
    </div>

    <div class="navitem" style="border-radius:12px; padding:11px 14px; font-size:13.5px; font-weight:500; color:var(--ink-soft);">Catálogo</div>
    <div class="navitem" style="background:var(--accent-soft); border-radius:12px; padding:11px 14px; font-size:13.5px; font-weight:600; color:var(--accent);">Mis solicitudes</div>
  </div>

  <!-- Contenido -->
  <div style="position:relative; z-index:1; flex:1; padding:32px 40px; overflow-y:auto;">

    <div style="margin-bottom:24px;">
      <div style="font-family:'Sora',sans-serif; font-weight:700; font-size:26px; letter-spacing:-0.015em;">Mis solicitudes</div>
      <div style="color:var(--ink-faint); font-size:14px; margin-top:4px;">Estado de cada carrera que pediste — hacé click para ver el detalle y subir documentación.</div>
    </div>

    <div class="card" style="padding:8px 8px 12px; display:flex; flex-direction:column;">

      <div style="display:grid; grid-template-columns: 2.2fr 1fr 1.3fr 28px; gap:12px; padding:16px 20px 12px; font-size:11px; font-weight:700; color:var(--ink-faint); text-transform:uppercase; letter-spacing:0.03em; border-bottom:1px solid var(--border);">
        <div>Carrera</div><div>Solicitada</div><div>Estado</div><div></div>
      </div>

      <div class="row" style="display:grid; grid-template-columns: 2.2fr 1fr 1.3fr 28px; gap:12px; align-items:center; padding:16px 20px; border-bottom:1px solid var(--border);">
        <div style="font-weight:700; font-size:13.5px;">Diseño Gráfico</div>
        <div style="font-size:12.5px; color:var(--ink-soft);">2 mar 2026</div>
        <div><span class="badge" style="background:var(--warning-bg); color:var(--warning);"><svg width="11" height="11" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.3" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="9"/><path d="M12 7v6l4 2"/></svg>Pendiente</span></div>
        <svg class="chev" width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round" style="color:var(--ink-faint);"><path d="M9 6l6 6-6 6"/></svg>
      </div>

      <div class="row" style="display:grid; grid-template-columns: 2.2fr 1fr 1.3fr 28px; gap:12px; align-items:center; padding:16px 20px; border-bottom:1px solid var(--border);">
        <div style="font-weight:700; font-size:13.5px;">Programación Web</div>
        <div style="font-size:12.5px; color:var(--ink-soft);">18 feb 2026</div>
        <div><span class="badge" style="background:var(--success-bg); color:var(--success);"><svg width="11" height="11" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"><path d="M5 12l4 4 10-10"/></svg>Aprobada</span></div>
        <svg class="chev" width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round" style="color:var(--ink-faint);"><path d="M9 6l6 6-6 6"/></svg>
      </div>

      <div class="row" style="display:grid; grid-template-columns: 2.2fr 1fr 1.3fr 28px; gap:12px; align-items:center; padding:16px 20px;">
        <div style="font-weight:700; font-size:13.5px;">Administración de Empresas</div>
        <div style="font-size:12.5px; color:var(--ink-soft);">10 ene 2026</div>
        <div><span class="badge" style="background:var(--danger-bg); color:var(--danger);"><svg width="11" height="11" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="9"/><path d="M15 9l-6 6M9 9l6 6"/></svg>Rechazada</span></div>
        <svg class="chev" width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round" style="color:var(--ink-faint);"><path d="M9 6l6 6-6 6"/></svg>
      </div>

    </div>

    <!-- Estado vacío (referencia, no visible en este mock con datos) -->
  </div>
</div>
</x-dc>
</body>
</html>

```
