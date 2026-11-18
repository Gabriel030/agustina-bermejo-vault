---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Detalle de solicitud
rol: Autoservicio (autenticado, sin rol/carrera todavía, o Alumno)
archivo original: DetalleSolicitud.dc.html
diseño: Vidrio Líquido (Dirección A)
estado: mockup propuesto — falta aprobación final del usuario
---

# Detalle de solicitud

Detalle de una solicitud de alta a carrera ([[Mis solicitudes]] → click en
una fila): carrera, estado, fecha, y los 3 slots de documentación (DNI,
Analítico de secundario, Foto — mismos `DocumentType` que ya usa el flujo de
Prospecto) con subida vía `POST
/me/program-enrollment-applications/{id}/documents` (multipart).

**Limitación real del backend, no cosmética**: no existe ningún endpoint
`GET` que liste los documentos ya subidos de una solicitud —
`ProgramEnrollmentApplicationController` solo tiene el `POST` de alta. El
estado "subido" de cada slot (como el DNI en este mock) **solo puede
reflejar lo que se subió en la sesión actual del navegador** — al recargar
la página, los 3 slots vuelven a mostrarse como "sin subir" aunque el
archivo ya esté guardado en el backend. Se documenta como entrada nueva de
[[Deuda técnica y gaps de QA]] (no es un bug de esta implementación, es un
gap real de la API). El backend sí guarda los archivos — el alumno solo
pierde la confirmación visual persistente entre sesiones.

Variante para `status: REJECTED`: el card informativo (azul, ícono de
info) se reemplaza por uno con fondo `--danger-bg` mostrando
`rejectionReason` — sin la lista de documentos debajo, ya que no hay nada
más que hacer sobre una solicitud ya decidida.

## Preview

<iframe src="file:///Users/gabriel/Documentos%20No%20SYNC/Obsidian-vault/agustina-bermejo-app/Dise%C3%B1o%20UI%20-%20Vidrio%20L%C3%ADquido/Pantallas/html/Detalle%20de%20solicitud.html" style="width:720px; height:490px; border:1px solid #ccc; border-radius:12px;"></iframe>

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
    .badge { display:inline-flex; align-items:center; gap:6px; font-size:11.5px; font-weight:700; padding:5px 12px; border-radius:100px; }
    .back { transition: transform 0.25s ease; cursor:pointer; }
    .back:hover { transform: translateX(-3px); }
    .doc-row { transition: background 0.25s ease; }
    .btn { transition: transform 0.3s cubic-bezier(0.22,1,0.36,1); cursor:pointer; }
    .btn:hover { transform: translateY(-2px) scale(1.02); }
  </style>
</helmet>

