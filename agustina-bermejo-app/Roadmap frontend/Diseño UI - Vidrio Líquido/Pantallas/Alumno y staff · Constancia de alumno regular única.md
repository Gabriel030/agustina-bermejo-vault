---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Constancia de alumno regular única (Mis carreras, Constancias del staff, verificación pública)
rol: Alumno, Administrativo, Director
archivo original: Alumno y staff · Constancia de alumno regular única.html
artifact: https://claude.ai/artifact/GjS1gHxQoNJQenHvEBoozx
diseño: Dirección B
estado: mockup aprobado
aprobado: 2026-11-13
---
# Alumno y staff · Constancia de alumno regular única

Retira el flujo viejo (`GET /me/program-enrollments/{id}/certificates/regular`, PDF al vuelo sin código) y deja solo el nuevo (`regular_student_certificate`: código de 26 caracteres, QR, vigencia 30 días). Decisión de Gabriel (14-nov). Análisis de origen: [[Análisis - Legado de institution y billing_period (DB-8, 14-nov)]] (sección 4). Plan de épica: [[Plan de implementación - Certificado de alumno regular]] (fases 23.4, 23.F1, 23.F2). Aprobado por Gabriel el 13-nov; sus decisiones están en la sección «Decisiones de Gabriel (13-nov)».

## Hallazgos del código real (origen/develop, 13-nov)
- El flujo nuevo hoy es solo de staff: `RegularCertificateController` (`/regular-certificates`, `eligibility`, listar, PDF) exige `ADMINISTRATIVO` o `DIRECTOR`; `RegularCertificateRequestController` solo lista. No existe ningún endpoint de alumno (`/me/regular-certificates` es de la fase 23.4, sin implementar). El canal `STUDENT_PORTAL` y el resultado `PENDING_STAFF` existen en el modelo pero nada los usa.
- El front no tiene ninguna pantalla del flujo nuevo. El menú «Constancias» de Administrativo y Director es un Placeholder («Próximamente»). La página pública `/verificar/:code` sí existe y ya resuelve Vigente, Vencido, Revocado y no encontrado.
- Retirar el viejo sin construir el pedido del alumno deja a todos los alumnos sin constancia. Con facturación apagada (el modo real hoy) el nuevo exige que staff confirme el «al día» con evidencia (`RegularStandingGate`, modo `OFF`/`MIRROR`), así que el alumno solo puede pedir y esperar. Es un cambio de comportamiento: hoy se la baja al instante.
- El viejo no mira asistencia; el nuevo sí (`RegularityEvaluator`). Un alumno libre en todas sus materias hoy la baja y mañana no.
- `ProgramCertificateIssuer` también emite «materias aprobadas», que NO tiene equivalente nuevo: ese método, su endpoint y `certificate_issuance` (tipo `APPROVED_SUBJECTS`) siguen.
- `RegularCertificateIssuer.issue` siempre graba un pedido nuevo con resultado `ISSUED`: un pedido `PENDING_STAFF` quedaría abierto para siempre salvo que se lo cierre al emitir.

## Qué muestra el mockup
1. Alumno · antes: cabecera con dos botones siempre visibles; el rechazo llega como aviso emergente.
2. Alumno · después: nueva pestaña «Constancias» en Mis carreras. Una tarjeta «Alumno regular» con una sola pill y una sola acción por estado: Disponible, En revisión (con «Cancelar pedido»), Vigente (código agrupado, copiar, descargar PDF, copiar enlace), Vencida (pedir una nueva), No disponible por asistencia o por pagos (motivo llano, sin importes, con enlace a Asistencia o Pagos) y No disponible por rechazo (motivo textual de administración). «Materias aprobadas» queda como fila aparte con el rótulo «Sin código de verificación». Historial de vencidas sin descarga.
3. Constancia vieja y nueva: comparación de los dos PDF.
4. Verificación pública: sin cambios; cuatro resultados.
5. Staff · Pedidos y Emitidas (Administrativo y Director): «Confirmar y emitir» (nota opcional), «Rechazar» con motivo, «Revocar» solo Director con motivo.

## Constancia vieja ya descargada (propuesta)
Nunca tuvo código ni QR: no se podía verificar antes y no se puede después. No se invalida ni se avisa. Se agrega una línea al pie de la pestaña si el alumno tiene historial («Las constancias descargadas antes del dd/mm no tienen código de verificación») y la pantalla de «no encontrado» aclara lo mismo. Sus filas en `certificate_issuance` se conservan como auditoría.

## Componentes a usar
`PageContainer`, `Tabs` (`segmented`), `StatusPill`, `Button` (`gradient` primario, `outline`, `text`, `destructive`), `Select`, `DataTable` (con `renderExpanded`, cards bajo 768 px), `DropdownMenu`, `ConfirmActionDialog` (o `Dialog`) con `Textarea`, `EmptyState`, `LoadErrorState`, `toast`. Componentes nuevos: ninguno compartido. De dominio, en `features/graduation/certificates/`: `RegularCertificateCard` (mapa estado a pill/texto/acción, como `graduationState.js`) y `CodeWithCopy` (código en grupos de 4 con copiar).

## Revisión ux-advisor
Incorporado: «Rechazar» con motivo que ve el alumno; «Revocar» con motivo solo para Director (la pill Revocada necesita una acción que la produzca); enlaces a Asistencia y Pagos en los estados sin salida; fecha del pedido y cancelar como acción discreta; sin checkbox en el diálogo (la frase va en la descripción); nota de emisión opcional y motivo obligatorio solo al rechazar y revocar; código agrupado con copiar; línea de constancias viejas; historial «Venció el… · sin descarga» según emisiones previas y no según el estado; una sola pill por fila; un solo botón primario por fila con el resto en el menú; resumen del alumno en fila expandible; pestañas de 44 px; menú sin recorte; tarjeta como mapa estado a contenido. Descartado: fusionar Egreso y Constancias en «Trámites» (toca la pestaña Egreso, fuera de alcance): queda como pregunta para Gabriel. Pendiente de la implementación en React: foco inicial y trampa de foco (vienen con `Dialog` de shadcn), `DropdownMenu` con portal.

## Spec de implementación

