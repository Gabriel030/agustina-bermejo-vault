---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Registrarse
rol: Cualquier rol (público, sin sesión)
archivo original: Registrarse.dc.html
diseño: Vidrio Líquido (Dirección A)
estado: mockup propuesto — falta aprobación final del usuario
---

# Registrarse

Registro independiente (Épica 7): nombre, apellido, email (que además funciona
como usuario para loguearse — no se pide un username aparte), teléfono
opcional, contraseña con confirmación. Botón "Registrarme con Google"
deshabilitado con tooltip "Próximamente", mismo criterio que Login (el
backend hoy solo soporta AuthProvider.LOCAL). Sin verificación de email: el
proyecto no tiene infraestructura de mail hoy (ni dependencia en el pom.xml,
ni envío real — confirmado al diseñar esta pantalla), así que se crea la
cuenta y se entra directo, se aclara explícitamente en la pantalla ("todavía
no hay verificación de email"). Al confirmar, lleva al Catálogo (no a
Alumno · Inicio — la persona todavía no tiene ninguna carrera/curso).

## Preview

<iframe src="file:///Users/gabriel/Documentos%20No%20SYNC/Obsidian-vault/agustina-bermejo-app/Dise%C3%B1o%20UI%20-%20Vidrio%20L%C3%ADquido/Pantallas/html/Registrarse.html" style="width:720px; height:490px; border:1px solid #ccc; border-radius:12px;"></iframe>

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
    a:hover { color: var(--accent-2); }
    .card { background: var(--surface); backdrop-filter: blur(28px) saturate(160%); -webkit-backdrop-filter: blur(28px) saturate(160%); border: 1px solid var(--border); border-radius: 28px; box-shadow: 0 1px 2px oklch(30% 0.03 260 / 0.04), 0 24px 60px -20px oklch(30% 0.08 260 / 0.28); }
    .field { transition: border-color 0.3s ease, box-shadow 0.3s ease; }
    .field:hover { border-color: oklch(75% 0.03 240); }
    .btn { transition: transform 0.3s cubic-bezier(0.22,1,0.36,1), box-shadow 0.3s cubic-bezier(0.22,1,0.36,1); }
    .btn:hover { transform: translateY(-2px) scale(1.01); }
    .btn:active { transform: translateY(0) scale(0.98); }
    .ghost-btn { transition: background 0.25s ease, border-color 0.25s ease, transform 0.3s cubic-bezier(0.22,1,0.36,1); }
    .ghost-btn:hover { background: oklch(99% 0.004 240 / 0.9); transform: translateY(-1px); }
    .grid2 { display:grid; grid-template-columns: 1fr 1fr; gap: 12px; }
  </style>
</helmet>