<div class="liquid-root" style="position:relative; width:1440px; height:980px; overflow:hidden; font-family:'Manrope',sans-serif; color:var(--ink); display:flex;">

  <div style="position:absolute; inset:0; background: linear-gradient(160deg, var(--bg1), var(--bg2) 55%, var(--bg3)); z-index:0;"></div>
  <div style="position:absolute; top:-160px; right:-120px; width:560px; height:560px; border-radius:50%; background: radial-gradient(circle, oklch(70% 0.12 290 / 0.35), transparent 70%); filter: blur(14px); z-index:0;"></div>

  <div class="card" style="position:relative; z-index:1; width:220px; margin:20px 0 20px 20px; padding:24px 18px; display:flex; flex-direction:column; gap:6px;">
    <div style="display:flex; align-items:center; gap:10px; margin-bottom:22px; padding:0 6px;">
      <div style="width:34px; height:34px; border-radius:11px; background:linear-gradient(135deg, var(--accent), var(--accent-2)); display:flex; align-items:center; justify-content:center; color:white; font-family:'Sora',sans-serif; font-weight:700; font-size:13px;">SR</div>
      <div style="font-family:'Sora',sans-serif; font-weight:700; font-size:14px;">Sofía Ramírez</div>
    </div>
    <div class="navitem" style="border-radius:12px; padding:11px 14px; font-size:13.5px; font-weight:500; color:var(--ink-soft);">Catálogo</div>
    <div class="navitem" style="background:var(--accent-soft); border-radius:12px; padding:11px 14px; font-size:13.5px; font-weight:600; color:var(--accent);">Mis solicitudes</div>
  </div>

  <div style="position:relative; z-index:1; flex:1; padding:32px 40px; overflow-y:auto; max-width:760px;">

    <div class="back" style="display:flex; align-items:center; gap:6px; margin-bottom:18px; font-size:13px; font-weight:600; color:var(--ink-soft);">
      <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.3" stroke-linecap="round" stroke-linejoin="round"><path d="M15 18l-6-6 6-6"/></svg>
      Mis solicitudes
    </div>

    <div style="display:flex; align-items:flex-start; justify-content:space-between; margin-bottom:26px;">
      <div>
        <div style="font-family:'Sora',sans-serif; font-weight:700; font-size:24px; letter-spacing:-0.015em;">Diseño Gráfico</div>
        <div style="color:var(--ink-faint); font-size:13px; margin-top:4px;">Solicitada el 2 mar 2026</div>
      </div>
      <span class="badge" style="background:var(--warning-bg); color:var(--warning);"><svg width="11" height="11" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.3" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="9"/><path d="M12 7v6l4 2"/></svg>Pendiente de aprobación</span>
    </div>

    <div class="card" style="padding:22px 24px; margin-bottom:20px; display:flex; gap:12px; align-items:flex-start;">
      <svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="var(--accent)" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" style="flex-shrink:0; margin-top:1px;"><circle cx="12" cy="12" r="9"/><path d="M12 16v-4M12 8h.01"/></svg>
      <div style="font-size:13px; color:var(--ink-soft); line-height:1.5;">Subí los 3 documentos para que Preceptoría revise tu solicitud. Podés volver más tarde a completar los que falten.</div>
    </div>

    <div style="margin-bottom:14px; font-family:'Sora',sans-serif; font-weight:600; font-size:15px; color:var(--ink-soft);">Documentación</div>

    <div class="card" style="padding:6px 8px; display:flex; flex-direction:column;">

      <div class="doc-row" style="display:flex; align-items:center; justify-content:space-between; padding:16px 16px; border-bottom:1px solid var(--border);">
        <div style="display:flex; align-items:center; gap:14px;">
          <div style="width:38px; height:38px; border-radius:12px; background:var(--success-bg); display:flex; align-items:center; justify-content:center;">
            <svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="var(--success)" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"><path d="M5 12l4 4 10-10"/></svg>
          </div>
          <div>
            <div style="font-weight:700; font-size:13.5px;">DNI</div>
            <div style="font-size:12px; color:var(--success);">dni-frente.pdf · subido</div>
          </div>
        </div>
        <div style="font-size:12.5px; font-weight:700; color:var(--accent); cursor:pointer;">Reemplazar</div>
      </div>

      <div class="doc-row" style="display:flex; align-items:center; justify-content:space-between; padding:16px 16px; border-bottom:1px solid var(--border);">
        <div style="display:flex; align-items:center; gap:14px;">
          <div style="width:38px; height:38px; border-radius:12px; background:oklch(93% 0.008 260); display:flex; align-items:center; justify-content:center;">
            <svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="var(--ink-faint)" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"><path d="M9 3h6l1 3h3v3H5V6h3z"/><path d="M6 9v9a2 2 0 0 0 2 2h8a2 2 0 0 0 2-2V9"/></svg>
          </div>
          <div>
            <div style="font-weight:700; font-size:13.5px;">Analítico de secundario</div>
            <div style="font-size:12px; color:var(--ink-faint);">Sin subir todavía</div>
          </div>
        </div>
        <div class="btn" style="background:var(--surface); border:1px solid var(--border); color:var(--ink); font-weight:700; font-size:12.5px; padding:9px 16px; border-radius:11px;">Subir archivo</div>
      </div>

      <div class="doc-row" style="display:flex; align-items:center; justify-content:space-between; padding:16px 16px;">
        <div style="display:flex; align-items:center; gap:14px;">
          <div style="width:38px; height:38px; border-radius:12px; background:oklch(93% 0.008 260); display:flex; align-items:center; justify-content:center;">
            <svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="var(--ink-faint)" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"><rect x="4" y="5" width="16" height="14" rx="2"/><circle cx="12" cy="12" r="3.2"/></svg>
          </div>
          <div>
            <div style="font-weight:700; font-size:13.5px;">Foto</div>
            <div style="font-size:12px; color:var(--ink-faint);">Sin subir todavía</div>
          </div>
        </div>
        <div class="btn" style="background:var(--surface); border:1px solid var(--border); color:var(--ink); font-weight:700; font-size:12.5px; padding:9px 16px; border-radius:11px;">Subir archivo</div>
      </div>

    </div>

    <!-- Variante rechazada (referencia, no visible en este mock): reemplaza el
         card informativo de arriba por uno con fondo --danger-bg mostrando
         rejectionReason, sin la lista de documentos debajo. -->
  </div>
</div>
</x-dc>
</body>
</html>

```
