---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Login (mobile)
rol: Cualquier rol
archivo original: LoginMobile.dc.html
diseño: Vidrio Líquido (Dirección A)
estado: mockup de referencia — fija el patrón responsive, no es una pantalla nueva de producto
---

# Login (mobile)

Mockup de referencia del patrón responsive (ver
[[Documento maestro - Stack y sistema de diseño]] § Responsive) — no es una
pantalla de producto nueva, es [[Login]] adaptado al breakpoint mobile
(390×844, iPhone estándar) para fijar cómo se comporta el patrón "card
centrada sin sidebar" en pantalla chica antes de implementarlo en código.

Diferencias estructurales respecto al desktop (no solo de tamaño): la card
pasa de ancho fijo a full-width con margen lateral, deja de estar centrada
verticalmente (arranca pegada arriba, con una status bar simulada) — centrar
un form largo en una pantalla chica lo empuja detrás del teclado cuando se
abre. El resto de las pantallas centradas sin sidebar (Registrarse) replican
este mismo patrón al implementarse, sin necesitar su propio mockup mobile.

## Preview

<iframe src="file:///Users/gabriel/Documentos%20No%20SYNC/Obsidian-vault/agustina-bermejo-app/Dise%C3%B1o%20UI%20-%20Vidrio%20L%C3%ADquido/Pantallas/html/Login%20%28mobile%29.html" style="width:410px; height:864px; border:1px solid #ccc; border-radius:20px;"></iframe>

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
      --danger: oklch(62% 0.16 25);
    }
    a { color: var(--accent); text-decoration:none; }
    .card { background: var(--surface); backdrop-filter: blur(28px) saturate(160%); -webkit-backdrop-filter: blur(28px) saturate(160%); border: 1px solid var(--border); border-radius: 24px; box-shadow: 0 1px 2px oklch(30% 0.03 260 / 0.04), 0 20px 50px -18px oklch(30% 0.08 260 / 0.28); }
    .field { transition: border-color 0.3s ease; }
    .btn { transition: transform 0.2s cubic-bezier(0.22,1,0.36,1); }
    .btn:active { transform: scale(0.98); }
  </style>
</helmet>

<!--
  Nota de diseño (no visual, para quien lea el .dc.html): mismo patrón que
  Login.dc.html (desktop), adaptado al breakpoint mobile documentado en
  Documento maestro - Stack y sistema de diseño § Responsive. Diferencias
  estructurales, no solo de tamaño:
  - La card pasa de ancho fijo (436px) a full-width con margen lateral fijo.
  - El layout deja de estar centrado verticalmente — arranca pegado arriba
    (con status bar simulada), porque centrar un form largo verticalmente en
    una pantalla chica lo empuja fuera de la zona cómoda de pulgar y further
    detrás del teclado cuando se abre.
  - Paddings internos y tamaños de fuente se ajustan levemente hacia abajo
    (mismo ratio que un sistema de diseño mobile-first real), no es un
    "zoom out" del desktop.
-->