<div class="liquid-root" style="position:relative; width:1440px; height:980px; overflow:hidden; font-family:'Manrope',sans-serif; color:var(--ink); display:flex; align-items:center; justify-content:center;">

  <div style="position:absolute; inset:0; background: linear-gradient(160deg, var(--bg1), var(--bg2) 55%, var(--bg3)); z-index:0;"></div>
  <div style="position:absolute; top:-180px; right:-140px; width:620px; height:620px; border-radius:50%; background: radial-gradient(circle, oklch(70% 0.12 290 / 0.4), transparent 70%); filter: blur(14px); z-index:0;"></div>
  <div style="position:absolute; bottom:-220px; left:-160px; width:680px; height:680px; border-radius:50%; background: radial-gradient(circle, oklch(75% 0.1 200 / 0.35), transparent 70%); filter: blur(14px); z-index:0;"></div>

  <div class="card" style="position:relative; z-index:1; width:480px; padding:40px 40px 32px;">

    <div style="display:flex; flex-direction:column; align-items:center; gap:12px; margin-bottom:24px;">
      <div style="width:52px; height:52px; border-radius:17px; background:linear-gradient(135deg, var(--accent), var(--accent-2)); display:flex; align-items:center; justify-content:center; color:white; font-family:'Sora',sans-serif; font-weight:700; font-size:20px;">AB</div>
      <div style="text-align:center;">
        <div style="font-family:'Sora',sans-serif; font-weight:700; font-size:19px; letter-spacing:-0.01em;">Creá tu cuenta</div>
        <div style="color:var(--ink-faint); font-size:13px; margin-top:2px;">Registrate para solicitar una carrera o anotarte a un curso</div>
      </div>
    </div>

    <div style="display:flex; flex-direction:column; gap:12px;">

      <div class="ghost-btn ui-note" data-note="note-google-registro" style="border:1px solid var(--border); background:oklch(99% 0.004 240 / 0.55); color:var(--ink); font-weight:600; font-size:14px; padding:12px; border-radius:15px; text-align:center; cursor:not-allowed; opacity:0.7; display:flex; align-items:center; justify-content:center; gap:10px;" title="Próximamente">
        <svg width="18" height="18" viewBox="0 0 48 48">
          <path fill="#FFC107" d="M43.6 20.5H42V20H24v8h11.3c-1.6 4.7-6.1 8-11.3 8-6.6 0-12-5.4-12-12s5.4-12 12-12c3.1 0 5.9 1.2 8 3.1l5.7-5.7C34.6 6.1 29.6 4 24 4 12.9 4 4 12.9 4 24s8.9 20 20 20 20-8.9 20-20c0-1.3-.1-2.7-.4-3.5z"/>
          <path fill="#FF3D00" d="M6.3 14.7l6.6 4.8C14.5 15.1 18.9 12 24 12c3.1 0 5.9 1.2 8 3.1l5.7-5.7C34.6 6.1 29.6 4 24 4 16.3 4 9.7 8.3 6.3 14.7z"/>
          <path fill="#4CAF50" d="M24 44c5.5 0 10.5-2.1 14.3-5.6l-6.6-5.6C29.6 34.7 26.9 36 24 36c-5.2 0-9.6-3.3-11.3-7.9l-6.5 5C9.6 39.6 16.3 44 24 44z"/>
          <path fill="#1976D2" d="M43.6 20.5H42V20H24v8h11.3c-.8 2.3-2.2 4.3-4.1 5.8l6.6 5.6C39.9 37.1 44 31 44 24c0-1.3-.1-2.7-.4-3.5z"/>
        </svg>
        Registrarme con Google
      </div>

      <div style="display:flex; align-items:center; gap:12px; margin:2px 0;">
        <div style="flex:1; height:1px; background:var(--border);"></div>
        <div style="color:var(--ink-faint); font-size:12px; font-weight:500;">o completá tus datos</div>
        <div style="flex:1; height:1px; background:var(--border);"></div>
      </div>

      <div class="grid2">
        <div>
          <div style="font-size:12.5px; font-weight:600; color:var(--ink-soft); margin-bottom:6px;">Nombre</div>
          <div class="field" style="border:1px solid var(--border); border-radius:14px; padding:12px 14px; background:oklch(99% 0.004 240 / 0.5);">
            <span style="color:var(--ink); font-size:14px;">Sofía</span>
          </div>
        </div>
        <div>
          <div style="font-size:12.5px; font-weight:600; color:var(--ink-soft); margin-bottom:6px;">Apellido</div>
          <div class="field" style="border:1px solid var(--border); border-radius:14px; padding:12px 14px; background:oklch(99% 0.004 240 / 0.5);">
            <span style="color:var(--ink); font-size:14px;">Ramírez</span>
          </div>
        </div>
      </div>

      <div>
        <div style="font-size:12.5px; font-weight:600; color:var(--ink-soft); margin-bottom:6px;">Email</div>
        <div class="field" style="border:1px solid var(--border); border-radius:14px; padding:12px 14px; background:oklch(99% 0.004 240 / 0.5); display:flex; align-items:center; gap:10px;">
          <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" style="color:var(--ink-faint); flex-shrink:0;"><rect x="3" y="5" width="18" height="14" rx="2"/><path d="m3 7 9 6 9-6"/></svg>
          <span style="color:var(--ink); font-size:14px;">sofia.ramirez@mail.com</span>
        </div>
        <div class="ui-note" data-note="note-email-es-usuario" style="margin-top:5px; font-size:11.5px; color:var(--ink-faint);">Este email va a ser tu usuario para ingresar.</div>
      </div>

      <div>
        <div style="font-size:12.5px; font-weight:600; color:var(--ink-soft); margin-bottom:6px;">Teléfono <span style="color:var(--ink-faint); font-weight:500;">(opcional)</span></div>
        <div class="field" style="border:1px solid var(--border); border-radius:14px; padding:12px 14px; background:oklch(99% 0.004 240 / 0.5);">
          <span style="color:var(--ink-faint); font-size:14px;">11 5555-5555</span>
        </div>
      </div>

      <div class="grid2">
        <div>
          <div style="font-size:12.5px; font-weight:600; color:var(--ink-soft); margin-bottom:6px;">Contraseña</div>
          <div class="field" style="border:1px solid var(--border); border-radius:14px; padding:12px 14px; background:oklch(99% 0.004 240 / 0.5); display:flex; align-items:center; justify-content:space-between; gap:8px;">
            <span style="color:var(--ink-faint); font-size:14px; letter-spacing:2px;">••••••••</span>
            <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" style="color:var(--ink-faint); flex-shrink:0;"><path d="M1 12s4-7 11-7 11 7 11 7-4 7-11 7-11-7-11-7z"/><circle cx="12" cy="12" r="3"/></svg>
          </div>
        </div>
        <div>
          <div style="font-size:12.5px; font-weight:600; color:var(--ink-soft); margin-bottom:6px;">Repetir contraseña</div>
          <div class="field" style="border:1px solid var(--border); border-radius:14px; padding:12px 14px; background:oklch(99% 0.004 240 / 0.5); display:flex; align-items:center; justify-content:space-between; gap:8px;">
            <span style="color:var(--ink-faint); font-size:14px; letter-spacing:2px;">••••••••</span>
            <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" style="color:var(--ink-faint); flex-shrink:0;"><path d="M1 12s4-7 11-7 11 7 11 7-4 7-11 7-11-7-11-7z"/><circle cx="12" cy="12" r="3"/></svg>
          </div>
        </div>
      </div>
      <div style="font-size:11.5px; color:var(--ink-faint); margin-top:-6px;">Mínimo 8 caracteres, con letras y números.</div>

      <div class="btn" style="background:linear-gradient(135deg, var(--accent), var(--accent-2)); color:white; font-weight:700; font-size:14.5px; padding:14px; border-radius:15px; text-align:center; cursor:pointer; margin-top:6px;">
        Crear cuenta
      </div>

      <div class="ui-note" data-note="note-sin-verificacion-mail" style="text-align:center; color:var(--ink-faint); font-size:11.5px; margin-top:-4px;">
        Al crear tu cuenta entrás directo — todavía no hay verificación de email.
      </div>
    </div>

    <div style="text-align:center; color:var(--ink-faint); font-size:12.5px; margin-top:20px; padding-top:16px; border-top:1px solid var(--border);">
      ¿Ya tenés cuenta? <a href="#" style="font-weight:600;">Ingresá</a>
    </div>
  </div>
</div>
</x-dc>
</body>
</html>

```
