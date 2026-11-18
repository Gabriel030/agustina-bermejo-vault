---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Importación inicial de datos del instituto (Institución)
rol: Director, Administrador de plataforma
archivo original: Director · Importación inicial de datos.html
artifact: https://claude.ai/artifact/7Z6DrwE5UTbMr3AE5KJo7D
diseño: Dirección B
estado: mockup en revisión
---
# Director · Importación inicial de datos

Asistente para cargar la historia del instituto (personas, plan de estudios, comisiones y cursadas cerradas, egresos) desde plantillas, con revisión previa sin escribir, importación por partes, reporte final, deshacer y cierre. Épica 29. Specs: [[Importación inicial de datos del instituto - funcional]] y [[Importación inicial de datos del instituto - técnica]] (carpeta Specs de implementación 13-nov).

## Qué muestra el mockup (7 pantallas, selector arriba del lienzo)
1. **Lista**: tabla con Nombre, Estado (filtro estilo Excel), Contenido, Creada; fila clickeable con chevron que abre la pantalla que corresponde al estado. Primario: Nueva importación. Línea persistente de facturación apagada y de «solo pasado cerrado». Variantes: cargando, vacía, con error.
2. **Nueva**: solo el nombre.
3. **Archivos** (paso 1 de 2): una fila por bloque (Personas, Estructura académica, Comisiones históricas, Inscripciones y cursadas, Egresos, Notas por examen opcional) con plantilla descargable, subir archivo, filas leídas y estado; un bloque muestra el error de columnas que no coinciden. Primario en barra fija: Revisar archivos.
4. **Revisión** (paso 2 de 2): resumen (correctas, con error, ya existían, en conflicto, sin mail), resultado por bloque y errores agrupados por tipo, con filas expandibles (archivo, fila, columna, qué está mal, cómo corregir), filtros Excel en Archivo y Tipo, «Ver más» y descarga. Con errores: Importar bloqueado con el motivo. Sin errores: Importar abre confirmación con resumen.
5. **Importando**: avance global y por bloque, estado «Falta reintentar» con Reintentar; sin pausa.
6. **Reporte final**: qué se creó, reporte descargable, link «Deshacer esta importación…», primario Cerrar la importación (habilitado tras descargar el reporte; diálogo con consecuencias y escribir CERRAR). Variante de solo lectura para cerradas y deshechas.
7. **Deshacer**: página propia, lista lo que se borra o lo que lo impide; confirmación escrita DESHACER.

Controles del lienzo: tema claro/oscuro, ancho escritorio / móvil 390, facturación apagada/prendida, rol (Director / administrador de plataforma). En móvil las tablas pasan a cards y los filtros a chips.

## Componentes a usar
Existentes (`components.md`): `PageContainer`, `GlassCard`, `DataTable` + `ColumnFilter` (cards en móvil), `StatusPill`, `StatCard`, `ProgressBar`, `Stepper` (2 pasos), `StickyActionBar`, `ConfirmActionDialog` (con `children` y `confirmDisabled`), `EmptyState`, `LoadErrorState`, `Skeleton`, `sonner`, `ReceiptDropzone` como base de la zona de carga.
**Componentes nuevos a crear (justificados):** fila de bloque de archivo (plantilla + zona de carga + filas leídas + estado, no hay equivalente); barra de avance por bloque (patrón de `RunProgressCard` de facturación, sin equivalente genérico); estado de menú «Importación inicial» en el grupo Institución (y en el menú de plataforma). `batchStatusLabels.js` espejo de `monthlyRunLabels.js`.

## Nota de diseño
Los tokens de dirección B se copiaron literales del mockup aprobado «Alumno y staff · Constancia de alumno regular única» (tokens-b.css). `frontend/src/theme/tokens.css` de la rama todavía tiene los valores de Vidrio Líquido (A): al implementar hay que usar el archivo de tokens B.

## Revisión ux-advisor
**Previa, incorporado:** stepper de 2 pasos reales (Archivos, Revisión) y vistas de estado calcadas de la corrida mensual de facturación; 5 pills + Cerrada/Deshecha en tono neutro; Cerrar como único primario del reporte y Deshacer en página propia; confirmación escrita con consecuencias en vez de escribir el nombre del lote; errores agrupados por tipo con «Ver más» y filtros solo en columnas de pocos valores; chequeo vivo de facturación (línea discreta si apagada, bloqueo si prendida); un solo primario con barra fija; lenguaje «importación», «cerrar», sin «lote» ni «tanda».
**Previa, descartado o diferido:** sacar el sellado a automático (la spec exige acción explícita; queda como pregunta). Modo ensayo propio: la revisión ya es un ensayo sin escribir; el staging queda como decisión de proceso.
**Posterior, incorporado:** Deshacer con confirmación escrita; vista de solo lectura para cerradas y deshechas; sacado «Pausa» (estado sin garantía de reanudar); proporciones reales en barras; «Falta reintentar» en vez de «tanda»; descarga del reporte dentro de la barra fija; chevron y rol de botón en filas; objetivos táctiles de 44 px en móvil; billing line en Revisión y no durante la importación; sacado el desglose duplicado «Qué se creó» de Importando; «Revisar» como único verbo; contador «Mostrando N de M» coherente.
**Posterior, no incorporado todavía (a decidir con Gabriel):** deshabilitar Revisar archivos con un bloque rechazado (hoy se avisa que ese bloque queda sin revisar); paso Archivos clickeable en el stepper; colapsar KPIs en cero; ocultar bloques opcionales en móvil; aria-live del avance; texto distinto de facturación a mitad de importación.