<div class="liquid-root" style="position:relative; width:390px; height:844px; overflow:hidden; font-family:'Manrope',sans-serif; color:var(--ink);">

  <div style="position:absolute; inset:0; background: linear-gradient(160deg, var(--bg1), var(--bg2) 55%, var(--bg3)); z-index:0;"></div>
  <div style="position:absolute; top:-140px; left:-100px; width:380px; height:380px; border-radius:50%; background: radial-gradient(circle, oklch(70% 0.12 290 / 0.4), transparent 70%); filter: blur(12px); z-index:0;"></div>
  <div style="position:absolute; bottom:-160px; right:-120px; width:420px; height:420px; border-radius:50%; background: radial-gradient(circle, oklch(75% 0.1 200 / 0.35), transparent 70%); filter: blur(12px); z-index:0;"></div>

  <!-- status bar simulada -->
  <div style="position:relative; z-index:1; height:52px; display:flex; align-items:center; justify-content:space-between; padding:0 24px; font-size:13px; font-weight:600; color:var(--ink);">
    <span>9:41</span>
    <span style="display:flex; gap:4px; align-items:center;">
      <svg width="16" height="11" viewBox="0 0 16 11" fill="none"><rect x="0" y="6" width="3" height="5" rx="0.5" fill="currentColor"/><rect x="4.5" y="4" width="3" height="7" rx="0.5" fill="currentColor"/><rect x="9" y="2" width="3" height="9" rx="0.5" fill="currentColor"/><rect x="13.5" y="0" width="2.5" height="11" rx="0.5" fill="currentColor" opacity="0.4"/></svg>
    </span>
  </div>

  <div style="position:relative; z-index:1; padding:8px 20px 24px;">

    <div style="display:flex; flex-direction:column; align-items:center; gap:10px; margin:20px 0 24px;">
      <div style="width:46px; height:46px; border-radius:15px; background:linear-gradient(135deg, var(--accent), var(--accent-2)); display:flex; align-items:center; justify-content:center; color:white; font-family:'Sora',sans-serif; font-weight:700; font-size:18px;">AB</div>
      <div style="text-align:center;">
        <div style="font-family:'Sora',sans-serif; font-weight:700; font-size:18px; letter-spacing:-0.01em;">Agustina Bermejo</div>
        <div style="color:var(--ink-faint); font-size:12.5px; margin-top:2px;">Ingresá a tu cuenta</div>
      </div>
    </div>

    <div class="card" style="padding:24px 20px;">
      <div style="display:flex; flex-direction:column; gap:14px;">
        <div>
          <div style="font-size:12px; font-weight:600; color:var(--ink-soft); margin-bottom:6px;">Usuario</div>
          <div class="field" style="border:1px solid var(--border); border-radius:14px; padding:13px 14px; background:oklch(99% 0.004 240 / 0.5); display:flex; align-items:center; gap:9px;">
            <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" style="color:var(--ink-faint); flex-shrink:0;"><circle cx="12" cy="8" r="4"/><path d="M4 20c0-4 4-6 8-6s8 2 8 6"/></svg>
            <span style="color:var(--ink-faint); font-size:15px;">DNI o email</span>
          </div>
        </div>
        <div>
          <div style="font-size:12px; font-weight:600; color:var(--ink-soft); margin-bottom:6px;">Contraseña</div>
          <div class="field" style="border:1px solid var(--border); border-radius:14px; padding:13px 14px; background:oklch(99% 0.004 240 / 0.5); display:flex; align-items:center; justify-content:space-between; gap:9px;">
            <span style="color:var(--ink-faint); font-size:15px; letter-spacing:2px;">••••••••</span>
            <svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" style="color:var(--ink-faint); flex-shrink:0;"><path d="M1 12s4-7 11-7 11 7 11 7-4 7-11 7-11-7-11-7z"/><circle cx="12" cy="12" r="3"/></svg>
          </div>
        </div>

        <div style="display:flex; justify-content:flex-end; margin-top:-4px;">
          <a href="#" style="font-size:12.5px; font-weight:600;">¿Olvidaste tu contraseña?</a>
        </div>

        <div class="btn" style="background:linear-gradient(135deg, var(--accent), var(--accent-2)); color:white; font-weight:700; font-size:15px; padding:15px; border-radius:14px; text-align:center;">
          Ingresar
        </div>

        <div style="display:flex; align-items:center; gap:10px; margin:4px 0;">
          <div style="flex:1; height:1px; background:var(--border);"></div>
          <div style="color:var(--ink-faint); font-size:11.5px; font-weight:500;">o continuá con</div>
          <div style="flex:1; height:1px; background:var(--border);"></div>
        </div>

        <div style="border:1px solid var(--border); background:oklch(99% 0.004 240 / 0.55); color:var(--ink); font-weight:600; font-size:14.5px; padding:13px; border-radius:14px; text-align:center; display:flex; align-items:center; justify-content:center; gap:9px;">
          <svg width="18" height="18" viewBox="0 0 48 48">
            <path fill="#FFC107" d="M43.6 20.5H42V20H24v8h11.3c-1.6 4.7-6.1 8-11.3 8-6.6 0-12-5.4-12-12s5.4-12 12-12c3.1 0 5.9 1.2 8 3.1l5.7-5.7C34.6 6.1 29.6 4 24 4 12.9 4 4 12.9 4 24s8.9 20 20 20 20-8.9 20-20c0-1.3-.1-2.7-.4-3.5z"/>
            <path fill="#FF3D00" d="M6.3 14.7l6.6 4.8C14.5 15.1 18.9 12 24 12c3.1 0 5.9 1.2 8 3.1l5.7-5.7C34.6 6.1 29.6 4 24 4 16.3 4 9.7 8.3 6.3 14.7z"/>
            <path fill="#4CAF50" d="M24 44c5.5 0 10.5-2.1 14.3-5.6l-6.6-5.6C29.6 34.7 26.9 36 24 36c-5.2 0-9.6-3.3-11.3-7.9l-6.5 5C9.6 39.6 16.3 44 24 44z"/>
            <path fill="#1976D2" d="M43.6 20.5H42V20H24v8h11.3c-.8 2.3-2.2 4.3-4.1 5.8l6.6 5.6C39.9 37.1 44 31 44 24c0-1.3-.1-2.7-.4-3.5z"/>
          </svg>
          Continuar con Google
        </div>
      </div>

      <div style="text-align:center; color:var(--ink-soft); font-size:12.5px; margin-top:18px; padding-top:14px; border-top:1px solid var(--border);">
        ¿No tenés cuenta? <a href="#" style="font-weight:600;">Registrate</a>
      </div>
    </div>

    <div style="text-align:center; color:var(--ink-faint); font-size:11.5px; margin-top:16px;">
      ¿Problemas para ingresar? Consultá en Secretaría.
    </div>
  </div>
</div>
</x-dc>
</body>
</html>

```
