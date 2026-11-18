---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Preceptor
rol: Preceptor
archivo original: AltaCicloPaso1.dc.html
diseño: Vidrio Líquido (Dirección A)
estado: mockup aprobado, sin implementar
---

# Alta de ciclo · Paso 1 — Materias

Flow nuevo (RF-DI-02 ampliado): arranca eligiendo UNA carrera — no se puede tener 2 ciclos abiertos para la misma carrera al mismo tiempo (chip "ya tiene un ciclo pendiente" bloqueado). Una materia puede agregarse más de una vez como comisiones distintas con horarios distintos ("+ Agregar comisión"). Selector Modalidad Presencial/Virtual: solo relevante para Cursos — si es Virtual, el paso 3 (Aula y horario) se saltea entero.

## Preview

<iframe src="file:///Users/gabriel/Documentos%20No%20SYNC/Obsidian-vault/agustina-bermejo-app/Dise%C3%B1o%20UI%20-%20Vidrio%20L%C3%ADquido/Pantallas/html/Alta%20de%20ciclo%20%C2%B7%20Paso%201%20%E2%80%94%20Materias.html" style="width:720px; height:490px; border:1px solid #ccc; border-radius:12px;"></iframe>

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
    .row { transition: background 0.25s ease, border-color 0.25s ease; cursor:pointer; }
    .row:hover { background: oklch(99% 0.004 240 / 0.55); }
    .chk { width:19px; height:19px; border-radius:6px; border:1.8px solid var(--border); flex-shrink:0; display:flex; align-items:center; justify-content:center; transition:background 0.2s ease, border-color 0.2s ease; }
    .chk.on { background:var(--accent); border-color:var(--accent); }
    .add-com { color:var(--accent); font-weight:700; font-size:11.5px; display:flex; align-items:center; gap:5px; cursor:pointer; }
  </style>
</helmet>

