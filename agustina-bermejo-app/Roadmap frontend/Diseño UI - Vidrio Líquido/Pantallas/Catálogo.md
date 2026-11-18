---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Catálogo
rol: Autoservicio (autenticado, sin rol/carrera todavía)
archivo original: Catalogo.dc.html
diseño: Vidrio Líquido (Dirección A)
estado: mockup propuesto — falta aprobación final del usuario
---

# Catálogo

Primera pantalla que ve alguien recién registrado (Épica 7): sidebar reducido
(solo Catálogo + Mis solicitudes, sin el sidebar completo por rol — todavía
no tiene ninguno), dos secciones — Carreras (acción "Solicitar alta", lleva
al flujo de aprobación con documentación) y Cursos (acción "Inscribirme",
directa si hay cupo, sin aprobación). Cada ítem muestra el estado real
(inscripción abierta/cerrada, cupos disponibles) para que la decisión sea
informada antes de actuar — mismo criterio de "estado visible de un vistazo"
que ya usa el resto del sistema (ej. bandeja de ciclos de Oferta Académica).

Datos de campos verificados contra las entidades reales (`Program`: name,
totalYears, admissionStart/End; `Course`: name, durationMonths, capacity,
registrationStart/End) — no inventados.

## Preview

<iframe src="file:///Users/gabriel/Documentos%20No%20SYNC/Obsidian-vault/agustina-bermejo-app/Dise%C3%B1o%20UI%20-%20Vidrio%20L%C3%ADquido/Pantallas/html/Cat%C3%A1logo.html" style="width:720px; height:490px; border:1px solid #ccc; border-radius:12px;"></iframe>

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
    }
    .card { background: var(--surface); backdrop-filter: blur(24px) saturate(160%); -webkit-backdrop-filter: blur(24px) saturate(160%); border: 1px solid var(--border); border-radius: 22px; box-shadow: 0 1px 2px oklch(30% 0.03 260 / 0.04), 0 20px 50px -18px oklch(30% 0.08 260 / 0.26); }
    .navitem { transition: transform 0.25s cubic-bezier(0.22,1,0.36,1), background 0.25s ease; }
    .navitem:hover { transform: translateX(3px); }
    .btn { transition: transform 0.3s cubic-bezier(0.22,1,0.36,1); cursor:pointer; }
    .btn:hover { transform: translateY(-2px) scale(1.02); }
    .item-card { transition: transform 0.25s cubic-bezier(0.22,1,0.36,1), box-shadow 0.25s ease; }
    .item-card:hover { transform: translateY(-3px); }
  </style>
</helmet>

