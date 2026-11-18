---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Preceptor
rol: Preceptor
archivo original: CursoDetalle.dc.html
diseño: Vidrio Líquido (Dirección A)
estado: mockup aprobado, sin implementar
---

# Preceptor · Detalle de curso

Un CURSO no contiene materias — el curso ES la unidad (a diferencia de una carrera). Muestra sus datos directo: modalidad (Presencial/Virtual), docente, aula/horario (solo si Presencial), cupo, duración. "Editar curso" abre el mismo flow de modificación precargado.

## Preview

<iframe src="file:///Users/gabriel/Documentos%20No%20SYNC/Obsidian-vault/agustina-bermejo-app/Dise%C3%B1o%20UI%20-%20Vidrio%20L%C3%ADquido/Pantallas/html/Preceptor%20%C2%B7%20Detalle%20de%20curso.html" style="width:720px; height:490px; border:1px solid #ccc; border-radius:12px;"></iframe>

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
    .back { display:flex; align-items:center; gap:7px; color:var(--ink-soft); font-weight:600; font-size:13px; cursor:pointer; transition:color 0.25s ease; }
    .back:hover { color:var(--accent); }
    .btn { transition: transform 0.3s cubic-bezier(0.22,1,0.36,1); cursor:pointer; }
    .btn:hover { transform: translateY(-2px) scale(1.02); }
    .btn-ghost { transition: background 0.25s ease; cursor:pointer; }
    .btn-ghost:hover { background: oklch(99% 0.004 240 / 0.9); }
    .badge { display:inline-flex; align-items:center; gap:6px; font-size:11px; font-weight:700; padding:4px 10px; border-radius:100px; }
    .kv { display:flex; flex-direction:column; gap:3px; }
    .kv .k { font-size:11px; font-weight:700; color:var(--ink-faint); text-transform:uppercase; letter-spacing:0.03em; }
    .kv .v { font-size:14px; font-weight:600; color:var(--ink); }
  </style>
</helmet>

<div class="liquid-root" style="position:relative; width:1440px; height:980px; overflow:hidden; font-family:'Manrope',sans-serif; color:var(--ink);">
  <div style="position:absolute; inset:0; background: linear-gradient(160deg, var(--bg1), var(--bg2) 55%, var(--bg3)); z-index:0;"></div>
  <div style="position:absolute; top:-160px; right:-120px; width:560px; height:560px; border-radius:50%; background: radial-gradient(circle, oklch(70% 0.12 290 / 0.35), transparent 70%); filter: blur(10px); z-index:0;"></div>

  <div style="position:relative; z-index:1; height:100%; padding:28px 64px; display:flex; flex-direction:column; gap:16px; max-width:920px; margin:0 auto;">

    <div class="back"><svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.3" stroke-linecap="round" stroke-linejoin="round"><path d="M15 18l-6-6 6-6"/></svg> Volver a Oferta académica</div>

    <div style="display:flex; align-items:flex-start; justify-content:space-between;">
      <div>
        <div style="font-family:'Sora',sans-serif; font-weight:700; font-size:22px; letter-spacing:-0.015em;">Programación en Python — Nivel Inicial</div>
        <div style="margin-top:6px; display:flex; align-items:center; gap:8px;">
          <span class="badge" style="background:var(--success-bg); color:var(--success);"><svg width="11" height="11" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"><path d="M5 12l4 4 10-10"/></svg>Aprobado · En curso</span>
          <span style="font-size:12.5px; color:var(--ink-faint);">2do cuatrimestre 2026</span>
        </div>
      </div>
      <div class="btn-ghost" style="border:1px solid var(--border); color:var(--ink-soft); font-weight:700; font-size:12.5px; padding:10px 18px; border-radius:12px; display:flex; align-items:center; gap:7px;">
        <svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.1" stroke-linecap="round" stroke-linejoin="round"><path d="M12 20h9"/><path d="M16.5 3.5a2.1 2.1 0 0 1 3 3L7 19l-4 1 1-4z"/></svg>
        Editar curso
      </div>
    </div>

    <div style="display:flex; align-items:start; gap:8px; background:var(--warning-bg); border:1px solid oklch(85% 0.08 78); border-radius:14px; padding:11px 16px;">
      <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round" style="color:var(--warning); flex-shrink:0; margin-top:1px;"><path d="M12 9v4M12 17h.01"/><circle cx="12" cy="12" r="9"/></svg>
      <div style="font-size:12px; color:var(--warning); font-weight:600; line-height:1.5;">Editar aula, horario o docente abre un flow de modificación precargado con estos datos. Al guardar, este curso vuelve a Pendiente de aprobación hasta que el Director lo revise.</div>
    </div>

    <div class="card" style="padding:24px 28px; display:flex; flex-direction:column; gap:22px;">

      <div>
        <div style="font-weight:700; font-size:13px; color:var(--ink-soft); margin-bottom:12px;">Modalidad</div>
        <div style="display:flex; align-items:center; gap:10px;">
          <span class="badge" style="background:var(--accent-soft); color:var(--accent);"><svg width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="4" width="18" height="14" rx="2"/><path d="M8 21h8M12 18v3"/></svg>Presencial</span>
          <span style="font-size:12px; color:var(--ink-faint);">Por eso este curso tiene aula y horario asignados — un curso Virtual no los tiene.</span>
        </div>
      </div>

      <div style="height:1px; background:var(--border);"></div>

      <div style="display:grid; grid-template-columns: 1fr 1fr; gap:20px 32px;">
        <div class="kv"><div class="k">Docente titular</div><div class="v">Ibáñez, Martín</div></div>
        <div class="kv"><div class="k">Docente adjunto</div><div class="v" style="color:var(--ink-faint); font-weight:500;">Sin asignar</div></div>
        <div class="kv"><div class="k">Aula</div><div class="v">Laboratorio de Informática</div></div>
        <div class="kv"><div class="k">Día y horario</div><div class="v">Sábados 09–13</div></div>
        <div class="kv"><div class="k">Cupo</div><div class="v">18 / 20 inscriptos</div></div>
        <div class="kv"><div class="k">Duración</div><div class="v">6 clases &middot; 15 mar – 19 abr 2026</div></div>
      </div>
    </div>

  </div>
</div>
</x-dc>
</body>
</html>

```