<div class="liquid-root" style="position:relative; width:1440px; height:980px; overflow:hidden; font-family:'Manrope',sans-serif; color:var(--ink);">
  <div style="position:absolute; inset:0; background: linear-gradient(160deg, var(--bg1), var(--bg2) 55%, var(--bg3)); z-index:0;"></div>
  <div style="position:absolute; top:-160px; right:-120px; width:560px; height:560px; border-radius:50%; background: radial-gradient(circle, oklch(70% 0.12 290 / 0.35), transparent 70%); filter: blur(10px); z-index:0;"></div>

  <div style="position:relative; z-index:1; height:100%; padding:28px 64px; display:flex; flex-direction:column; gap:18px; max-width:1000px; margin:0 auto;">

    <div class="back"><svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.3" stroke-linecap="round" stroke-linejoin="round"><path d="M15 18l-6-6 6-6"/></svg> Volver a Oferta académica</div>

    <div>
      <div style="font-family:'Sora',sans-serif; font-weight:700; font-size:23px; letter-spacing:-0.015em;">Alta de ciclo — 2do cuatrimestre 2026</div>
      <div style="color:var(--ink-soft); font-size:13.5px; margin-top:2px;">Paso 1 de 3 &middot; Elegí la carrera y las materias a ofrecer</div>
    </div>

    <div style="display:flex; align-items:center; gap:0;">
      <div style="display:flex; align-items:center; gap:9px;"><div style="width:26px; height:26px; border-radius:50%; background:var(--accent); color:white; display:flex; align-items:center; justify-content:center; font-weight:700; font-size:12px;">1</div><span style="font-weight:700; font-size:12.5px;">Materias</span></div>
      <div style="width:56px; height:2px; background:var(--border); margin:0 10px;"></div>
      <div style="display:flex; align-items:center; gap:9px;"><div style="width:26px; height:26px; border-radius:50%; background:var(--neutral-bg); color:var(--ink-faint); display:flex; align-items:center; justify-content:center; font-weight:700; font-size:12px;">2</div><span style="font-weight:600; font-size:12.5px; color:var(--ink-faint);">Profesores</span></div>
      <div style="width:56px; height:2px; background:var(--border); margin:0 10px;"></div>
      <div style="display:flex; align-items:center; gap:9px;"><div style="width:26px; height:26px; border-radius:50%; background:var(--neutral-bg); color:var(--ink-faint); display:flex; align-items:center; justify-content:center; font-weight:700; font-size:12px;">3</div><span style="font-weight:600; font-size:12.5px; color:var(--ink-faint);">Aula y horario</span></div>
    </div>

    <div class="card" style="padding:20px 24px;">
      <div style="font-weight:700; font-size:13px; margin-bottom:10px;">Carrera</div>
      <div style="display:flex; gap:10px; flex-wrap:wrap;">
        <div style="background:var(--accent); color:white; font-size:12.5px; font-weight:700; padding:9px 18px; border-radius:100px;">Tecnicatura en Programación</div>
        <div style="color:var(--ink-soft); font-size:12.5px; font-weight:600; padding:9px 18px; border-radius:100px; border:1px solid var(--border);">Analista de Sistemas <span style="color:var(--warning); font-weight:700; margin-left:4px;">&middot; ya tiene un ciclo pendiente</span></div>
        <div style="color:var(--ink-faint); font-size:12.5px; font-weight:600; padding:9px 18px; border-radius:100px; border:1px solid var(--border); opacity:0.55; cursor:not-allowed;">Diseño Gráfico</div>
      </div>
      <div style="font-size:11.5px; color:var(--ink-faint); margin-top:10px;">Una carrera solo puede tener un ciclo en construcción o pendiente de aprobación por vez.</div>
    </div>

    <div class="card" style="padding:16px 24px; display:flex; align-items:center; justify-content:space-between;">
      <div>
        <div style="font-weight:700; font-size:13px;">Modalidad</div>
        <div style="font-size:11.5px; color:var(--ink-faint); margin-top:2px;">Solo aplica a Cursos — una carrera es siempre presencial. Si es Virtual, el paso 3 (Aula y horario) se saltea.</div>
      </div>
      <div style="display:flex; background:oklch(99% 0.004 240 / 0.55); border:1px solid var(--border); border-radius:11px; padding:3px;">
        <div style="padding:7px 16px; border-radius:8px; background:var(--surface); font-size:12px; font-weight:700; color:var(--accent); box-shadow:0 1px 2px oklch(30% 0.03 260 / 0.08);">Presencial</div>
        <div style="padding:7px 16px; border-radius:8px; font-size:12px; font-weight:600; color:var(--ink-faint); cursor:pointer;">Virtual</div>
      </div>
    </div>

    <div class="card" style="flex:1; padding:20px 24px; display:flex; flex-direction:column; min-height:0;">
      <div style="display:flex; align-items:center; justify-content:space-between; margin-bottom:8px;">
        <div style="font-weight:700; font-size:13px;">Materias del plan &middot; 3° año</div>
        <div style="font-size:12px; color:var(--ink-soft); font-weight:600;">4 materias seleccionadas &middot; 5 comisiones</div>
      </div>

      <div style="display:flex; flex-direction:column; gap:6px; overflow-y:auto;">

        <div class="row" style="display:flex; align-items:center; gap:14px; padding:11px 12px; border-radius:13px; border:1px solid transparent;">
          <div class="chk on"><svg width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="white" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"><path d="M5 12l4 4 10-10"/></svg></div>
          <div style="flex:1;">
            <div style="font-weight:700; font-size:13px;">Programación II</div>
            <div style="font-size:11px; color:var(--ink-faint); margin-top:1px;">2 comisiones cargadas &middot; Com. A, Com. B</div>
          </div>
          <div class="add-com"><svg width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round"><path d="M12 5v14M5 12h14"/></svg> Agregar comisión</div>
        </div>

        <div class="row" style="display:flex; align-items:center; gap:14px; padding:11px 12px; border-radius:13px; border:1px solid transparent;">
          <div class="chk on"><svg width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="white" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"><path d="M5 12l4 4 10-10"/></svg></div>
          <div style="flex:1;">
            <div style="font-weight:700; font-size:13px;">Redes II</div>
            <div style="font-size:11px; color:var(--ink-faint); margin-top:1px;">1 comisión cargada &middot; Com. A</div>
          </div>
          <div class="add-com"><svg width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round"><path d="M12 5v14M5 12h14"/></svg> Agregar comisión</div>
        </div>

        <div class="row" style="display:flex; align-items:center; gap:14px; padding:11px 12px; border-radius:13px; border:1px solid transparent;">
          <div class="chk on"><svg width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="white" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"><path d="M5 12l4 4 10-10"/></svg></div>
          <div style="flex:1;">
            <div style="font-weight:700; font-size:13px;">Base de Datos</div>
            <div style="font-size:11px; color:var(--ink-faint); margin-top:1px;">1 comisión cargada &middot; Com. B</div>
          </div>
          <div class="add-com"><svg width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round"><path d="M12 5v14M5 12h14"/></svg> Agregar comisión</div>
        </div>

        <div class="row" style="display:flex; align-items:center; gap:14px; padding:11px 12px; border-radius:13px; border:1px solid transparent;">
          <div class="chk on"><svg width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="white" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"><path d="M5 12l4 4 10-10"/></svg></div>
          <div style="flex:1;">
            <div style="font-weight:700; font-size:13px;">Sistemas Operativos</div>
            <div style="font-size:11px; color:var(--ink-faint); margin-top:1px;">1 comisión cargada &middot; Com. A</div>
          </div>
          <div class="add-com"><svg width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round"><path d="M12 5v14M5 12h14"/></svg> Agregar comisión</div>
        </div>

        <div class="row" style="display:flex; align-items:center; gap:14px; padding:11px 12px; border-radius:13px; border:1px solid transparent; opacity:0.6;">
          <div class="chk"></div>
          <div style="flex:1;">
            <div style="font-weight:700; font-size:13px;">Inglés Técnico III</div>
            <div style="font-size:11px; color:var(--ink-faint); margin-top:1px;">Sin comisiones cargadas</div>
          </div>
        </div>

      </div>
    </div>

    <div style="display:flex; align-items:center; justify-content:flex-end; gap:12px; padding-top:2px;">
      <div class="btn-ghost" style="border:1px solid var(--border); color:var(--ink-soft); font-weight:700; font-size:13px; padding:12px 22px; border-radius:13px;">Cancelar</div>
      <div class="btn" style="background:linear-gradient(135deg, var(--accent), var(--accent-2)); color:white; font-weight:700; font-size:13px; padding:12px 26px; border-radius:13px; display:flex; align-items:center; gap:8px;">
        Siguiente: Asignar profesores
        <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.3" stroke-linecap="round" stroke-linejoin="round"><path d="M9 6l6 6-6 6"/></svg>
      </div>
    </div>

  </div>
</div>
</x-dc>
</body>
</html>

```