<div class="liquid-root" style="position:relative; width:1440px; height:980px; overflow:hidden; font-family:'Manrope',sans-serif; color:var(--ink); display:flex;">

  <div style="position:absolute; inset:0; background: linear-gradient(160deg, var(--bg1), var(--bg2) 55%, var(--bg3)); z-index:0;"></div>
  <div style="position:absolute; top:-160px; right:-120px; width:560px; height:560px; border-radius:50%; background: radial-gradient(circle, oklch(70% 0.12 290 / 0.35), transparent 70%); filter: blur(14px); z-index:0;"></div>

  <!-- Sidebar reducido: sin rol asignado, solo Catálogo + Mis solicitudes -->
  <div class="card" style="position:relative; z-index:1; width:220px; margin:20px 0 20px 20px; padding:24px 18px; display:flex; flex-direction:column; gap:6px;">
    <div style="display:flex; align-items:center; gap:10px; margin-bottom:22px; padding:0 6px;">
      <div style="width:34px; height:34px; border-radius:11px; background:linear-gradient(135deg, var(--accent), var(--accent-2)); display:flex; align-items:center; justify-content:center; color:white; font-family:'Sora',sans-serif; font-weight:700; font-size:13px;">AB</div>
      <div style="font-family:'Sora',sans-serif; font-weight:700; font-size:14px;">Sofía Ramírez</div>
    </div>

    <div class="navitem" style="background:var(--accent-soft); border-radius:12px; padding:11px 14px; font-size:13.5px; font-weight:600; color:var(--accent);">Catálogo</div>
    <div class="navitem" style="border-radius:12px; padding:11px 14px; font-size:13.5px; font-weight:500; color:var(--ink-soft);">Mis solicitudes</div>

    <div style="margin-top:auto; padding:12px 14px; border-top:1px solid var(--border); font-size:12px; color:var(--ink-faint);">
      Todavía no tenés ninguna carrera o curso — elegí uno del catálogo para empezar.
    </div>
  </div>

  <!-- Contenido -->
  <div style="position:relative; z-index:1; flex:1; padding:32px 40px; overflow-y:auto;">

    <div style="margin-bottom:28px;">
      <div style="font-family:'Sora',sans-serif; font-weight:700; font-size:26px; letter-spacing:-0.015em;">Catálogo</div>
      <div style="color:var(--ink-faint); font-size:14px; margin-top:4px;">Elegí una carrera para solicitar tu alta, o un curso para inscribirte directo si hay cupo.</div>
    </div>

    <div style="margin-bottom:16px; font-family:'Sora',sans-serif; font-weight:600; font-size:15px; color:var(--ink-soft);">Carreras</div>
    <div style="display:grid; grid-template-columns: repeat(3, 1fr); gap:16px; margin-bottom:32px;">

      <div class="card item-card" style="padding:20px;">
        <div style="font-family:'Sora',sans-serif; font-weight:700; font-size:16px; margin-bottom:6px;">Diseño Gráfico</div>
        <div style="color:var(--ink-faint); font-size:12.5px; margin-bottom:14px;">3 años · Título oficial</div>
        <div style="display:flex; align-items:center; justify-content:space-between; margin-bottom:16px;">
          <div style="font-size:13px; color:var(--ink-soft);">Inscripción abierta</div>
          <div style="width:7px; height:7px; border-radius:50%; background:var(--success);"></div>
        </div>
        <div class="btn" style="background:linear-gradient(135deg, var(--accent), var(--accent-2)); color:white; font-weight:600; font-size:13px; padding:10px; border-radius:12px; text-align:center;">Solicitar alta</div>
      </div>

      <div class="card item-card" style="padding:20px;">
        <div style="font-family:'Sora',sans-serif; font-weight:700; font-size:16px; margin-bottom:6px;">Programación Web</div>
        <div style="color:var(--ink-faint); font-size:12.5px; margin-bottom:14px;">2 años · Título oficial</div>
        <div style="display:flex; align-items:center; justify-content:space-between; margin-bottom:16px;">
          <div style="font-size:13px; color:var(--ink-soft);">Inscripción abierta</div>
          <div style="width:7px; height:7px; border-radius:50%; background:var(--success);"></div>
        </div>
        <div class="btn" style="background:linear-gradient(135deg, var(--accent), var(--accent-2)); color:white; font-weight:600; font-size:13px; padding:10px; border-radius:12px; text-align:center;">Solicitar alta</div>
      </div>

      <div class="card item-card" style="padding:20px; opacity:0.6;">
        <div style="font-family:'Sora',sans-serif; font-weight:700; font-size:16px; margin-bottom:6px;">Administración de Empresas</div>
        <div style="color:var(--ink-faint); font-size:12.5px; margin-bottom:14px;">4 años · Título oficial</div>
        <div style="display:flex; align-items:center; justify-content:space-between; margin-bottom:16px;">
          <div style="font-size:13px; color:var(--ink-soft);">Inscripción cerrada</div>
          <div style="width:7px; height:7px; border-radius:50%; background:var(--ink-faint);"></div>
        </div>
        <div style="border:1px solid var(--border); color:var(--ink-faint); font-weight:600; font-size:13px; padding:10px; border-radius:12px; text-align:center; cursor:not-allowed;">Fuera de fecha</div>
      </div>
    </div>

    <div style="margin-bottom:16px; font-family:'Sora',sans-serif; font-weight:600; font-size:15px; color:var(--ink-soft);">Cursos</div>
    <div style="display:grid; grid-template-columns: repeat(3, 1fr); gap:16px;">

      <div class="card item-card" style="padding:20px;">
        <div style="font-family:'Sora',sans-serif; font-weight:700; font-size:16px; margin-bottom:6px;">Illustrator desde cero</div>
        <div style="color:var(--ink-faint); font-size:12.5px; margin-bottom:14px;">3 meses · Sáb 10-13hs</div>
        <div style="display:flex; align-items:center; justify-content:space-between; margin-bottom:16px;">
          <div style="font-size:13px; color:var(--ink-soft);">8 de 20 cupos</div>
          <div style="width:7px; height:7px; border-radius:50%; background:var(--success);"></div>
        </div>
        <div class="btn" style="background:linear-gradient(135deg, var(--accent), var(--accent-2)); color:white; font-weight:600; font-size:13px; padding:10px; border-radius:12px; text-align:center;">Inscribirme</div>
      </div>

      <div class="card item-card" style="padding:20px;">
        <div style="font-family:'Sora',sans-serif; font-weight:700; font-size:16px; margin-bottom:6px;">Inglés técnico</div>
        <div style="color:var(--ink-faint); font-size:12.5px; margin-bottom:14px;">6 meses · Lun/Mié 19-21hs</div>
        <div style="display:flex; align-items:center; justify-content:space-between; margin-bottom:16px;">
          <div style="font-size:13px; color:var(--ink-soft);">20 de 20 cupos</div>
          <div style="width:7px; height:7px; border-radius:50%; background:var(--ink-faint);"></div>
        </div>
        <div style="border:1px solid var(--border); color:var(--ink-faint); font-weight:600; font-size:13px; padding:10px; border-radius:12px; text-align:center; cursor:not-allowed;">Sin cupo</div>
      </div>

      <div class="card item-card" style="padding:20px;">
        <div style="font-family:'Sora',sans-serif; font-weight:700; font-size:16px; margin-bottom:6px;">Fotografía digital</div>
        <div style="color:var(--ink-faint); font-size:12.5px; margin-bottom:14px;">2 meses · Vie 18-21hs</div>
        <div style="display:flex; align-items:center; justify-content:space-between; margin-bottom:16px;">
          <div style="font-size:13px; color:var(--ink-soft);">14 de 15 cupos</div>
          <div style="width:7px; height:7px; border-radius:50%; background:var(--success);"></div>
        </div>
        <div class="btn" style="background:linear-gradient(135deg, var(--accent), var(--accent-2)); color:white; font-weight:600; font-size:13px; padding:10px; border-radius:12px; text-align:center;">Inscribirme</div>
      </div>
    </div>
  </div>
</div>
</x-dc>
</body>
</html>

```