## Código fuente
```html
<!doctype html>
<html lang="es">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>Importación inicial</title>
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Manrope:wght@400;500;600;700&family=Sora:wght@600;700&display=swap">
<style>
/* Dirección B (tokens-b.css). Asistente de importación inicial de datos del instituto. */
:root{
--bg1:oklch(97.3% 0.003 265);--surface:oklch(100% 0 0);--table-head:oklch(96% 0.005 258);--border:oklch(92.1% 0.009 265);
--ink:oklch(23.3% 0.024 274);--ink-soft:oklch(44.8% 0.034 270);--ink-faint:oklch(51.5% 0.033 270);
--accent:oklch(50.2% 0.092 226);--accent-soft:oklch(94.8% 0.018 218);--on-accent:oklch(100% 0 0);
--success:oklch(51.8% 0.110 158);--success-bg:oklch(95.2% 0.022 160);--success-ink:oklch(40.8% 0.082 160);
--warning:oklch(56.5% 0.126 65);--warning-bg:oklch(95.8% 0.038 85);--warning-ink:oklch(45.4% 0.100 68);
--danger:oklch(54.3% 0.174 30);--danger-bg:oklch(93.9% 0.025 27);--danger-ink:oklch(49.0% 0.160 30);
--neutral-bg:oklch(94.2% 0.007 261);--neutral-ink:oklch(43.3% 0.032 271);--dialog-bg:var(--surface);
--sh-overlay:0 8px 24px -8px oklch(23% 0.024 274 / 0.18);--row-hover:oklch(96.5% 0.006 258);--overlay-bg:oklch(23.3% 0.024 274 / 0.45);
--r-sm:0.375rem;--r-control:0.5rem;--r-card:0.75rem;--r-dialog:1rem;
--font-h:'Sora','Manrope',system-ui,sans-serif;--font-b:'Manrope',system-ui,sans-serif;color-scheme:light}
@media (prefers-color-scheme:dark){:root:not([data-theme='light']){
--bg1:oklch(19.2% 0.015 272);--surface:oklch(23.2% 0.020 272);--table-head:oklch(27.0% 0.023 270);--border:oklch(32.6% 0.026 270);
--ink:oklch(94.9% 0.008 271);--ink-soft:oklch(78.7% 0.023 272);--ink-faint:oklch(67.1% 0.029 272);
--accent:oklch(76.9% 0.104 218);--accent-soft:oklch(30.0% 0.037 222);--on-accent:oklch(19.2% 0.015 272);
--success:oklch(76.1% 0.135 157);--success-bg:oklch(28.3% 0.045 154);--success-ink:var(--success);
--warning:oklch(79.4% 0.134 81);--warning-bg:oklch(29.1% 0.041 85);--warning-ink:var(--warning);
--danger:oklch(74.0% 0.126 28);--danger-bg:oklch(27.0% 0.046 27);--danger-ink:var(--danger);
--neutral-bg:oklch(28.6% 0.023 271);--neutral-ink:oklch(78.7% 0.023 272);--dialog-bg:oklch(26.0% 0.021 272);
--sh-overlay:0 8px 24px -8px rgb(0 0 0 / 0.5);--row-hover:oklch(26.0% 0.021 271);--overlay-bg:oklch(0% 0 0 / 0.6);color-scheme:dark}}
:root[data-theme='dark']{
--bg1:oklch(19.2% 0.015 272);--surface:oklch(23.2% 0.020 272);--table-head:oklch(27.0% 0.023 270);--border:oklch(32.6% 0.026 270);
--ink:oklch(94.9% 0.008 271);--ink-soft:oklch(78.7% 0.023 272);--ink-faint:oklch(67.1% 0.029 272);
--accent:oklch(76.9% 0.104 218);--accent-soft:oklch(30.0% 0.037 222);--on-accent:oklch(19.2% 0.015 272);
--success:oklch(76.1% 0.135 157);--success-bg:oklch(28.3% 0.045 154);--success-ink:var(--success);
--warning:oklch(79.4% 0.134 81);--warning-bg:oklch(29.1% 0.041 85);--warning-ink:var(--warning);
--danger:oklch(74.0% 0.126 28);--danger-bg:oklch(27.0% 0.046 27);--danger-ink:var(--danger);
--neutral-bg:oklch(28.6% 0.023 271);--neutral-ink:oklch(78.7% 0.023 272);--dialog-bg:oklch(26.0% 0.021 272);
--sh-overlay:0 8px 24px -8px rgb(0 0 0 / 0.5);--row-hover:oklch(26.0% 0.021 271);--overlay-bg:oklch(0% 0 0 / 0.6);color-scheme:dark}
*{box-sizing:border-box}
body{margin:0;background:var(--bg1);color:var(--ink);font-family:var(--font-b);font-size:14px;line-height:1.45;padding-block:12px;padding-left:max(16px,env(safe-area-inset-left,0px));padding-right:max(16px,env(safe-area-inset-right,0px))}
button{font:inherit;color:inherit;cursor:pointer}
:focus-visible{outline:2px solid var(--accent);outline-offset:2px}
svg.i{width:18px;height:18px;flex:none;fill:none;stroke:currentColor;stroke-width:1.8;stroke-linecap:round;stroke-linejoin:round}
h1,h2,h3{font-family:var(--font-h);margin:0;text-wrap:balance}
.tools{display:flex;flex-wrap:wrap;gap:8px 18px;align-items:center;max-width:1440px;margin:0 auto 10px;padding:10px 14px;border:1px dashed var(--border);border-radius:var(--r-card);color:var(--ink-faint);font-size:12px}
.tools b{text-transform:uppercase;letter-spacing:.08em;font-size:11px;color:var(--ink-soft)}
.tg{display:flex;align-items:center;gap:6px;flex-wrap:wrap}
.tg button{border:1px solid var(--border);background:var(--surface);border-radius:var(--r-control);padding:0 12px;min-height:36px;font-size:12.5px;font-weight:600;color:var(--ink-soft)}
.tg button[aria-pressed=true]{background:var(--accent);border-color:var(--accent);color:var(--on-accent)}
.frame{container-type:inline-size;container-name:app;position:relative;margin:0 auto;width:var(--w,100%);max-width:min(100%,1440px);height:clamp(620px,calc(100svh - 230px),920px);border:1px solid var(--border);border-radius:var(--r-card);overflow:hidden;background:var(--bg1)}
.shell{display:flex;height:100%}
.side{display:none;flex-direction:column;width:232px;flex:none;background:var(--surface);border-right:1px solid var(--border);min-height:0}
@container app (min-width:1024px){.side{display:flex}}
.brand{display:flex;align-items:center;gap:10px;padding:16px}
.logo{width:36px;height:36px;border-radius:var(--r-control);background:var(--accent);color:var(--on-accent);display:grid;place-items:center;font-family:var(--font-h);font-weight:700;font-size:14px}
.brand b{font-family:var(--font-h);font-size:14px;display:block}.brand small{color:var(--ink-faint);font-size:12px}
.nav{flex:1;overflow-y:auto;padding:4px 10px;display:flex;flex-direction:column;gap:2px}
.gl{padding:12px 12px 4px;font-size:11px;text-transform:uppercase;letter-spacing:.06em;color:var(--ink-faint);font-weight:700}
.it{position:relative;display:flex;align-items:center;gap:10px;min-height:44px;padding:0 12px;border:0;border-radius:var(--r-control);background:transparent;color:var(--ink-soft);font-weight:500;font-size:13.5px;text-align:left;width:100%}
.it[aria-current=page]{background:var(--accent-soft);color:var(--accent);font-weight:700}
.it[aria-current=page]::before{content:"";position:absolute;left:0;top:8px;bottom:8px;width:3px;border-radius:0 3px 3px 0;background:var(--accent)}
.col{flex:1;min-width:0;display:flex;flex-direction:column;min-height:0}
.hd{flex:none;background:var(--surface);border-bottom:1px solid var(--border);padding-inline:16px;height:56px;display:flex;align-items:center;justify-content:space-between;gap:10px}
.hd .pt{font-family:var(--font-h);font-weight:700;font-size:15px}
.ib{width:44px;height:44px;border:1px solid var(--border);background:var(--surface);border-radius:var(--r-control);display:grid;place-items:center}
@container app (min-width:1024px){.burger{display:none}}
main{flex:1;min-height:0;overflow-y:auto;padding:20px 16px;position:relative}
@container app (min-width:640px){main{padding:24px 32px}}
.page{max-width:1040px;margin:0 auto;display:flex;flex-direction:column;gap:16px;padding-bottom:8px}
.ph{display:flex;flex-wrap:wrap;gap:12px;align-items:center;justify-content:space-between}
.ph h1{font-size:22px}.sub{color:var(--ink-soft);margin:2px 0 0;max-width:68ch}
.row-h{display:flex;flex-wrap:wrap;gap:8px;align-items:center}
.back{border:0;background:none;color:var(--accent);font-weight:600;padding:0;min-height:32px;text-align:left}
.pill{display:inline-flex;align-items:center;gap:6px;border-radius:999px;padding:2px 10px;font-size:12px;font-weight:600;white-space:nowrap}
.p-w{background:var(--warning-bg);color:var(--warning-ink)}.p-s{background:var(--success-bg);color:var(--success-ink)}.p-d{background:var(--danger-bg);color:var(--danger-ink)}.p-n{background:var(--neutral-bg);color:var(--neutral-ink)}.p-a{background:var(--accent-soft);color:var(--accent)}
.btn{display:inline-flex;align-items:center;justify-content:center;gap:8px;min-height:44px;padding:0 16px;border-radius:var(--r-control);border:1px solid var(--border);background:var(--surface);font-weight:600;font-size:13.5px;color:var(--ink)}
.btn:hover{background:var(--row-hover)}
.btn.pri{background:var(--accent);border-color:var(--accent);color:var(--on-accent)}.btn.pri:hover{filter:brightness(.93)}
.btn.dan{background:var(--danger);border-color:var(--danger);color:var(--on-accent)}.btn.dan:hover{filter:brightness(.93)}
.btn.out-dan{color:var(--danger-ink);border-color:var(--danger)}
.btn.txt{border-color:transparent;background:none;color:var(--accent);padding:0 8px}
.btn.sm{min-height:36px;padding:0 12px;font-size:13px}
.btn:disabled{opacity:.45;cursor:not-allowed}
.card{background:var(--surface);border:1px solid var(--border);border-radius:var(--r-card);padding:16px 18px;display:flex;flex-direction:column;gap:10px;min-width:0}
.card .t{display:flex;flex-wrap:wrap;gap:8px 12px;align-items:center;justify-content:space-between}
.card h2{font-size:16px}.card p{margin:0;color:var(--ink-soft);max-width:66ch}
.line{display:flex;flex-wrap:wrap;gap:6px 12px;align-items:center;color:var(--ink-soft);font-size:13px}
.dot{width:8px;height:8px;border-radius:50%;background:var(--success);flex:none}.dot.off{background:var(--danger)}
.notice{display:flex;gap:10px;align-items:flex-start;border-radius:var(--r-card);padding:12px 16px;font-size:13.5px;border:1px solid var(--border)}
.notice svg{margin-top:1px}.notice p{margin:0}
.n-w{background:var(--warning-bg);color:var(--warning-ink);border-color:transparent}
.n-d{background:var(--danger-bg);color:var(--danger-ink);border-color:transparent}
.n-i{background:var(--accent-soft);color:var(--ink);border-color:transparent}.n-i svg{color:var(--accent)}
.stats{display:grid;grid-template-columns:repeat(auto-fit,minmax(150px,1fr));gap:12px}
.stat{background:var(--surface);border:1px solid var(--border);border-radius:var(--r-card);padding:14px 16px}
.stat small{display:block;text-transform:uppercase;letter-spacing:.05em;color:var(--ink-faint);font-weight:600;font-size:11.5px}.stat b{font-family:var(--font-h);font-size:24px}
.stat.s-s b{color:var(--success-ink)}.stat.s-d b{color:var(--danger-ink)}.stat.s-w b{color:var(--warning-ink)}
.stepper{display:flex;gap:8px;align-items:center;flex-wrap:wrap}
.stp{display:flex;align-items:center;gap:8px;font-weight:600;color:var(--ink-faint)}
.stp i{width:28px;height:28px;border-radius:50%;border:1px solid var(--border);display:grid;place-items:center;font-style:normal;font-size:13px}
.stp.on{color:var(--ink)}.stp.on i{background:var(--accent);border-color:var(--accent);color:var(--on-accent)}
.stp.done{color:var(--success-ink)}.stp.done i{background:var(--success-bg);border-color:transparent;color:var(--success-ink)}
.stp.done i svg{width:15px;height:15px}
.sep{width:28px;height:1px;background:var(--border)}
.tbl{background:var(--surface);border:1px solid var(--border);border-radius:var(--r-card)}
.tr{display:grid;grid-template-columns:var(--cols);gap:12px;align-items:center;padding:10px 16px;border-top:1px solid var(--border);min-height:56px}
.tr.th{background:var(--table-head);border-top:0;min-height:44px;font-size:12px;text-transform:uppercase;letter-spacing:.05em;color:var(--ink-soft);font-weight:700;border-radius:var(--r-card) var(--r-card) 0 0;position:relative}
.tr:last-child{border-radius:0 0 var(--r-card) var(--r-card)}
.tr:not(.th):hover{background:var(--row-hover)}
.tr.clk{cursor:pointer}
.tr .lb{display:none}
.tr b{font-weight:600}.tr small{color:var(--ink-faint);font-size:12px;display:block}
.fh{display:inline-flex;align-items:center;gap:4px;border:0;background:none;padding:0;min-height:32px;font:inherit;text-transform:inherit;letter-spacing:inherit;color:inherit;font-weight:700;position:relative}
.fh.on{color:var(--accent)}
.fpop{position:absolute;top:40px;left:0;z-index:30;min-width:15rem;background:var(--dialog-bg);border:1px solid var(--border);border-radius:var(--r-card);box-shadow:var(--sh-overlay);padding:8px;text-transform:none;letter-spacing:0;font-weight:500;font-size:13.5px;color:var(--ink)}
.fpop label{display:flex;align-items:center;gap:10px;min-height:40px;padding:0 8px;border-radius:var(--r-control)}
.fpop label:hover{background:var(--row-hover)}
.fpop input{width:18px;height:18px;accent-color:var(--accent)}
.fpop .fa{display:flex;justify-content:space-between;padding:6px 4px 0;border-top:1px solid var(--border);margin-top:4px}
.sub-rows{grid-column:1/-1;background:var(--bg1);border:1px solid var(--border);border-radius:var(--r-sm);overflow:hidden}
.sr{display:grid;grid-template-columns:1.2fr .5fr .9fr 1.6fr 1.8fr;gap:10px;padding:8px 12px;border-top:1px solid var(--border);font-size:13px;align-items:start}
.sr:first-child{border-top:0}.sr.h{background:var(--table-head);font-size:11.5px;text-transform:uppercase;letter-spacing:.04em;color:var(--ink-soft);font-weight:700}
.sr .lb{display:none}
.sf{display:flex;flex-wrap:wrap;justify-content:space-between;align-items:center;gap:6px;padding:8px 12px;border-top:1px solid var(--border);color:var(--ink-soft);font-size:13px}
@container app (max-width:760px){
.btn.sm,.btn.txt.sm{min-height:44px}
.tr{grid-template-columns:1fr auto;gap:6px 12px;padding:12px 16px}
.tr.th{display:none}
.tr .lb{display:inline;color:var(--ink-faint);font-size:12px;margin-right:6px}
.tr>*{grid-column:1/-1}.tr>*:first-child{grid-column:1}.tr>*:nth-child(2){grid-column:2;justify-self:end}
.sr{grid-template-columns:1fr;gap:2px}.sr.h{display:none}.sr .lb{display:inline;color:var(--ink-faint);font-size:12px;margin-right:6px}
.mfilt{display:flex!important}
}
.mfilt{display:none;gap:8px;flex-wrap:wrap;align-items:center;margin-bottom:-4px}
.blk{display:grid;grid-template-columns:1.5fr 1.2fr 1.4fr auto;gap:12px;align-items:center;padding:12px 16px;border-top:1px solid var(--border)}
.blk:first-child{border-top:0}
.blk .nm b{display:block}.blk .nm small{color:var(--ink-faint);font-size:12.5px}
.drop{display:flex;align-items:center;gap:10px;min-height:44px;border:1px dashed var(--border);border-radius:var(--r-control);padding:0 12px;color:var(--ink-soft);background:var(--bg1);font-size:13px;text-align:left;width:100%}
.drop:hover{border-color:var(--accent);color:var(--accent)}
.fileok{display:flex;align-items:center;gap:8px;min-width:0}.fileok span{overflow:hidden;text-overflow:ellipsis;white-space:nowrap}
.blk .err{grid-column:1/-1;margin-top:-4px}
@container app (max-width:760px){.blk{grid-template-columns:1fr;gap:8px}}
.bar{height:8px;border-radius:999px;background:var(--neutral-bg);overflow:hidden}.bar>i{display:block;height:100%;background:var(--accent);border-radius:999px}
.bar.ok>i{background:var(--success)}.bar.bad>i{background:var(--danger)}
.pb{display:grid;grid-template-columns:1.4fr 2fr 1.6fr;gap:12px;align-items:center;padding:12px 16px;border-top:1px solid var(--border)}
.pb:first-child{border-top:0}
@container app (max-width:760px){.pb{grid-template-columns:1fr;gap:6px}}
.sticky{position:sticky;bottom:0;margin-top:auto;display:flex;flex-wrap:wrap;gap:10px 16px;align-items:center;justify-content:space-between;background:var(--surface);border:1px solid var(--border);border-radius:var(--r-card);padding:10px 14px;box-shadow:var(--sh-overlay)}
.sticky .acts{display:flex;gap:8px;flex-wrap:wrap}
@container app (max-width:520px){.sticky .acts,.sticky .acts .btn{width:100%}}
.skel{border-radius:var(--r-sm);background:linear-gradient(90deg,var(--neutral-bg) 25%,var(--row-hover) 50%,var(--neutral-bg) 75%);background-size:200% 100%;animation:sh 1.4s linear infinite}
@keyframes sh{to{background-position:-200% 0}}
.empty{display:flex;flex-direction:column;align-items:center;text-align:center;gap:8px;padding:40px 16px;color:var(--ink-soft)}
.empty .ei{width:48px;height:48px;border-radius:50%;background:var(--accent-soft);color:var(--accent);display:grid;place-items:center}
.empty .ei svg{width:24px;height:24px}.empty h2{font-size:16px;color:var(--ink)}.empty p{margin:0;max-width:52ch}
.ul{margin:0;padding-left:18px;color:var(--ink-soft);display:flex;flex-direction:column;gap:4px}
.created{display:grid;grid-template-columns:repeat(auto-fit,minmax(160px,1fr));gap:8px 16px}
.created div{display:flex;justify-content:space-between;gap:8px;padding:8px 0;border-bottom:1px solid var(--border)}
.created span{color:var(--ink-soft)}
.scrim{position:absolute;inset:0;z-index:50;background:var(--overlay-bg);display:grid;place-items:center;padding:16px}
.dlg{width:100%;max-width:32rem;background:var(--dialog-bg);border:1px solid var(--border);border-radius:var(--r-dialog);box-shadow:var(--sh-overlay);padding:20px;display:flex;flex-direction:column;gap:12px}
.dlg h2{font-size:17px}.dlg p{margin:0;color:var(--ink-soft)}
.dlg input[type=text]{width:100%;min-height:44px;border:1px solid var(--border);border-radius:var(--r-control);background:var(--surface);color:var(--ink);font:inherit;padding:0 12px}
.dlg .bar2{display:flex;flex-wrap:wrap;gap:8px;justify-content:flex-end}
@container app (max-width:520px){.dlg .bar2{flex-direction:column-reverse}.dlg .bar2 .btn{width:100%}}
.toast{position:absolute;left:50%;bottom:20px;transform:translateX(-50%);z-index:60;background:var(--ink);color:var(--bg1);padding:12px 18px;border-radius:var(--r-control);font-weight:600;max-width:calc(100% - 32px)}
.drawer{position:absolute;z-index:41;top:0;bottom:0;left:0;width:17rem;max-width:80%;background:var(--surface);border-right:1px solid var(--border);box-shadow:var(--sh-overlay);display:flex;flex-direction:column}
.ibtn{position:absolute;inset:0;z-index:40;background:var(--overlay-bg);border:0}
input.f{width:100%;min-height:44px;border:1px solid var(--border);border-radius:var(--r-control);background:var(--surface);color:var(--ink);font:inherit;padding:0 12px}
label.l{font-weight:600;display:block;margin-bottom:4px}
@media (prefers-reduced-motion:reduce){*{animation:none!important;transition:none!important}}
</style>
</head>
<body>
<div class="tools" role="group" aria-label="Herramientas de revisión">
  <b>Revisión</b>
  <div class="tg" id="tv" role="group" aria-label="Pantalla"></div>
  <div class="tg" id="tt" role="group" aria-label="Tema"><button type="button" data-t="light">Claro</button><button type="button" data-t="dark">Oscuro</button></div>
  <div class="tg" id="tw" role="group" aria-label="Ancho"><button type="button" data-w="100%">Escritorio</button><button type="button" data-w="390px">Móvil 390</button></div>
  <div class="tg" id="ts" role="group" aria-label="Variante"></div>
</div>
<div class="frame" id="frame"></div>

<script>
const P={
home:'M3 11l9-8 9 8M5 9.5V20h5v-6h4v6h5V9.5',chk:'M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18M8 12l3 3 5-6',users:'M9 11a3 3 0 1 0 0-6 3 3 0 0 0 0 6M3 20c0-3.5 3-5.5 6-5.5s6 2 6 5.5',
book:'M4 5a2 2 0 0 1 2-2h13v16H6a2 2 0 0 0-2 2zM4 21V5M9 7h6',doc:'M6 3h9l4 4v14H6zM14 3v5h5M9 13h6M9 17h6',rec:'M6 3h12v18l-3-2-3 2-3-2-3 2zM9 8h6M9 12h6',
cog:'M12 15a3 3 0 1 0 0-6 3 3 0 0 0 0 6M19 12l2-1-2-4-2 .5-1.5-1L15 4h-4l-.5 2.5-1.5 1L7 7 5 11l2 1v2l-2 1 2 4 2-.5 1.5 1L11 20h4l.5-2.5 1.5-1 2 .5 2-4-2-1z',
up:'M12 16V4M7 9l5-5 5 5M5 20h14',menu:'M4 7h16M4 12h16M4 17h16',x:'M6 6l12 12M18 6L6 18',chev:'M6 9l6 6 6-6',chevr:'M9 6l6 6-6 6',
dl:'M12 4v11M7 11l5 5 5-5M5 20h14',ok:'M5 12l4 4 10-10',warn:'M12 3l10 18H2zM12 10v5M12 18h.01',info:'M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18M12 11v5M12 8h.01',
file:'M6 3h9l4 4v14H6zM14 3v5h5',plus:'M12 5v14M5 12h14',filt:'M4 5h16l-6 7v6l-4 2v-8z',pause:'M8 5v14M16 5v14',play:'M7 4l13 8-13 8z',redo:'M20 12a8 8 0 1 1-3-6.2M20 4v5h-5',
mod:'M4 4h7v7H4zM13 4h7v7h-7zM4 13h7v7H4zM13 13h7v7h-7z',inst:'M3 20h18M5 20V9l7-5 7 5v11M9 20v-6h6v6'};
const ic=n=>`<svg class="i" viewBox="0 0 24 24" aria-hidden="true"><path d="${P[n]}"/></svg>`;

const MENUS={
 director:[['g','Principal'],['Inicio','home'],['Aprobaciones','chk'],['Alumnos','users'],['Gestión académica','book'],['Constancias','doc'],['Facturación','rec'],['g','Institución'],['Ajustes del instituto','cog'],['Importación inicial','up']],
 plataforma:[['g','Plataforma'],['Institutos','inst'],['Módulos','mod'],['Importación inicial','up']]};
const WHO={director:['Agustina Bermejo','Director'],plataforma:['Gabriel Pérez','Administrador de plataforma']};

const ESTADOS={borrador:['Borrador','n'],errores:['Con errores','d'],listo:['Listo para importar','a'],importando:['Importando','a'],importado:['Importado','s'],cerrado:['Cerrada','n'],deshecho:['Deshecha','n']};
const BLOQUES=[
 ['Personas','Alumnos y docentes. El mail es obligatorio y no puede repetirse.','personas.xlsx','4.210','ok'],
 ['Estructura académica','Carreras con precio, materias, plan de estudios y correlativas.','estructura.xlsx','312','ok'],
 ['Comisiones históricas','Años y comisiones ya cerradas, con docente y datos del acta.','comisiones.xlsx','1.186','ok'],
 ['Inscripciones y cursadas','Quién cursó qué, con la condición final, la nota y la fecha.','cursadas.csv','12.440','err'],
 ['Egresos','Quién egresó y cuándo. No se generan certificados.',null,null,'vacio'],
 ['Notas por examen','Opcional. Solo si el instituto las necesita.',null,null,'opc']];
const LOTES=[
 ['Carga inicial 2026','errores','18.420 filas','12/11/2026','—'],
 ['Prueba de solo personas','borrador','2 de 5 bloques','13/11/2026','—'],
 ['Ensayo con copia de datos','listo','18.100 filas','09/11/2026','—'],
 ['Ensayo de estructura','importando','1.498 filas','13/11/2026','—'],
 ['Primer ensayo en staging','importado','17.960 filas','06/11/2026','Se puede deshacer'],
 ['Ensayo de egresos','cerrado','640 filas','02/11/2026','Cerrada el 03/11'],
 ['Prueba descartada','deshecho','3.100 filas','28/10/2026','Deshecha el 29/10']];
const GRUPOS=[
 ['Falta el mail','Personas','personas.xlsx',37,'neutral','Quedan afuera de la carga y se listan. Completá el mail para sumarlas.',
  [['personas.xlsx',88,'Mail','Está vacío','Completá el mail o dejá la fila afuera.'],['personas.xlsx',214,'Mail','Está vacío','Completá el mail o dejá la fila afuera.'],['personas.xlsx',530,'Mail','Está vacío','Completá el mail o dejá la fila afuera.']]],
 ['Mail repetido','Personas','personas.xlsx',18,'d','Dos personas no pueden compartir mail.',
  [['personas.xlsx',142,'Mail','Ya aparece en la fila 87','Dejá un solo registro con ese mail.'],['personas.xlsx',961,'Mail','Ya aparece en la fila 402','Dejá un solo registro con ese mail.'],['personas.xlsx',1733,'Mail','Ya aparece en la fila 1730','Dejá un solo registro con ese mail.']]],
 ['Materia que no está en el plan','Inscripciones y cursadas','cursadas.csv',64,'d','La cursada nombra una materia que no figura en la estructura.',
  [['cursadas.csv',305,'Código de materia','«MAT-214» no existe','Corregí el código o agregá la materia a estructura.xlsx.'],['cursadas.csv',306,'Código de materia','«MAT-214» no existe','Corregí el código o agregá la materia a estructura.xlsx.'],['cursadas.csv',1920,'Código de materia','«LEN-09» no existe','Corregí el código o agregá la materia a estructura.xlsx.']]],
 ['Nota fuera de la escala','Inscripciones y cursadas','cursadas.csv',9,'d','La nota no entra en la escala de la materia.',
  [['cursadas.csv',4410,'Nota final','«11» supera el máximo de 10','Corregí la nota. La escala va de 1 a 10.'],['cursadas.csv',7002,'Nota final','«0» está por debajo del mínimo','Corregí la nota. La escala va de 1 a 10.']]],
 ['Carrera sin precio','Estructura académica','estructura.xlsx',2,'d','Toda carrera necesita precio de lista y de matrícula mayores que cero.',
  [['estructura.xlsx',4,'Precio de lista','Está vacío','Informá un precio de referencia.'],['estructura.xlsx',7,'Matrícula','Es cero','Informá un valor mayor que cero.']]],
 ['Correlativas en círculo','Estructura académica','estructura.xlsx',1,'d','Una materia no puede depender, directa o indirecta, de sí misma.',
  [['estructura.xlsx',58,'Correlativa','Cadena: Álgebra → Análisis → Álgebra','Quitá una de las dos correlativas.']]]];
const BLQ_ARCH=['Todos','personas.xlsx','estructura.xlsx','cursadas.csv'];

const S={view:'lista',loteEstado:'errores',pantalla:'normal',role:'director',w:'100%',billing:'off',val:'errores',run:'curso',
 dlg:null,drawer:false,toast:'',open:null,fil:{},filPop:null,more:{},creados:false,descargado:false,cierre:'',palabra:'',nombre:'Carga inicial 2026',ver:{},pct:62};
const $=s=>document.querySelector(s);
const pill=(t,c)=>`<span class="pill p-${c}">${t}</span>`;
const esc=s=>String(s);

function shell(title,body){
 const items=MENUS[S.role].map(([l,i])=>l==='g'?`<div class="gl">${i}</div>`:`<button class="it" type="button" ${l==='Importación inicial'?'aria-current="page"':''} data-act="menu">${ic(i)}<span>${l}</span></button>`).join('');
 const [who,rol]=WHO[S.role];
 const side=`<div class="brand"><div class="logo">IB</div><div><b>Instituto Bermejo</b><small>${rol}</small></div></div><nav class="nav" aria-label="Menú">${items}</nav>`;
 return `<div class="shell"><aside class="side">${side}</aside><div class="col"><header class="hd"><div class="row-h"><button class="ib burger" type="button" data-act="drawer" aria-label="Abrir menú">${ic('menu')}</button><span class="pt">${title}</span></div><span style="color:var(--ink-faint);font-size:13px">${who}</span></header><main><div class="page">${body}</div></main></div></div>${S.drawer?`<button class="ibtn" data-act="drawer" aria-label="Cerrar menú"></button><div class="drawer">${side}</div>`:''}`;
}
const billingLine=()=>S.billing==='off'
 ?`<div class="line"><span class="dot"></span><span><b style="color:var(--ink)">Facturación apagada.</b> Se puede importar. Solo se carga pasado cerrado: lo que está en curso se arranca en la aplicación.</span></div>`
 :`<div class="notice n-d" role="alert">${ic('warn')}<p><b>La facturación está prendida y no se puede importar.</b> Hay que apagarla antes para que no se generen cobros sobre datos históricos. ${S.role==='plataforma'?'<button class="btn txt sm" data-act="toast" data-m="Abre Módulos de la plataforma">Ir a Módulos</button>':'Pedíselo al administrador de la plataforma.'}</p></div>`;
const back=(t,v)=>`<button class="back" type="button" data-view="${v}">← ${t}</button>`;
const stepper=n=>{const s=['Archivos','Revisión'];return `<div class="stepper" aria-label="Pasos">${s.map((l,i)=>`<div class="stp ${i<n?'done':i===n?'on':''}" ${i===n?'aria-current="step"':''}><i>${i<n?ic('ok'):i+1}</i>${l}</div>${i<s.length-1?'<span class="sep"></span>':''}`).join('')}</div>`};
const skel=(n)=>Array.from({length:n},()=>`<div class="tr" style="--cols:1fr"><div class="skel" style="height:16px;width:60%"></div><div class="skel" style="height:12px;width:35%"></div></div>`).join('');

function fh(key,label,opts){
 const sel=S.fil[key]||opts.slice();const act=sel.length!==opts.length;
 return `<span style="position:relative"><button class="fh ${act?'on':''}" type="button" data-act="fpop" data-k="${key}" aria-haspopup="true" aria-expanded="${S.filPop===key}">${label}${ic('filt')}</button>${S.filPop===key?`<div class="fpop" role="group" aria-label="Filtrar ${label}">${opts.map(o=>`<label><input type="checkbox" data-fk="${key}" data-fv="${o}" ${sel.includes(o)?'checked':''}>${o}</label>`).join('')}<div class="fa"><button class="btn txt sm" data-act="fclear" data-k="${key}">Quitar filtro</button><button class="btn txt sm" data-act="fpop" data-k="${key}">Listo</button></div></div>`:''}</span>`;
}
function mfilt(key,label,opts){
 const sel=S.fil[key]||opts;
 return `<div class="mfilt"><span style="color:var(--ink-faint)">${label}</span>${opts.map(o=>`<button class="btn sm ${sel.includes(o)&&sel.length!==opts.length?'pri':''}" type="button" data-act="mf" data-k="${key}" data-v="${o}" style="${sel.includes(o)&&sel.length!==opts.length?'':''}">${o}</button>`).join('')}</div>`;
}

function viewLista(){
 const head=`<div class="ph"><div><h1>Importación inicial</h1><p class="sub">Cargá la historia del instituto —personas, plan de estudios, comisiones y cursadas ya cerradas— desde las plantillas. Primero se revisa todo sin escribir nada; recién después se importa.</p></div><button class="btn pri" type="button" data-act="nuevo" >${ic('plus')}Nueva importación</button></div>`;
 let body;
 if(S.pantalla==='carga')body=`<div class="tbl">${skel(5)}</div>`;
 else if(S.pantalla==='error')body=`<div class="card"><div class="empty">${'<div class="ei">'+ic('warn')+'</div>'}<h2>No pudimos cargar las importaciones</h2><p>Revisá tu conexión e intentá de nuevo. Si sigue pasando, avisanos con este código: 7F2A-91.</p><button class="btn" type="button" data-act="toast" data-m="Reintentando…">${ic('redo')}Reintentar</button></div></div>`;
 else if(S.pantalla==='vacio')body=`<div class="card"><div class="empty"><div class="ei">${ic('up')}</div><h2>Todavía no hay ninguna importación</h2><p>Descargá las plantillas, completalas con los datos del instituto y subilas. Nada se carga hasta que vos lo confirmes.</p><button class="btn" type="button" data-act="nuevo">Crear la primera importación</button></div></div>`;
 else{
  const ops=Object.values(ESTADOS).map(e=>e[0]);const sel=S.fil.estado||ops;
  const rows=LOTES.filter(l=>sel.includes(ESTADOS[l[1]][0]));
  body=`${mfilt('estado','Estado',ops)}<div class="tbl" role="table" aria-label="Importaciones"><div class="tr th" role="row" style="--cols:2fr 1.8fr 1.2fr 1fr 24px"><span>Nombre</span>${fh('estado','Estado',ops)}<span>Contenido</span><span>Creada</span><span></span></div>${rows.length?rows.map((l,i)=>`<div class="tr clk" role="button" style="--cols:2fr 1.8fr 1.2fr 1fr 24px" tabindex="0" aria-label="Abrir ${l[0]}" data-act="lote" data-e="${l[1]}" data-n="${l[0]}"><b>${l[0]}</b><span>${pill(ESTADOS[l[1]][0],ESTADOS[l[1]][1])}${l[4]!=='—'?`<small>${l[4]}</small>`:''}</span><span><span class="lb">Contenido</span>${l[2]}</span><span><span class="lb">Creada</span>${l[3]}</span><span style="color:var(--ink-faint)">${ic('chevr')}</span></div>`).join(''):`<div class="empty"><h2>Ninguna importación coincide</h2><button class="btn sm" data-act="fclear" data-k="estado">Quitar filtro</button></div>`}</div><p class="line" style="margin:0">Hacé clic en una importación para continuar donde quedó.</p>`;
 }
 return shell('Importación inicial',`${head}${billingLine()}${body}`);
}

function blockRow(b,i){
 const [n,d,f,filas,st]=b;
 const act=st==='ok'||st==='err'?`<div class="fileok">${ic('file')}<span>${f}</span></div>`:`<button class="drop" type="button" data-act="toast" data-m="Elegí el archivo de ${n}">${ic('up')}Subir archivo o arrastrarlo acá</button>`;
 const info=st==='ok'?`${pill('Leído','s')} <small style="display:inline;margin-left:6px">${filas} filas</small>`:st==='err'?`${pill('No se pudo leer','d')}`:st==='opc'?pill('Opcional','n'):pill('Falta cargar','w');
 return `<div class="blk"><div class="nm"><b>${n}</b><small>${d}</small></div><div>${act}</div><div>${info}</div><div class="row-h"><button class="btn txt sm" type="button" data-act="toast" data-m="Descargando plantilla de ${n} (Excel)">${ic('dl')}Plantilla</button>${st==='ok'||st==='err'?`<button class="btn txt sm" type="button" data-act="toast" data-m="Elegí otro archivo">Reemplazar</button>`:''}</div>${st==='err'?`<div class="notice n-d err" role="alert">${ic('warn')}<p><b>Las columnas no coinciden con la plantilla.</b> Falta «Código de comisión». Sobra «Obs». Se rechaza el archivo entero para no cargar datos corridos.</p></div>`:''}</div>`;
}
function viewArchivos(){
 const ok=BLOQUES.filter(b=>b[4]==='ok').length;
 const body=`${back('Volver a Importación inicial','lista')}<div class="ph"><div><h1>${S.nombre}</h1><p class="sub">Subí un archivo por bloque. Podés cargar algunos hoy y completar el resto después. Plantillas en Excel o CSV, con ejemplo e instrucciones por columna.</p></div>${pill('Borrador','n')}</div>${stepper(0)}${billingLine()}<div class="card" style="padding:0"><div class="t" style="padding:14px 16px 4px"><h2>Archivos por bloque</h2><span class="line">Orden de carga: personas, estructura, comisiones, cursadas y egresos</span></div>${BLOQUES.map(blockRow).join('')}</div><div class="notice n-i">${ic('info')}<p>Los alumnos se cargan <b>sin acceso</b> y no reciben ningún mail. Las invitaciones se envían después, por oleadas. Saldos y deudas no se importan.</p></div><div class="sticky"><span class="line"><b style="color:var(--ink)">${ok} de 5 bloques leídos.</b> «Inscripciones y cursadas» no se puede leer y quedaría sin revisar.</span><div class="acts"><button class="btn pri" type="button" data-view="validacion">Revisar archivos</button></div></div>`;
 return shell('Importación inicial',body);
}

function groupRows(){
 const pops=['Todos'];const archs=BLQ_ARCH.slice(1);const tipos=GRUPOS.map(g=>g[0]);
 const fa=S.fil.arch||archs,ft=S.fil.tipo||tipos;
 const g=GRUPOS.filter(x=>fa.includes(x[2])&&ft.includes(x[0]));
 const head=`<div class="tr th" role="row" style="--cols:2fr 1.4fr .6fr 2.2fr auto">${fh('tipo','Qué está mal',tipos)}${fh('arch','Archivo',archs)}<span>Filas</span><span>Cómo corregir</span><span></span></div>`;
 return `${mfilt('arch','Archivo',archs)}<div class="tbl" role="table" aria-label="Problemas encontrados">${head}${g.length?g.map((x,i)=>{
  const k=x[0];const op=S.open===k;const shown=S.more[k]?x[6].length:Math.min(3,x[6].length);const label=S.more[k]?Math.min(x[3],100):shown;
  const tone=x[4]==='neutral'?'n':'d';
  return `<div class="tr" role="row" style="--cols:2fr 1.4fr .6fr 2.2fr auto"><div><b>${x[0]}</b><small>${x[1]}</small></div><span><span class="lb">Archivo</span>${x[2]}</span><span><span class="lb">Filas</span>${pill(x[3].toLocaleString('es-AR'),tone)}</span><span style="color:var(--ink-soft)">${x[5]}</span><button class="btn sm" type="button" data-act="open" data-k="${k}" aria-expanded="${op}">${op?'Ocultar':'Ver filas'}</button>${op?`<div class="sub-rows"><div class="sr h"><span>Archivo</span><span>Fila</span><span>Columna</span><span>Qué está mal</span><span>Cómo corregir</span></div>${x[6].slice(0,shown).map(r=>`<div class="sr"><span><span class="lb">Archivo</span>${r[0]}</span><span><span class="lb">Fila</span>${r[1]}</span><span><span class="lb">Columna</span>${r[2]}</span><span>${r[3]}</span><span style="color:var(--ink-soft)">${r[4]}</span></div>`).join('')}<div class="sf"><span>Mostrando ${label} de ${x[3].toLocaleString('es-AR')}</span><span class="row-h">${(!S.more[k]&&x[3]>shown)?`<button class="btn txt sm" data-act="more" data-k="${k}">Ver más</button>`:''}<button class="btn txt sm" data-act="toast" data-m="Descargando solo las filas con error de este problema">${ic('dl')}Descargar estas filas</button></span></div></div>`:''}</div>`}).join(''):`<div class="empty"><h2>Ningún problema coincide con el filtro</h2></div>`}</div>`;
}
function viewValidacion(){
 const err=S.val==='errores';
 let main;
 if(S.pantalla==='carga'){
  main=`<div class="stats">${Array.from({length:4},()=>`<div class="stat"><div class="skel" style="height:12px;width:60%;margin-bottom:10px"></div><div class="skel" style="height:24px;width:40%"></div></div>`).join('')}</div><div class="card"><div class="line">${ic('info')}<span>Revisando los archivos… Todavía no se escribió nada.</span></div><div class="bar"><i style="width:55%"></i></div></div><div class="tbl">${skel(4)}</div>`;
 }else{
  const resumen=err
   ?`<div class="stats"><div class="stat s-s"><small>Filas correctas</small><b>18.291</b></div><div class="stat s-d"><small>Con error</small><b>94</b></div><div class="stat"><small>Ya existían</small><b>0</b></div><div class="stat s-w"><small>En conflicto</small><b>0</b></div><div class="stat"><small>Sin mail, afuera</small><b>37</b></div></div>`
   :`<div class="stats"><div class="stat s-s"><small>Filas correctas</small><b>18.385</b></div><div class="stat s-d"><small>Con error</small><b>0</b></div><div class="stat"><small>Ya existían</small><b>0</b></div><div class="stat s-w"><small>En conflicto</small><b>0</b></div><div class="stat"><small>Sin mail, afuera</small><b>37</b></div></div>`;
  const bl=[['Personas',4210,err?55:0],['Estructura académica',312,err?3:0],['Comisiones históricas',1186,0],['Inscripciones y cursadas',12440,err?73:0]];
  const porBloque=`<div class="card" style="padding:0"><div class="t" style="padding:14px 16px 4px"><h2>Resultado por bloque</h2><span class="line">Revisado sin escribir ningún dato</span></div>${bl.map(b=>`<div class="pb"><b>${b[0]}</b><div class="bar ${b[2]?'bad':'ok'}"><i style="width:${b[2]?Math.max(2,Math.round(100-b[2]/b[1]*100)):100}%"></i></div><span>${b[2]?pill(b[2]+' filas con error','d'):pill('Todo correcto','s')} <small style="color:var(--ink-faint)">de ${b[1].toLocaleString('es-AR')}</small></span></div>`).join('')}</div>`;
  const motivo=err?`<span class="line">${ic('warn')}<span><b style="color:var(--ink)">Importar está bloqueado:</b> hay 94 filas con error.</span></span>`:`<span class="line">${ic('ok')}<span><b style="color:var(--ink)">Todo listo.</b> Se van a crear 4.210 personas, 12 carreras, 1.186 comisiones, 12.440 cursadas y 184 egresos.</span></span>`;
  const blocked=S.billing==='on';
  main=`${resumen}${err?`<div class="notice n-i">${ic('info')}<p><b>37 personas sin mail quedan afuera de la carga</b> y no cuentan como error. Descargá la lista para completarlas y sumarlas después.</p></div>`:''}${porBloque}${err?`<h2 style="font-size:16px">Qué hay que corregir</h2>${groupRows()}`:`<div class="notice n-w">${ic('info')}<p>Antes de importar, revisá el resumen. Cada validación nueva reemplaza a la anterior.</p></div>`}${blocked?`<div class="notice n-d" role="alert">${ic('warn')}<p><b>La facturación está prendida.</b> Hay que apagarla antes de importar.</p></div>`:''}`;
  var bar=err
   ?`<div class="sticky">${motivo}<div class="acts"><button class="btn" type="button" data-act="toast" data-m="Descargando reporte de errores (CSV)">${ic('dl')}Descargar reporte</button><button class="btn pri" type="button" data-view="archivos">Subir archivos corregidos</button></div></div>`
   :`<div class="sticky">${motivo}<div class="acts"><button class="btn" type="button" data-act="toast" data-m="Descargando reporte (CSV)">${ic('dl')}Descargar reporte</button><button class="btn pri" type="button" data-act="${blocked?'blocked':'confirmar'}" ${blocked?'aria-disabled="true" style="opacity:.45"':''}>Importar</button></div></div>`;
 }
 const hdr=`${back('Volver a los archivos','archivos')}<div class="ph"><div><h1>Revisión de los archivos</h1><p class="sub">Se revisó todo sin escribir nada. Corregí los problemas, volvé a subir los archivos y revisá de nuevo las veces que haga falta.</p></div>${err?pill('Con errores','d'):pill('Listo para importar','s')}</div>${stepper(1)}${billingLine()}`;
 return shell('Importación inicial',`${hdr}${main}${S.pantalla==='carga'?'':bar}`);
}

function viewImportando(){
 const fallo=S.run==='fallo',pausa=false,pc=S.pct;
 const bl=[['Personas',4210,'ok'],['Estructura académica',312,'ok'],['Comisiones históricas',1186,'ok'],['Inscripciones y cursadas',12440,'run'],['Egresos',184,'wait']];
 const st=fallo?pill('Parcial: falta reintentar','w'):pausa?pill('Pausada','n'):pill('Importando','a');
 const hecho=Math.round(18332*pc/100);
 const rows=bl.map(b=>{const p=b[2]==='ok'?100:b[2]==='wait'?0:Math.max(2,Math.round((pc/100*18332-5708)/12440*100));const pp=b[2]==='run'?Math.min(99,p):p;
  return `<div class="pb"><b>${b[0]}</b><div class="bar ${b[2]==='ok'?'ok':fallo&&b[2]==='run'?'bad':''}"><i style="width:${pp}%"></i></div><span>${b[2]==='ok'?pill('Terminado','s'):b[2]==='wait'?pill('En espera','n'):fallo?pill('Falta reintentar','w'):pausa?pill('Pausada','n'):pill(Math.round(pp)+'%','a')} <small style="color:var(--ink-faint)">${Math.round(b[1]*pp/100).toLocaleString('es-AR')} de ${b[1].toLocaleString('es-AR')}</small></span></div>`}).join('');
 const acts=fallo?`<button class="btn pri" type="button" data-act="retry">${ic('redo')}Reintentar lo que falta</button>`:pausa?`<button class="btn pri" type="button" data-act="resume">${ic('play')}Reanudar</button>`:`<button class="btn" type="button" data-act="pause">${ic('pause')}Pausar</button>`;
 const body=`${back('Volver a Importación inicial','lista')}<div class="ph"><div><h1>${S.nombre}</h1><p class="sub">Podés cerrar esta pantalla: la importación sigue sola. Volvé cuando quieras desde la lista.</p></div>${st}</div>
 ${fallo?`<div class="notice n-w" role="alert">${ic('warn')}<p><b>Una parte no se pudo cargar y quedó sin guardar.</b> Un dato cambió mientras se importaba (la comisión LEN-09 fue modificada a mano). No quedó nada a medias. Reintentá: sigue desde donde quedó y no duplica nada.</p></div>`:''}
 <div class="card"><div class="t"><h2>${hecho.toLocaleString('es-AR')} de 18.332 filas</h2><span class="line">Tiempo estimado: ${fallo||pausa?'—':'6 min'}</span></div><div class="bar ${fallo?'bad':''}" role="progressbar" aria-valuenow="${pc}" aria-valuemin="0" aria-valuemax="100" aria-valuetext="${hecho.toLocaleString('es-AR')} de 18.332 filas"><i style="width:${pc}%"></i></div></div>
 <div class="card" style="padding:0"><div class="t" style="padding:14px 16px 4px"><h2>Avance por bloque</h2></div>${rows}</div>
 <div class="sticky"><span class="line">${fallo?'Faltan 2.140 filas por cargar.':'Cargando de a poco para no frenar el sistema. Podés cerrar la pantalla.'}</span><div class="acts">${fallo?acts:''}</div></div>`;
 return shell('Importación inicial',body);
}

function viewReporte(){
 const ro=S.cierre;const body=`${back('Volver a Importación inicial','lista')}<div class="ph"><div><h1>${S.nombre}</h1><p class="sub">${ro==='cerrado'?'Cerrada el 03/11/2026 por Agustina Bermejo. Queda como constancia y ya no se puede deshacer.':ro==='deshecho'?'Deshecha el 29/10/2026 por Agustina Bermejo. Lo que había creado se borró; el sistema quedó como antes.':'La importación terminó. Revisá el reporte y recorré el sistema antes de cerrarla: hasta entonces se puede deshacer completa.'}</p></div>${ro?pill(ESTADOS[ro][0],'n'):pill('Importado','s')}</div>
 <div class="stats"><div class="stat s-s"><small>Creadas</small><b>18.332</b></div><div class="stat"><small>Ya existían igual</small><b>0</b></div><div class="stat s-w"><small>En conflicto</small><b>0</b></div><div class="stat"><small>Sin mail, afuera</small><b>37</b></div></div>
 <div class="card"><div class="t"><h2>Qué se creó</h2></div><div class="created"><div><span>Personas</span><b>4.210</b></div><div><span>Carreras</span><b>12</b></div><div><span>Materias</span><b>164</b></div><div><span>Comisiones</span><b>1.186</b></div><div><span>Cursadas</span><b>12.440</b></div><div><span>Egresos</span><b>184</b></div></div><p style="margin-top:4px">Los alumnos quedaron <b>sin acceso</b>; no se envió ningún mail. Facturación sigue apagada.</p></div>
 ${ro?'':`<div class="card"><h2>Mientras no la cierres</h2><p>Podés <b>deshacer</b> toda la importación: se borra solo lo que ella creó. Si alguien ya trabajó sobre esos datos (por ejemplo, un alumno inició sesión), no se puede deshacer y te mostramos qué lo impide.</p><div class="row-h"><button class="btn txt" type="button" data-view="deshacer" style="padding-left:0">Deshacer esta importación…</button></div></div>`}
 ${ro?`<div class="sticky"><span class="line">Solo lectura.</span><div class="acts"><button class="btn" type="button" data-act="descarga">${ic('dl')}Descargar reporte</button></div></div>`:`<div class="sticky"><span class="line">${S.descargado?`${ic('ok')}<span>Reporte descargado. Ya podés cerrar.</span>`:'Descargá el reporte para poder cerrar.'}</span><div class="acts"><button class="btn" type="button" data-act="descarga">${ic('dl')}Descargar reporte</button><button class="btn pri" type="button" data-act="cerrar" ${S.descargado?'':'aria-disabled="true" style="opacity:.45"'}>Cerrar la importación</button></div></div>`}`;
 return shell('Importación inicial',body);
}
function viewDeshacer(){
 const bloq=S.val==='bloqueado';
 const body=`${back('Volver al reporte','reporte')}<div class="ph"><div><h1>Deshacer la importación</h1><p class="sub">Se borra todo lo que creó «${S.nombre}», en orden inverso. Lo que ya existía antes no se toca.</p></div>${pill('Importado','s')}</div>
 ${bloq?`<div class="notice n-d" role="alert">${ic('warn')}<p><b>No se puede deshacer: hay actividad posterior.</b> No se borró nada. Para poder deshacer, primero hay que resolver lo que sigue.</p></div><div class="card"><h2>Qué lo impide</h2><ul class="ul"><li>3 alumnos importados ya iniciaron sesión (Valentina Suárez, Joaquín Méndez, Lucía Ferreyra).</li><li>1 alumna importada se inscribió a una materia nueva.</li><li>Se cargó una nota nueva sobre una persona importada.</li></ul></div>`
 :`<div class="card"><h2>Se va a borrar</h2><div class="created"><div><span>Personas</span><b>4.210</b></div><div><span>Carreras</span><b>12</b></div><div><span>Comisiones</span><b>1.186</b></div><div><span>Cursadas</span><b>12.440</b></div><div><span>Egresos</span><b>184</b></div></div><p>Nadie inició sesión ni cargó datos nuevos sobre lo importado, así que se puede deshacer completo. Después podés corregir los archivos e importar de nuevo.</p></div>`}
 <div class="sticky"><span class="line">${bloq?'No hay nada para deshacer hasta resolver lo anterior.':'Se pide una confirmación escrita antes de borrar.'}</span><div class="acts"><button class="btn dan" type="button" data-act="undo" ${bloq?'disabled':''}>Deshacer la importación</button></div></div>`;
 return shell('Importación inicial',body);
}
function viewNuevo(){
 return shell('Importación inicial',`${back('Volver a Importación inicial','lista')}<div class="ph"><div><h1>Nueva importación</h1><p class="sub">Ponele un nombre que te ayude a reconocerla, por ejemplo «Carga inicial 2026». Después subís los archivos.</p></div></div>${billingLine()}<div class="card" style="max-width:520px"><div><label class="l" for="nm">Nombre</label><input class="f" id="nm" type="text" value="Carga inicial 2026"></div><p>Solo una importación puede estar importando a la vez.</p><div class="row-h"><button class="btn" type="button" data-view="lista">Cancelar</button><button class="btn pri" type="button" data-view="archivos" ${S.billing==='on'?'disabled':''}>Crear y subir archivos</button></div></div>`);
}
function dialog(){
 const d=S.dlg;if(!d)return'';let h='';
 if(d.k==='cerrar'){const ok=S.palabra.trim().toUpperCase()==='CERRAR';
  h=`<h2 id="dt">Cerrar la importación</h2><p>Después de cerrarla <b>ya no se puede deshacer</b>. Esto es lo que queda definitivo:</p><ul class="ul"><li>18.332 registros creados (4.210 personas, 12.440 cursadas, 184 egresos).</li><li>37 personas sin mail quedaron afuera.</li><li>El reporte descargado queda como constancia.</li></ul><label class="l" for="pw" style="margin-top:4px">Para confirmar, escribí CERRAR</label><input id="pw" type="text" autocomplete="off" value="${S.palabra}"><div class="bar2"><button class="btn" type="button" data-act="close">Volver</button><button class="btn dan" type="button" data-act="ok-cerrar" ${ok?'':'disabled'}>Cerrar la importación</button></div>`;}
 if(d.k==='deshacer'){const ok=S.palabra.trim().toUpperCase()==='DESHACER';h=`<h2 id="dt">Deshacer la importación</h2><p>Se borran <b>18.332 registros</b>: 4.210 personas, 12 carreras, 1.186 comisiones, 12.440 cursadas y 184 egresos. Lo que ya existía antes no se toca.</p><label class="l" for="pw">Para confirmar, escribí DESHACER</label><input id="pw" type="text" autocomplete="off" value="${S.palabra}"><div class="bar2"><button class="btn" type="button" data-act="close">Volver</button><button class="btn dan" type="button" data-act="ok-deshacer" ${ok?'':'disabled'}>Deshacer la importación</button></div>`;}
 if(d.k==='confirmar'){h=`<h2 id="dt">Importar ahora</h2><p>Se van a crear 4.210 personas, 12 carreras, 1.186 comisiones, 12.440 cursadas y 184 egresos.</p><ul class="ul"><li>La facturación está apagada y no se toca.</li><li>No se envía ningún aviso ni mail.</li><li>Los alumnos quedan sin acceso hasta que los invites.</li></ul><p>Podés deshacer todo hasta que cierres la importación.</p><div class="bar2"><button class="btn" type="button" data-act="close">Volver</button><button class="btn pri" type="button" data-act="ok-importar">Importar</button></div>`;}
 return `<div class="scrim" data-act="scrim"><div class="dlg" role="dialog" aria-modal="true" aria-labelledby="dt">${h}</div></div>`;
}

const VIEWS=[['lista','Lista'],['nuevo','Nueva'],['archivos','Archivos'],['validacion','Revisión'],['importando','Importando'],['reporte','Reporte final'],['deshacer','Deshacer']];
function render(){
 const v=S.view;
 const fn={lista:viewLista,nuevo:viewNuevo,archivos:viewArchivos,validacion:viewValidacion,importando:viewImportando,reporte:viewReporte,deshacer:viewDeshacer}[v];
 const keep=document.querySelector('main')?.scrollTop||0;
 $('#frame').innerHTML=fn()+dialog()+(S.toast?`<div class="toast" role="status">${S.toast}</div>`:'');
 const m=document.querySelector('main');if(m)m.scrollTop=keep;
 $('#frame').style.setProperty('--w',S.w);
 $('#tv').innerHTML=VIEWS.map(([k,l])=>`<button type="button" data-view="${k}" aria-pressed="${k===v}">${l}</button>`).join('');
 const sb=[];
 const g=(label,key,opts)=>`<span>${label}</span>`+opts.map(([k,l])=>`<button type="button" data-set="${key}" data-v="${k}" aria-pressed="${S[key]===k}">${l}</button>`).join('');
 let h='';
 if(v==='lista')h+=g('Pantalla','pantalla',[['normal','Normal'],['carga','Cargando'],['vacio','Vacía'],['error','Con error']]);
 if(v==='validacion')h+=g('Resultado','val',[['errores','Con errores'],['limpio','Sin errores']])+g('Pantalla','pantalla',[['normal','Normal'],['carga','Cargando']]);
 if(v==='importando')h+=g('Estado','run',[['curso','En curso'],['fallo','Falló una parte']]);
 if(v==='deshacer')h+=g('Resultado','val',[['limpio','Se puede'],['bloqueado','Hay actividad posterior']]);
 h+=g('Facturación','billing',[['off','Apagada'],['on','Prendida']])+g('Quién mira','role',[['director','Director'],['plataforma','Admin. plataforma']]);
 $('#ts').innerHTML=h;
 document.querySelectorAll('#tw button').forEach(b=>b.setAttribute('aria-pressed',b.dataset.w===S.w));
 const th=document.documentElement.dataset.theme||(matchMedia('(prefers-color-scheme:dark)').matches?'dark':'light');
 document.querySelectorAll('#tt button').forEach(b=>b.setAttribute('aria-pressed',b.dataset.t===th));
}
function say(m){S.toast=m;render();clearTimeout(say.t);say.t=setTimeout(()=>{S.toast='';render()},2400)}
function go(v){S.view=v;S.dlg=null;S.drawer=false;S.filPop=null;S.pantalla='normal';S.open=null;if(v==='validacion'&&S.val==='bloqueado')S.val='errores'}
document.addEventListener('click',e=>{
 const g=e.target.closest('[data-view],[data-set],[data-t],[data-w],[data-act]');
 if(S.filPop&&!e.target.closest('.fpop')&&!e.target.closest('[data-act=fpop]')){S.filPop=null;render()}
 if(!g)return;const d=g.dataset;
 if(d.view)go(d.view);
 else if(d.set){S[d.set]=d.v;if(d.set==='val'&&S.view==='deshacer'){}}
 else if(d.t)document.documentElement.dataset.theme=d.t;
 else if(d.w)S.w=d.w;
 else if(d.act){const a=d.act;
  if(a==='scrim'){if(e.target!==g)return;S.dlg=null;S.palabra=''}
  else if(a==='close'){S.dlg=null;S.palabra=''}
  else if(a==='drawer')S.drawer=!S.drawer;
  else if(a==='menu'){S.drawer=false;go('lista')}
  else if(a==='nuevo')go('nuevo');
  else if(a==='lote'){S.nombre=d.n;const m={borrador:'archivos',errores:'validacion',listo:'validacion',importando:'importando',importado:'reporte',cerrado:'reporte',deshecho:'reporte'};S.cierre=d.e==='cerrado'?'cerrado':d.e==='deshecho'?'deshecho':'';if(d.e==='errores')S.val='errores';if(d.e==='listo')S.val='limpio';go(m[d.e]);S.descargado=false}
  else if(a==='toast')return say(d.m);
  else if(a==='fpop'){S.filPop=S.filPop===d.k?null:d.k}
  else if(a==='fclear'){delete S.fil[d.k];S.filPop=null}
  else if(a==='mf'){const all={estado:Object.values(ESTADOS).map(x=>x[0]),arch:BLQ_ARCH.slice(1)}[d.k];S.fil[d.k]=(S.fil[d.k]&&S.fil[d.k].length===1&&S.fil[d.k][0]===d.v)?all:[d.v]}
  else if(a==='open')S.open=S.open===d.k?null:d.k;
  else if(a==='more')S.more[d.k]=true;
  else if(a==='blocked')return say('No se puede importar con la facturación prendida.');
  else if(a==='confirmar'){S.dlg={k:'confirmar'}}
  else if(a==='ok-importar'){S.dlg=null;S.run='curso';S.pct=8;go('importando');startRun();return say('Importación iniciada.')}
  else if(a==='pause'){S.run='pausa'}
  else if(a==='resume'){S.run='curso'}
  else if(a==='retry'){S.run='curso';return say('Reintentando lo que falta.')}
  else if(a==='descarga'){S.descargado=true;return say('Reporte descargado.')}
  else if(a==='cerrar'){if(!S.descargado)return say('Descargá primero el reporte completo.');S.dlg={k:'cerrar'};S.palabra=''}
  else if(a==='ok-cerrar'){S.dlg=null;S.palabra='';go('lista');return say('Importación cerrada. Ya no se puede deshacer.')}
  else if(a==='undo'){S.dlg={k:'deshacer'};S.palabra=''}
  else if(a==='ok-deshacer'){S.dlg=null;S.palabra='';go('lista');return say('Importación deshecha. El sistema quedó como antes.')}
 }
 render();
});
document.addEventListener('change',e=>{const c=e.target;if(c.dataset.fk){const all={estado:Object.values(ESTADOS).map(x=>x[0]),arch:BLQ_ARCH.slice(1),tipo:GRUPOS.map(x=>x[0])}[c.dataset.fk];const cur=S.fil[c.dataset.fk]||all.slice();S.fil[c.dataset.fk]=c.checked?[...cur,c.dataset.fv]:cur.filter(x=>x!==c.dataset.fv);render();const f=document.querySelector(`[data-fk="${c.dataset.fk}"]`);}});
document.addEventListener('input',e=>{if(e.target.id==='pw'){S.palabra=e.target.value;const w=S.dlg&&S.dlg.k==='deshacer'?'DESHACER':'CERRAR';const ok=S.palabra.trim().toUpperCase()===w;const b=document.querySelector('[data-act=ok-cerrar],[data-act=ok-deshacer]');if(b)b.disabled=!ok}});
document.addEventListener('keydown',e=>{if(e.key==='Escape'){if(S.dlg){S.dlg=null;S.palabra=''}S.filPop=null;S.drawer=false;render()}
 if((e.key==='Enter'||e.key===' ')&&e.target.matches('.tr.clk')){e.preventDefault();e.target.click()}});
let tm=null;function startRun(){clearInterval(tm);tm=setInterval(()=>{if(S.view==='importando'&&S.run==='curso'){S.pct=Math.min(S.pct+2,100);if(S.pct>=100){clearInterval(tm);S.nombre='Carga inicial 2026';}render()}},1500)}
render();
</script>
</body>
</html>

```