### Qué se elimina
Backend:
- `MeCertificateController.regularCertificate` (`GET /me/program-enrollments/{id}/certificates/regular`).
- `ProgramCertificateIssuer.issueRegularCertificate` y sus dependencias que solo usaba esa rama (`StudentOverdueDebtQuery`, `programProgressReader.hasActiveEnrollment`, el uso de `EnrollmentFeeRequirementScope.CERTIFICATE` si no lo usa «materias aprobadas»: sí lo usa, queda). Se verifica con ArchUnit y compilación.
- Tests: los casos de regular en `ProgramCertificateIssuerTest` (líneas ~167-212); fila 220 de `authorization-matrix.csv`; entrada de `contracts/openapi.json` (línea ~43899); congelado de ArchUnit `archunit-frozen/6f93d0ad-…` (línea 259, se regenera); bruno `9. Constancia regular sin cursada activa (400).bru`.
- `docs/context/backend.md:350-356` (describe el flujo viejo como «nunca persistido»); `docs/api/error-catalog.md:71` solo si `CertificateNotEligibleException` queda sin uso (hoy lo usa también «materias aprobadas» por cursada: verificar).
Front:
- `CertificateActions.jsx`: se saca el botón «Constancia de alumno regular» (queda «materias aprobadas», que pasa a la pestaña Constancias); `AlumnoMisCarreras.jsx` deja de renderizarlo en la cabecera; tests `AlumnoMisCarreras.test.jsx:117`.

### Qué se conserva
Tabla `certificate_issuance`, entidad, repositorio y el valor `REGULAR_STUDENT` de `CertificateType` y del CHECK (V209/V211): hay filas viejas. Sin migración Flyway. `regular_student_certificate`, `regular_certificate_request`, la página pública y `CertificateVerificationSource` no cambian.

### Qué se agrega (la fase 23.4 del plan, recortada)
- `POST /me/regular-certificates` (body `kind`, `enrollmentId`): 201 con la constancia si emite sola (facturación `FULL`, regular y sin deuda), 202 con el pedido en `PENDING_STAFF` si falta confirmación de staff, 409 `REGULAR_CERTIFICATE_ALREADY_ISSUED` si hay una vigente, 422 `NOT_REGULAR` con los motivos. Ownership por `CurrentStudentService`. Canal `STUDENT_PORTAL`.
- `GET /me/regular-certificates?enrollmentId=&kind=`: estado para la tarjeta (disponible, pendiente con fecha, vigente, vencida, no disponible con motivo y tipo `ATTENDANCE` o `PAYMENTS` o `REJECTED`, historial). Sin importes.
- `GET /me/regular-certificates/{id}/pdf` (solo vigente; vencida devuelve 409 `CERTIFICATE_EXPIRED`).
- `DELETE /me/regular-certificate-requests/{id}` (cancelar pedido pendiente propio).
- Staff: `POST /regular-certificate-requests/{id}/reject` (motivo 10-500; el alumno lo ve), emisión que cierra el pedido pendiente (`linkCertificate`) en vez de crear otro, nota de evidencia opcional en modo `OFF`/`MIRROR` (hoy `RegularStandingGate` exige 10-500 caracteres: se relaja a opcional y se confirma con Gabriel), `POST /regular-certificates/{id}/revoke` (Director, motivo; la entidad ya tiene `revokedAt`, `revokedById`, `revocationReason`).
- Aviso en la campana al emitir o rechazar (`RegularCertificateIssuedEvent` ya existe; falta el de rechazo y el listener).
- Rate limit del pedido por alumno.

### Cambios de contrato (`contracts/openapi.json`)
Rompe: se elimina `GET /me/program-enrollments/{id}/certificates/regular` (lleva la etiqueta `contract-break-approved`, la pone el orquestador). Aditivos: los endpoints nuevos. Filas nuevas en `authorization-matrix.csv` por cada uno.

### Pantallas
Alumno: pestaña «Constancias» (tarjeta regular + fila materias aprobadas + historial + línea de constancias viejas). Staff: la ruta `constancias` deja de ser Placeholder: pestañas Pedidos y Emitidas (`DataTable`), diálogos de confirmar, rechazar y revocar. Pública: sin cambios.

### Paquetes (≤100k tokens cada uno) y orden
1. B1 backend, ~80k: endpoints del alumno (pedido, estado, PDF, cancelar), `PENDING_STAFF`, cierre del pedido al emitir, aviso. Tests de integración por modo `OFF`/`MIRROR`/`FULL`, ownership con sabotaje (quitar el filtro debe fallar), vigente única, vencida con `Clock`, no regular por asistencia.
2. B2 backend, ~60k: rechazar y revocar (con roles), nota opcional, aviso de rechazo. Tests de rol (Administrativo no revoca), motivo mínimo, revocada deja de verificar en la página pública.
3. F1 front alumno, ~70k: pestaña Constancias, mapa de estados, hooks, tests Vitest por estado y por ancho, y saca el botón viejo del front.
4. F2 front staff, ~80k: pantalla Constancias de Administrativo y Director con sus diálogos, tests.
5. B3 retiro backend, ~40k, SOLO cuando B1, B2, F1 y F2 estén mergeados: borra el endpoint y el método viejos, tests, matriz, OpenAPI, bruno, docs, regenera congelado de ArchUnit. Si se retira antes, los alumnos se quedan sin constancia.
Cada paquete corre `architecture/`, `billing/catalog/` y `billing/invoice/domain/` con `-Darchunit.freeze.store.default.allowStoreUpdate=false`.

### Pruebas de aceptación del retiro
- Con alumno demo en `OFF`: pide, queda En revisión; el administrativo confirma y emite; el alumno recibe aviso y descarga; la página pública muestra Vigente.
- Con `FULL` y deuda: «No disponible por pagos» sin importes.
- `GET .../certificates/regular` devuelve 404; `approved-subjects` sigue igual; `certificate_issuance` conserva sus filas (conteo antes y después).

## Preguntas abiertas para Gabriel
1. Facturación apagada: ¿el alumno pide y administración confirma (recomendado, plan D3 y definición de regular), o se emite sola sin confirmar el «al día» (cambia D-L1-08)?
2. ¿Nota de evidencia opcional al confirmar (recomendado) u obligatoria como hoy en el modelo?
3. ¿Las vencidas se descargan (recomendado que no: la verificación pública ya dice Vencida)?
4. Pestañas de Mis carreras: ¿«Constancias» suelta (7 pestañas) o fusionar Egreso y Constancias en «Trámites» (recomendado, vuelve a 6)?
5. ¿Alcance: staff (F2) y revocar (B2) dentro de este retiro (recomendado: sin staff no hay quien confirme) o se parten?

## Decisiones de Gabriel (13-nov)

- Facturación apagada: el alumno pide la constancia y administración confirma; no se emite sola.
- Nota de evidencia opcional al confirmar.
- Las constancias vencidas no se descargan; quedan en el historial sin descarga.
- Egreso y Constancias se fusionan en una pestaña «Trámites» en Mis carreras.
- Staff (Pedidos y Emitidas) y revocar (solo Director) entran en este retiro.
- Tras un rechazo, el alumno puede volver a pedir la constancia.
- Flujo viejo retirado: se borra `GET /me/program-enrollments/{id}/certificates/regular`. La tabla `certificate_issuance` se conserva como auditoría, con sus filas intactas.

## Estado de implementación

- Endpoints del alumno: #850.
- Rechazar y revocar: #854.
- Pantalla del alumno: #855.
- Pantalla de staff: #857.
- Datos del alumno: #859.
- Retiro de la vieja: #863.
- Todo en release 17 (#864, mergeado el 13-nov).

## Código fuente
```html
<title>Constancia de regular única</title>
<meta name="claude:viewport-fit-sides" content="cover">
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Manrope:wght@400;500;600;700&family=Sora:wght@600;700&display=swap">
<style>
/* Dirección B (tokens-b.css). Una sola constancia de regular: pedido del alumno, bandeja de staff y verificación pública. */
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

.frame{container-type:inline-size;container-name:app;position:relative;margin:0 auto;width:var(--w,100%);max-width:min(100%,1440px);height:clamp(620px,calc(100svh - 190px),900px);border:1px solid var(--border);border-radius:var(--r-card);overflow:hidden;background:var(--bg1)}
.shell{display:flex;height:100%}
.side{display:none;flex-direction:column;width:232px;flex:none;background:var(--surface);border-right:1px solid var(--border);min-height:0}
@container app (min-width:1024px){.side{display:flex}}
.brand{display:flex;align-items:center;gap:10px;padding:16px}
.logo{width:36px;height:36px;border-radius:var(--r-control);background:var(--accent);color:var(--on-accent);display:grid;place-items:center;font-family:var(--font-h);font-weight:700;font-size:14px}
.brand b{font-family:var(--font-h);font-size:14px;display:block}.brand small{color:var(--ink-faint);font-size:12px}
.nav{flex:1;overflow-y:auto;padding:4px 10px;display:flex;flex-direction:column;gap:2px}
.it{position:relative;display:flex;align-items:center;gap:10px;min-height:44px;padding:0 12px;border:0;border-radius:var(--r-control);background:transparent;color:var(--ink-soft);font-weight:500;font-size:13.5px;text-align:left;width:100%}
.it[aria-current=page]{background:var(--accent-soft);color:var(--accent);font-weight:700}
.it[aria-current=page]::before{content:"";position:absolute;left:0;top:8px;bottom:8px;width:3px;border-radius:0 3px 3px 0;background:var(--accent)}
.col{flex:1;min-width:0;display:flex;flex-direction:column;min-height:0}
.hd{flex:none;background:var(--surface);border-bottom:1px solid var(--border);padding-inline:16px;height:56px;display:flex;align-items:center;justify-content:space-between;gap:10px}
.hd .pt{font-family:var(--font-h);font-weight:700;font-size:15px}
.ib{width:44px;height:44px;border:1px solid var(--border);background:var(--surface);border-radius:var(--r-control);display:grid;place-items:center}
@container app (min-width:1024px){.burger{display:none}}
main{flex:1;min-height:0;overflow-y:auto;padding:20px 16px}
@container app (min-width:640px){main{padding:24px 32px}}
.page{max-width:1000px;margin:0 auto;display:flex;flex-direction:column;gap:16px}
.ph{display:flex;flex-wrap:wrap;gap:12px;align-items:center;justify-content:space-between}
.ph h1{font-size:22px}.sub{color:var(--ink-soft);margin:2px 0 0}
.row-h{display:flex;flex-wrap:wrap;gap:8px;align-items:center}

.pill{display:inline-flex;align-items:center;border-radius:999px;padding:2px 10px;font-size:12px;font-weight:600;white-space:nowrap}
.p-w{background:var(--warning-bg);color:var(--warning-ink)}.p-s{background:var(--success-bg);color:var(--success-ink)}.p-d{background:var(--danger-bg);color:var(--danger-ink)}.p-n{background:var(--neutral-bg);color:var(--neutral-ink)}.p-a{background:var(--accent-soft);color:var(--accent)}
.btn{display:inline-flex;align-items:center;justify-content:center;gap:8px;min-height:44px;padding:0 16px;border-radius:var(--r-control);border:1px solid var(--border);background:var(--surface);font-weight:600;font-size:13.5px;color:var(--ink)}
.btn:hover{background:var(--row-hover)}
.btn.pri{background:var(--accent);border-color:var(--accent);color:var(--on-accent)}.btn.pri:hover{filter:brightness(.93)}
.btn.dan{background:var(--danger);border-color:var(--danger);color:var(--on-accent)}
.btn.txt{border-color:transparent;background:none;color:var(--accent);padding:0 8px}
.btn:disabled{opacity:.45;cursor:not-allowed}
.sel{display:flex;align-items:center;justify-content:space-between;gap:8px;min-height:44px;padding:0 12px;border:1px solid var(--border);border-radius:var(--r-control);background:var(--surface);font-weight:500;min-width:0}
.sel span{overflow:hidden;text-overflow:ellipsis;white-space:nowrap}
.tabs{display:flex;gap:4px;padding:4px;border:1px solid var(--border);border-radius:var(--r-control);background:var(--surface);overflow-x:auto;width:max-content;max-width:100%}
.tabs button{border:0;background:none;border-radius:6px;min-height:44px;padding:0 14px;font-weight:600;font-size:13px;color:var(--ink-soft);white-space:nowrap}
.tabs button[aria-selected=true]{background:var(--accent);color:var(--on-accent)}
.card{background:var(--surface);border:1px solid var(--border);border-radius:var(--r-card);padding:16px 18px;display:flex;flex-direction:column;gap:10px;min-width:0}
.card .t{display:flex;flex-wrap:wrap;gap:8px 12px;align-items:center;justify-content:space-between}
.card h2{font-size:16px}
.card p{margin:0;color:var(--ink-soft);max-width:62ch}
.acts{display:flex;flex-direction:column;gap:8px}
@container app (min-width:560px){.acts{flex-direction:row;flex-wrap:wrap}}
.code{display:flex;flex-wrap:wrap;align-items:center;gap:8px}
.code code{font-family:ui-monospace,Menlo,monospace;font-size:13.5px;letter-spacing:.04em;background:var(--neutral-bg);color:var(--ink);padding:6px 10px;border-radius:var(--r-sm);word-break:break-all}
.meta{display:grid;grid-template-columns:repeat(auto-fit,minmax(150px,1fr));gap:8px 16px}
.meta small{display:block;color:var(--ink-faint);font-size:12px}.meta b{font-weight:600}
.hist{list-style:none;margin:0;padding:0;display:flex;flex-direction:column;gap:2px}
.hist li{display:flex;flex-wrap:wrap;justify-content:space-between;gap:4px 12px;padding:10px 12px;border-radius:var(--r-card);color:var(--ink-soft)}
.hist li:hover{background:var(--row-hover)}
.foot{color:var(--ink-faint);font-size:12.5px;margin:0}
.note{border:1px dashed var(--border);border-radius:var(--r-card);padding:12px 16px;color:var(--ink-soft);font-size:13px}
.note b{color:var(--ink)}
.cmp{display:grid;grid-template-columns:repeat(auto-fit,minmax(min(100%,300px),1fr));gap:16px}
.doc{border:1px solid var(--border);border-radius:var(--r-sm);background:var(--surface);padding:16px;display:flex;flex-direction:column;gap:10px;aspect-ratio:1.414/1;min-height:200px;font-size:12.5px}
.doc h3{font-size:12px;letter-spacing:.08em;text-align:center}
.doc .qr{width:56px;height:56px;border-radius:4px;background:repeating-conic-gradient(var(--ink) 0 25%,var(--surface) 0 50%) 0 0/14px 14px}
.doc .fl{display:flex;justify-content:space-between;align-items:flex-end;gap:10px;margin-top:auto;color:var(--ink-soft)}
.stats{display:grid;grid-template-columns:repeat(auto-fit,minmax(150px,1fr));gap:12px}
.stat{background:var(--surface);border:1px solid var(--border);border-radius:var(--r-card);padding:14px 16px}
.stat small{display:block;text-transform:uppercase;letter-spacing:.05em;color:var(--ink-faint);font-weight:600;font-size:11.5px}.stat b{font-family:var(--font-h);font-size:24px}

.tbl{background:var(--surface);border:1px solid var(--border);border-radius:var(--r-card)}
.tr.th{border-radius:var(--r-card) var(--r-card) 0 0}
.tr:last-child{border-radius:0 0 var(--r-card) var(--r-card)}
.tr{display:grid;grid-template-columns:1.4fr 1.8fr 1fr 1.2fr auto;gap:12px;align-items:center;padding:10px 16px;border-top:1px solid var(--border);min-height:56px}
.tr.th{background:var(--table-head);border-top:0;min-height:44px;font-size:12px;text-transform:uppercase;letter-spacing:.05em;color:var(--ink-soft);font-weight:700}
.tr:not(.th):hover{background:var(--row-hover)}
.tr .lb{display:none}
.tr b{font-weight:600}.tr small{color:var(--ink-faint);font-size:12px;display:block}
.ex{grid-column:1/-1;background:var(--neutral-bg);border-radius:var(--r-sm);padding:10px 12px;color:var(--ink-soft);font-size:13px}
@container app (max-width:700px){
.tr{grid-template-columns:1fr auto;gap:6px 12px;padding:12px 16px}
.tr.th{display:none}
.tr .lb{display:inline;color:var(--ink-faint);font-size:12px;margin-right:6px}
.tr>*:nth-child(2),.tr>*:nth-child(3),.tr>*:nth-child(4){grid-column:1/-1}
.tr .ra{grid-column:1/-1;display:flex;flex-direction:column;gap:8px}
}
.ra{display:flex;gap:6px;justify-content:flex-end;flex-wrap:wrap}
.menu{position:relative}
.mpop{position:absolute;right:0;top:48px;z-index:20;width:16rem;background:var(--dialog-bg);border:1px solid var(--border);border-radius:var(--r-card);box-shadow:var(--sh-overlay);padding:6px;display:flex;flex-direction:column}
.mpop button{border:0;background:none;text-align:left;min-height:44px;padding:0 12px;border-radius:var(--r-control);font-weight:500}
.mpop button:hover{background:var(--row-hover)}.mpop .bad{color:var(--danger-ink)}

.pub{display:flex;flex-direction:column;align-items:center;gap:16px;padding:8px 0}
.pubcard{width:100%;max-width:560px;border:1px solid var(--border);background:var(--surface);border-radius:var(--r-card);overflow:hidden}
.verd{display:flex;align-items:center;gap:14px;padding:18px 20px}
.verd .ci{width:56px;height:56px;border-radius:50%;background:var(--dialog-bg);display:grid;place-items:center;flex:none}
.verd .ci svg{width:30px;height:30px;stroke-width:2.2}
.verd h1{font-size:22px}.verd p{margin:2px 0 0}
.v-s{background:var(--success-bg);color:var(--success-ink)}.v-w{background:var(--warning-bg);color:var(--warning-ink)}.v-d{background:var(--danger-bg);color:var(--danger-ink)}.v-n{background:var(--neutral-bg);color:var(--neutral-ink)}
.dl{margin:0;padding:6px 20px 14px}
.dl div{display:flex;justify-content:space-between;gap:12px;padding:10px 0;border-top:1px solid var(--border)}
.dl div:first-child{border-top:0}.dl dt{color:var(--ink-faint)}.dl dd{margin:0;font-weight:600;text-align:right}

.scrim{position:absolute;inset:0;z-index:50;background:var(--overlay-bg);display:grid;place-items:center;padding:16px}
.dlg{width:100%;max-width:30rem;background:var(--dialog-bg);border:1px solid var(--border);border-radius:var(--r-dialog);box-shadow:var(--sh-overlay);padding:20px;display:flex;flex-direction:column;gap:12px}
.dlg h2{font-size:17px}.dlg p{margin:0;color:var(--ink-soft)}
.dlg textarea{width:100%;min-height:88px;border:1px solid var(--border);border-radius:var(--r-control);background:var(--surface);color:var(--ink);font:inherit;padding:10px 12px;resize:vertical}
.dlg .cnt{font-size:12px;color:var(--ink-faint);text-align:right}
.dlg .bar{display:flex;flex-wrap:wrap;gap:8px;justify-content:flex-end}
@container app (max-width:520px){.dlg .bar{flex-direction:column-reverse}.dlg .bar .btn{width:100%}}
.toast{position:absolute;left:50%;bottom:20px;transform:translateX(-50%);z-index:60;background:var(--ink);color:var(--bg1);padding:12px 18px;border-radius:var(--r-control);font-weight:600;max-width:calc(100% - 32px)}
.drawer{position:absolute;z-index:41;top:0;bottom:0;left:0;width:17rem;max-width:80%;background:var(--surface);border-right:1px solid var(--border);box-shadow:var(--sh-overlay);display:flex;flex-direction:column}
.ibtn{position:absolute;inset:0;z-index:40;background:var(--overlay-bg);border:0}
@media (prefers-reduced-motion:reduce){*{animation:none!important;transition:none!important}}
</style>

<div class="tools" role="group" aria-label="Herramientas de revisión">
  <b>Revisión</b>
  <div class="tg" id="tv" role="group" aria-label="Vista"></div>
  <div class="tg" id="tt" role="group" aria-label="Tema"><button type="button" data-t="light">Claro</button><button type="button" data-t="dark">Oscuro</button></div>
  <div class="tg" id="tw" role="group" aria-label="Ancho"><button type="button" data-w="100%">Escritorio</button><button type="button" data-w="390px">Móvil 390</button></div>
  <div class="tg" id="ts" role="group" aria-label="Estado"></div>
</div>
<div class="frame" id="frame"></div>

<script>
const P={
home:'M3 11l9-8 9 8M5 9.5V20h5v-6h4v6h5V9.5',book:'M4 5a2 2 0 0 1 2-2h13v16H6a2 2 0 0 0-2 2zM4 21V5M9 7h6',
cal:'M4 6h16v14H4zM4 10h16M8 3v4M16 3v4',rec:'M6 3h12v18l-3-2-3 2-3-2-3 2zM9 8h6M9 12h6',doc:'M6 3h9l4 4v14H6zM14 3v5h5M9 13h6M9 17h6',
users:'M9 11a3 3 0 1 0 0-6 3 3 0 0 0 0 6M3 20c0-3.5 3-5.5 6-5.5s6 2 6 5.5',chk:'M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18M8 12l3 3 5-6',
menu:'M4 7h16M4 12h16M4 17h16',x:'M6 6l12 12M18 6L6 18',chev:'M6 9l6 6 6-6',more:'M5 12h.01M12 12h.01M19 12h.01',
dl:'M12 4v11M7 11l5 5 5-5M5 20h14',cp:'M9 9h11v11H9zM5 15V4h11',ok:'M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18M8 12l3 3 5-6',
clock:'M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18M12 7v5l3 2',ban:'M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18M5.6 5.6l12.8 12.8',q:'M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18M9.5 9.5a2.5 2.5 0 1 1 3.5 2.3c-.7.4-1 .9-1 1.7M12 17h.01'};
const ic=n=>`<svg class="i" viewBox="0 0 24 24" aria-hidden="true"><path d="${P[n]}"/></svg>`;
const MENUS={alumno:[['Inicio','home'],['Mis carreras','book'],['Mis cursos','book'],['Pagos','rec'],['Calendario','cal']],
 administrativo:[['Inicio','home'],['Alumnos','users'],['Gestión académica','book'],['Facturación','rec'],['Constancias','doc']],
 director:[['Inicio','home'],['Aprobaciones','chk'],['Alumnos','users'],['Gestión académica','book'],['Constancias','doc'],['Facturación','rec']]};
const VIEWS=[['antes','Alumno · antes'],['despues','Alumno · después'],['vieja','Constancia vieja y nueva'],['publica','Verificación pública'],['pedidos','Staff · Pedidos'],['emitidas','Staff · Emitidas']];
const STATES=[['disponible','Disponible'],['revision','En revisión'],['vigente','Vigente'],['vencida','Vencida'],['asistencia','Sin asistencia'],['pagos','Pagos pendientes'],['rechazada','Rechazada']];
const PUBS=[['vigente','Vigente'],['vencida','Vencida'],['revocada','Revocada'],['noexiste','No encontrada']];
const CODE='7KQ2 M9XD 4TFH 8B3N VC6R 5WJE 2P';
const CARRERA='Tecnicatura Superior en Administración de Empresas';
const S={view:'despues',st:'disponible',pub:'vigente',role:'administrativo',tab:'ped',w:'100%',dlg:null,menu:null,exp:null,toast:'',drawer:false,ev:''};
const $=s=>document.querySelector(s);
const pill=(t,c)=>`<span class="pill p-${c}">${t}</span>`;

function shell(role,title,body){
 const items=MENUS[role].map(([l,i])=>`<button class="it" type="button" ${((role!=='alumno'&&l==='Constancias')||(role==='alumno'&&l==='Mis carreras'))?'aria-current="page"':''}>${ic(i)}<span>${l}</span></button>`).join('');
 const who={alumno:'Valentina Suárez',administrativo:'Ana Ríos',director:'Agustina Bermejo'}[role];
 const side=`<div class="brand"><div class="logo">IB</div><div><b>Instituto Bermejo</b><small>${role[0].toUpperCase()+role.slice(1)}</small></div></div><nav class="nav" aria-label="Menú">${items}</nav>`;
 return `<div class="shell"><aside class="side">${side}</aside><div class="col"><header class="hd"><div class="row-h"><button class="ib burger" type="button" data-act="drawer" aria-label="Abrir menú">${ic('menu')}</button><span class="pt">${title}</span></div><span style="color:var(--ink-faint);font-size:13px">${who}</span></header><main><div class="page">${body}</div></main></div></div>${S.drawer?`<button class="ibtn" data-act="drawer" aria-label="Cerrar menú"></button><div class="drawer">${side}</div>`:''}`;
}
const tabsBar=(sel,withC)=>`<div class="tabs" role="tablist">${['Materias','Notas','Mesas de examen','Asistencia','Plan de estudio','Egreso'].concat(withC?['Constancias']:[]).map(t=>`<button role="tab" aria-selected="${t===sel}">${t}</button>`).join('')}</div>`;
const statsRow=`<div class="stats"><div class="stat"><small>Materias aprobadas</small><b>9</b></div><div class="stat"><small>Créditos acumulados</small><b>112</b></div><div class="stat"><small>Avance del plan</small><b>46%</b></div></div>`;

function viewAntes(){
 const h=`<div class="ph"><div><div class="row-h"><h1>Mis carreras</h1>${pill('Inscripción activa','s')}</div><p class="sub">Progreso del plan de estudios</p></div>
 <div class="row-h"><button class="btn" type="button">Constancia de alumno regular</button><button class="btn" type="button">Constancia de materias aprobadas</button><div class="sel"><span>${CARRERA}</span>${ic('chev')}</div></div></div>`;
 return shell('alumno','Mis carreras',`<div class="note"><b>Antes.</b> Dos botones siempre visibles, sin saber si corresponde. Un clic baja un PDF sin código ni vencimiento. Si no corresponde, el motivo llega como aviso emergente.</div>${h}${tabsBar('Materias',false)}${statsRow}`);
}
function stateCard(){
 const st=S.st;const q=`<div class="acts"><button class="btn pri" type="button" data-act="request">Pedir constancia</button></div>`;
 const M={
 disponible:{p:pill('Disponible','a'),t:'Podés pedirla ahora. Vale 30 días y se verifica con un código.',a:q},
 revision:{p:pill('En revisión','w'),t:'Pedida el 13/11/2026. Administración tiene que confirmarla. Cuando esté lista te llega un aviso.',a:`<div class="acts"><button class="btn txt" type="button" data-act="cancelreq">Cancelar pedido</button></div>`},
 vigente:{p:pill('Vigente','s'),t:'',a:`<div class="acts"><button class="btn pri" type="button" data-act="toast" data-m="PDF descargado">${ic('dl')}Descargar PDF</button><button class="btn" type="button" data-act="toast" data-m="Enlace copiado">${ic('cp')}Copiar enlace de verificación</button></div>`,extra:true},
 vencida:{p:pill('Venció el 31/10/2026','n'),t:'Ya no acredita que seas alumna regular. Pedí una nueva: la anterior queda en el historial.',a:q},
 asistencia:{p:pill('No disponible','n'),t:'Estás libre en todas tus materias por inasistencias, así que no figurás como alumna regular.',a:`<div class="acts"><button class="btn" type="button">Ver mi asistencia</button></div>`},
 pagos:{p:pill('No disponible','n'),t:'Tenés pagos pendientes. Cuando estés al día podés volver a pedirla.',a:`<div class="acts"><button class="btn" type="button">Ver mis pagos</button></div>`},
 rechazada:{p:pill('No disponible','n'),t:'Administración no pudo confirmar tu pedido del 13/11/2026: «Falta regularizar la cuota de octubre». Cuando lo resuelvas podés pedirla de nuevo.',a:q}}[st];
 const extra=M.extra?`<div class="code"><span style="color:var(--ink-faint)">Código</span><code>${CODE}</code><button class="btn txt" type="button" data-act="toast" data-m="Código copiado" aria-label="Copiar código">${ic('cp')}Copiar</button></div>
 <div class="meta"><div><small>Emitida</small><b>04/11/2026</b></div><div><small>Vence</small><b>04/12/2026</b></div><div><small>Carrera</small><b>${CARRERA}</b></div></div>`:'';
 const hist=(st!=='disponible')?`<div class="card"><h2>Historial</h2><ul class="hist"><li><span>Emitida el 02/09/2026</span><span>Venció el 02/10/2026 · sin descarga</span></li>${st==='vigente'?'<li><span>Emitida el 01/10/2026</span><span>Venció el 31/10/2026 · sin descarga</span></li>':''}</ul></div>`:'';
 const oldLine=(st!=='disponible')?`<p class="foot">Las constancias descargadas antes del 20/11/2026 no tienen código de verificación.</p>`:'';
 return `<div class="card"><div class="t"><h2>Alumno regular</h2>${M.p}</div>${extra}${M.t?`<p>${M.t}</p>`:''}${M.a}</div>
 <div class="card"><div class="t"><h2>Materias aprobadas</h2>${pill('Sin código de verificación','n')}</div><div class="acts"><button class="btn" type="button" data-act="toast" data-m="PDF descargado">${ic('dl')}Descargar</button></div></div>${hist}${oldLine}`;
}
function viewDespues(){
 const h=`<div class="ph"><div><div class="row-h"><h1>Mis carreras</h1>${pill('Inscripción activa','s')}</div><p class="sub">Progreso del plan de estudios</p></div><div class="sel" style="max-width:100%"><span>${CARRERA}</span>${ic('chev')}</div></div>`;
 return shell('alumno','Mis carreras',`${h}${tabsBar('Constancias',true)}${stateCard()}<div class="note"><b>Después.</b> La cabecera queda limpia. El estado se ve antes de pedir, con motivo en lenguaje llano y sin importes. En Móvil 390 la pestaña Constancias queda a la derecha del selector deslizable.</div>`);
}
function viewVieja(){
 return shell('alumno','Constancia vieja y nueva',`<div class="ph"><div><h1>Qué pasa con lo ya descargado</h1><p class="sub">Los PDF viejos no se tocan.</p></div></div>
 <div class="cmp"><div><p style="margin:0 0 8px">${pill('Vieja · se retira','n')}</p><div class="doc"><h3>CONSTANCIA DE ALUMNO REGULAR</h3><div>Se deja constancia de que Valentina Suárez (DNI 38.412.907) es alumno/a regular de la carrera ${CARRERA}.</div><div class="fl"><span>Fecha de emisión: 14/10/2026</span><span style="color:var(--ink-faint)">Sin código · sin vencimiento</span></div></div></div>
 <div><p style="margin:0 0 8px">${pill('Nueva · queda','s')}</p><div class="doc"><h3>CONSTANCIA DE ALUMNO REGULAR</h3><div>Se certifica que Valentina Suárez, DNI 38.412.907, es alumno/a regular de ${CARRERA}. Válido hasta 04/12/2026.</div><div class="fl"><span>Código ${CODE}</span><div class="qr" aria-label="Código QR"></div></div></div></div></div>
 <div class="card"><h2>Decisión propuesta</h2><p>La constancia vieja nunca tuvo código, así que antes no se podía verificar y después tampoco. No se invalida ni se avisa a los alumnos: sigue siendo el papel que fue. Para algo verificable se pide la nueva. Los registros de emisión viejos se conservan como auditoría.</p></div>`);
}
const PV={
 vigente:{c:'v-s',i:'ok',t:'Válido',m:'Documento auténtico y vigente.',rows:[['Documento','DNI ***.412.907'],['Carrera',CARRERA],['Emitida','04/11/2026'],['Vigente hasta','04/12/2026']]},
 vencida:{c:'v-w',i:'clock',t:'Vencido',m:'Venció el 31/10/2026. Ya no acredita la condición de alumno regular.',rows:[['Documento','DNI ***.412.907'],['Carrera',CARRERA],['Emitida','01/10/2026'],['Venció','31/10/2026']]},
 revocada:{c:'v-d',i:'ban',t:'Revocado',m:'El instituto lo anuló. Ya no acredita la condición de alumno regular.',rows:[['Documento','DNI ***.412.907'],['Carrera',CARRERA],['Emitida','04/11/2026'],['Revocado el','10/11/2026']]},
 noexiste:{c:'v-n',i:'q',t:'No encontramos ese código',m:'Revisá que esté bien escrito. Los PDF anteriores al 20/11/2026 no tienen código.',rows:[]}};
function viewPublica(){
 const v=PV[S.pub];
 const body=`<div class="pub"><div class="brand" style="padding:0"><div class="logo">IB</div><div><b>Instituto Bermejo</b><small>Verificación de documentos</small></div></div>
 <div class="pubcard"><div class="verd ${v.c}"><div class="ci"><svg class="i" viewBox="0 0 24 24" aria-hidden="true"><path d="${P[v.i]}"/></svg></div><div><h1>${v.t}</h1><p>${v.m}</p></div></div>
 ${v.rows.length?`<div style="padding:14px 20px 0"><b style="font-family:var(--font-h)">Constancia de alumno regular</b></div><dl class="dl">${[['Titular','Valentina Suárez']].concat(v.rows).map(([a,b])=>`<div><dt>${a}</dt><dd>${b}</dd></div>`).join('')}</dl>`:''}</div>
 <button class="btn" type="button">Verificar otro código</button><p class="foot">Esta página no cambia con el retiro del flujo viejo. Sin sesión, sin importes ni motivos.</p></div>`;
 return `<div class="shell"><div class="col"><main>${body}</main></div></div>`;
}
const PED=[['Valentina Suárez','Tecnicatura Superior en Administración de Empresas','13/11','Facturación apagada'],['Tomás Herrera','Tecnicatura en Seguridad e Higiene','12/11','Facturación apagada'],['Camila Ortiz','Curso Excel Intermedio','12/11','Facturación apagada'],['Lucas Benítez','Tecnicatura Superior en Administración de Empresas','10/11','Facturación apagada']];
const EMI=[['Valentina Suárez',CARRERA,'04/11','04/12','Vigente','s'],['Martina Gómez','Tecnicatura en Seguridad e Higiene','28/10','27/11','Vigente','s'],['Joaquín Peralta','Curso Excel Intermedio','01/10','31/10','Vencida','n'],['Sofía Acosta',CARRERA,'22/09','22/10','Revocada','d']];
function staffHead(){
 return `<div class="ph"><div><h1>Constancias</h1><p class="sub">Alumno regular</p></div></div><div class="tabs" role="tablist"><button role="tab" data-act="tab" data-v="ped" aria-selected="${S.tab==='ped'}">Pedidos · 4</button><button role="tab" data-act="tab" data-v="emi" aria-selected="${S.tab==='emi'}">Emitidas</button></div>`;
}
function viewPedidos(){
 const rows=PED.map((r,i)=>`<div class="tr"><div><b>${r[0]}</b></div><div><span class="lb">Carrera o curso</span>${r[1]}</div><div><span class="lb">Pedida</span>${r[2]}</div><div><span class="lb">Pendiente</span>Confirmar pagos</div>
 <div class="ra menu"><button class="btn pri" type="button" data-act="dlg" data-k="emit" data-i="${i}">Confirmar y emitir</button><button class="ib" type="button" data-act="menu" data-i="p${i}" aria-label="Más acciones de ${r[0]}" aria-haspopup="menu">${ic('more')}</button>${S.menu==='p'+i?`<div class="mpop" role="menu"><button role="menuitem" data-act="exp" data-i="${i}">Ver resumen</button><button role="menuitem" class="bad" data-act="dlg" data-k="rej" data-i="${i}">Rechazar</button></div>`:''}</div>
 ${S.exp===i?`<div class="ex" id="ex${i}">Asistencia: regular en 3 de 4 materias. Pagos: sin verificar, la facturación está apagada.</div>`:''}</div>`).join('');
 return `${staffHead()}<div class="tbl"><div class="tr th"><div>Alumno</div><div>Carrera o curso</div><div>Pedida</div><div>Pendiente</div><div></div></div>${rows}</div><p class="foot">Solo aparecen alumnos que ya cumplen la asistencia. Con facturación activa se emiten solas y no pasan por acá.</p>`;
}
function viewEmitidas(){
 const rows=EMI.map((r,i)=>`<div class="tr"><div><b>${r[0]}</b></div><div><span class="lb">Carrera o curso</span>${r[1]}</div><div><span class="lb">Emitida</span>${r[2]} · vence ${r[3]}</div><div>${pill(r[4],r[5])}</div>
 <div class="ra menu"><button class="ib" type="button" data-act="menu" data-i="e${i}" aria-label="Acciones de ${r[0]}" aria-haspopup="menu">${ic('more')}</button>${S.menu==='e'+i?`<div class="mpop" role="menu"><button role="menuitem" data-act="toast" data-m="PDF descargado">Descargar PDF</button><button role="menuitem" data-act="toast" data-m="Enlace copiado">Copiar enlace de verificación</button>${S.role==='director'&&r[4]==='Vigente'?`<button role="menuitem" class="bad" data-act="dlg" data-k="rev" data-i="${i}">Revocar</button>`:''}</div>`:''}</div></div>`).join('');
 return `${staffHead()}<div class="tbl"><div class="tr th"><div>Alumno</div><div>Carrera o curso</div><div>Emitida</div><div>Estado</div><div></div></div>${rows}</div><p class="foot">${S.role==='director'?'Como Director podés revocar una constancia vigente.':'Revocar es solo del Director. Cambiá el rol para verlo.'}</p>`;
}
function dialog(){
 const d=S.dlg;if(!d)return'';const p=PED[d.i]||EMI[d.i];const n=p[0];
 let h='';
 if(d.k==='emit'){h=`<h2 id="dt">Confirmar y emitir</h2><p>Confirmás que ${n} está al día con sus pagos. Queda registrado a tu nombre.</p><label for="ev" style="font-weight:600">Nota (opcional)</label><textarea id="ev" maxlength="500" placeholder="Por ejemplo: comprobante de pago de octubre revisado">${S.ev}</textarea><div class="cnt">${S.ev.trim().length}/500</div><div class="bar"><button class="btn" type="button" data-act="close">Cancelar</button><button class="btn pri" type="button" data-act="ok-emit">Confirmar y emitir</button></div>`;}
 if(d.k==='rej'){const ok=S.ev.trim().length>=10;h=`<h2 id="dt">Rechazar pedido</h2><p>${n} verá este motivo en su pantalla.</p><label for="ev" style="font-weight:600">Motivo</label><textarea id="ev" maxlength="500" placeholder="Por ejemplo: falta regularizar la cuota de octubre">${S.ev}</textarea><div class="cnt">${S.ev.trim().length}/500 · mínimo 10</div><div class="bar"><button class="btn" type="button" data-act="close">Cancelar</button><button class="btn dan" type="button" data-act="ok-rej" ${ok?'':'disabled'}>Rechazar pedido</button></div>`;}
 if(d.k==='rev'){const ok=S.ev.trim().length>=10;h=`<h2 id="dt">Revocar constancia</h2><p>La constancia de ${n} pasa a Revocada y su código deja de verificar. No se puede deshacer.</p><label for="ev" style="font-weight:600">Motivo</label><textarea id="ev" maxlength="500">${S.ev}</textarea><div class="cnt">${S.ev.trim().length}/500 · mínimo 10</div><div class="bar"><button class="btn" type="button" data-act="close">Cancelar</button><button class="btn dan" type="button" data-act="ok-rev" ${ok?'':'disabled'}>Revocar</button></div>`;}
 return `<div class="scrim" data-act="scrim"><div class="dlg" role="dialog" aria-modal="true" aria-labelledby="dt">${h}</div></div>`;
}
function render(){
 const v=S.view;
 let html={antes:viewAntes,despues:viewDespues,vieja:viewVieja,publica:viewPublica,pedidos:()=>shell(S.role,'Constancias',S.tab==='ped'?viewPedidos():viewEmitidas()),emitidas:null}[v==='emitidas'?'pedidos':v]();
 $('#frame').innerHTML=html+dialog()+(S.toast?`<div class="toast" role="status">${S.toast}</div>`:'');
 $('#frame').style.setProperty('--w',S.w);
 $('#tv').innerHTML=VIEWS.map(([k,l])=>`<button type="button" data-view="${k}" aria-pressed="${k===v}">${l}</button>`).join('');
 const sbar=$('#ts');
 if(v==='despues')sbar.innerHTML='<span>Estado</span>'+STATES.map(([k,l])=>`<button type="button" data-st="${k}" aria-pressed="${k===S.st}">${l}</button>`).join('');
 else if(v==='publica')sbar.innerHTML='<span>Resultado</span>'+PUBS.map(([k,l])=>`<button type="button" data-pub="${k}" aria-pressed="${k===S.pub}">${l}</button>`).join('');
 else if(v==='pedidos'||v==='emitidas')sbar.innerHTML='<span>Rol</span>'+['administrativo','director'].map(r=>`<button type="button" data-role="${r}" aria-pressed="${r===S.role}">${r[0].toUpperCase()+r.slice(1)}</button>`).join('');
 else sbar.innerHTML='';
 document.querySelectorAll('#tw button').forEach(b=>b.setAttribute('aria-pressed',b.dataset.w===S.w));
 const th=document.documentElement.dataset.theme||(matchMedia('(prefers-color-scheme:dark)').matches?'dark':'light');
 document.querySelectorAll('#tt button').forEach(b=>b.setAttribute('aria-pressed',b.dataset.t===th));
}
function say(m){S.toast=m;render();clearTimeout(say.t);say.t=setTimeout(()=>{S.toast='';render()},2200)}
document.addEventListener('click',e=>{
 const g=e.target.closest('[data-view],[data-st],[data-pub],[data-role],[data-t],[data-w],[data-act]');if(!g)return;
 const d=g.dataset;
 if(d.view){S.view=d.view==='emitidas'?'pedidos':d.view;if(d.view==='emitidas')S.tab='emi';if(d.view==='pedidos')S.tab='ped';S.dlg=null;S.menu=null;S.drawer=false}
 else if(d.st)S.st=d.st;else if(d.pub)S.pub=d.pub;else if(d.role)S.role=d.role;
 else if(d.t){document.documentElement.dataset.theme=d.t}
 else if(d.w)S.w=d.w;
 else if(d.act){const a=d.act;
  if(a==='scrim'){if(e.target!==g)return;S.dlg=null;S.ev=''}
  else if(a==='close'){S.dlg=null;S.ev=''}
  else if(a==='drawer')S.drawer=!S.drawer;
  else if(a==='tab'){S.tab=d.v;S.menu=null}
  else if(a==='exp'){S.exp=S.exp===+d.i?null:+d.i;S.menu=null}
  else if(a==='menu')S.menu=S.menu===d.i?null:d.i;
  else if(a==='dlg'){S.dlg={k:d.k,i:+d.i};S.ev='';S.menu=null}
  else if(a==='ok-emit'){S.dlg=null;S.ev='';return say('Constancia emitida. Avisamos a la alumna.')}
  else if(a==='ok-rej'){S.dlg=null;S.ev='';return say('Pedido rechazado. La alumna verá el motivo.')}
  else if(a==='ok-rev'){S.dlg=null;S.ev='';return say('Constancia revocada.')}
  else if(a==='request'){S.st='revision';return say('Pedido enviado. Te avisamos cuando esté lista.')}
  else if(a==='cancelreq'){S.st='disponible';return say('Pedido cancelado.')}
  else if(a==='toast'){S.menu=null;return say(d.m)}
 }
 render();
});
document.addEventListener('input',e=>{if(e.target.id==='ev'){S.ev=e.target.value;const pos=e.target.selectionStart;render();const t=$('#ev');if(t){t.focus();t.setSelectionRange(pos,pos)}}});
render();
</script>

```
