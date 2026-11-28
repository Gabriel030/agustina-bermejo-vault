---
proyecto: agustina-bermejo-app
tipo: spec
epica: E25
fecha: 2026-11-28
estado: propuesta para aprobar por Gabriel; solo lectura del repo (develop al 28-nov) y de GitHub
relacionado: "[[Épica 25 - Mejoras (rendimiento, robustez, experiencia, producto y PWA)]], [[Brecha y rebanadas (28-nov)]] de E26 y E27, [[Rebanadas propuestas (28-nov)]] de E36"
---

# Épica 25: brecha y rebanadas (28-nov)

## 1. Resumen

El Tablero dice 11/20, y ese número subestima lo hecho. Los 19 subpaquetes de la nota de la épica (A0 a A5, B1 a B5, C1 a C3, D1 y D2, E1 a E3) se verificaron contra `origin/develop` y contra los Issues #1078 (E25-A), #1608 (E25-B, cierre) y #1603 (diferidos).

| Estado | Subpaquetes | Cuenta |
|---|---|---|
| Hecho (incluye lo cerrado por decisión de Gabriel) | A0, A1, A2 (descartado por medición), A3 (decisión: no se hacen), A4, B1, B2, B5, C1 (cubierto por E27 y E36-A), C3 (cubierto por E26/E27/E28 y ahora E36), E1, E2 (salvo push), E3 | 13 |
| Parcial | A5, B3, B4 | 3 |
| Diferido por decisión del 26-nov (backlog en #1603) | C2, D1, D2 | 3 |

Estimación real: **≈ 76 % hecho** (13 + 3 medios sobre 19), **16 % diferido por decisión** y **≈ 8 % pendiente de verdad** (B4 y la corrida real de A5). Además quedan fuera de los 19, por decisión, el push de la PWA (PKG-06 y PKG-07 de la spec 25-B) y el bloqueo con passkey del cache offline (fase C4). El total del tablero debería ser 19 (los de la nota), no 20.

Lo que absorbe E36: **C1 y C3** (auditoría heurística y plan de mejoras de experiencia) y el remanente de accesibilidad transversal (targets de 44 px y foco: E36-C y E36-D). Ninguna rebanada de abajo duplica a E36.

## 2. Paquetes

| Paquete | Estado | Evidencia o qué falta |
|---|---|---|
| A0 Medición base | HECHO | `perf/budget.json`, `perf/check_budget.py`, `application-perf.properties`; corre en `.github/workflows/ci.yml` (job `frontend-screen-budget`, línea ~613 y siguientes); #568, #1633 (p50, p99 y pool). Los topes de p99 y de pool son provisorios (#1633, sin corrida real). |
| A1 Consultas e índices | HECHO | V360 (#1186), V390 con 43 índices FK y `ForeignKeyIndexCoverageTest` (#1262); N+1 por E33. P2 (`/students` paginado) y P7 (`SchedulerLockCoverageTest`) hechos según el comentario del 27-nov en #1078. |
| A2 Caché | HECHO (descartado) | Sin Caffeine ni `@Cacheable` en `backend/src/main`; P6 condicional sin medición que lo justifique (ADR 0008 y #1624). |
| A3 Vistas materializadas | HECHO (decisión) | `docs/adr/0008-vistas-materializadas.md`, #1624; decisión de Gabriel del 26-nov: no se hacen, se reabre si una medición lo pide. |
| A4 Front: bundle y Web Vitals | HECHO en lo medible | `routes/lazyPage.jsx`, `manualChunks`, fuentes autoalojadas; Lighthouse móvil y PWA con presupuesto (#1620, `frontend/lighthouserc.json`); presupuestos de red por pantalla (E31). No hay virtualización de grillas (no hay `react-virtual` ni `react-window` en `frontend/package.json`): no se abre rebanada sin que un presupuesto la pida. |
| A5 Pruebas de carga | PARCIAL | `load/q15a.js`, `load/read-hotspots.js`, seeds (#1357, #1374). Falta la corrida real contra un entorno con Docker y Postgres de perf, que depende de Gabriel. |
| B1 Inventario de concurrencia | HECHO | Nota 25.B1 del vault. |
| B2 Restricciones como segunda red | HECHO | EXCLUDE de aulas e instructores (#1389, #1406, #1539), únicos parciales (#1549), CHECK y FK (#1550, #1551, #1588). |
| B3 Idempotencia | PARCIAL | 17 archivos aceptan `Idempotency-Key` sobre 285 `@PostMapping` (S0 de #1608). Decisión del S0: no se abre rebanada de header sin pedido. |
| B4 Tests de concurrencia | PARCIAL | 38 `*Concurrency*` en `backend/src/test`. Faltan 10 operaciones críticas sin IT de dos hilos (lista en S0 de #1608). La rebanada S4 (4 de las 10) se acordó y **no se lanzó**: no existe ningún IT de webhook de Mercado Pago, pago anual adelantado, cierre de comisión ni solicitud de egreso. |
| B5 Casos borde de dominio | HECHO | 6 tests con `Clock` fijo (#1622). |
| C1 Auditoría heurística | ABSORBIDO POR E36 (y cubierto por E27) | E27 audita funcionalidad; E36-A audita reglas de diseño y movimiento (`docs/cell/handoffs/2026-11-28/restyling-auditoria-*.md`). |
| C2 Pruebas con 3 a 5 personas por rol | DIFERIDO | Decisión del 26-nov, #1603. Depende de conseguir personas. |
| C3 Plan de mejoras de experiencia | ABSORBIDO POR E36 | Hoy el plan son las rebanadas E36-E a E36-I. |
| D1 y D2 Features para una academia | DIFERIDO | Decisión del 26-nov; las specs del 14-nov y E29 cubren buena parte. |
| E1 Diseño PWA | HECHO | `frontend/pwa.manifest.js`, `frontend/src/sw.js`, `frontend/pwa.precache.js`. |
| E2 Implementación PWA | HECHO salvo push | Instalación, actualización sin recarga (#883), cache offline cifrado (`api/offlineCrypto.js`, `api/offlineKeyVault.js`, #817), sello de datos desactualizados. Push (PKG-06 y PKG-07) diferido por claves VAPID y decisión de privacidad. |
| E3 Pruebas PWA | HECHO | `e2e/specs/offline/pwa-offline-matrix.spec.js` (#1225), Lighthouse PWA con mínimo 0,9 (#1620), nightly arreglado (#1701). |
| Extra: PKG-01 Accesibilidad transversal | HECHO | `lang="es"`, `SkipToContent`, guardas de contraste, foco y axe (#1569). |
| Extra: cifrado del cache offline C1 a C3 | HECHO (sin verificar a fondo) | Archivos de cifrado y sello presentes. La fase C4 (bloqueo con passkey o frase) está condicionada al pentest 24.6a. |

## 3. Rebanadas propuestas (lo que falta y no absorbe E36)

Tipos: A = solo backend o tests o proceso, B = cambia una pantalla, C = pantalla nueva. Ninguna de estas es B ni C.

### E25-S4 · B4 acotada: cuatro ITs de dos hilos
- **Tipo:** A. **Tamaño:** M (≤100k). **Dependencias:** ninguna. Es la rebanada S4 que ya figura en #1608.
- **Alcance:** un IT con dos hilos reales y sabotaje verificado para el webhook de Mercado Pago (V189), el pago anual adelantado (V153), el cierre de comisión (V205) y la solicitud de egreso (V21). Solo `backend/src/test/**`; si un test descubre un bug, el fix mínimo con su test. Revisión Opus de negocio si toca plata (regla 23).
- **Criterios:**
  1. Given dos hilos que reciben a la vez el mismo evento de pago del webhook, When ambos terminan, Then queda exactamente un pago registrado y el segundo hilo recibe la respuesta idempotente.
  2. Given dos hilos que cierran la misma comisión, When ambos terminan, Then el acta queda cerrada una sola vez y el segundo hilo falla con el conflicto de dominio (409), sin estado intermedio.
  3. Given dos solicitudes de egreso simultáneas del mismo alumno y la misma carrera, When ambas terminan, Then existe una sola solicitud activa.
  4. Given cada test, When se quita a propósito el lock o el único que protege la operación, Then el test falla (sabotaje descripto en el PR).

### E25-S5 · B4 restante: seis operaciones críticas
- **Tipo:** A. **Tamaño:** L, partir en S5a y S5b (M cada una). **Dependencias:** E25-S4 (reusa su arnés de dos hilos).
- **Alcance:** S5a: aprobar o rechazar solicitud de inscripción a carrera (V22), alta de inscripción a carrera (hoy solo test de migración de un hilo) y aprovisionamiento (V170). S5b: corrida mensual de facturación (V157), tomar asistencia (V19 y V38) y certificados regulares y excepciones (V271 y V475). Hoy estas seis **no figuran en la tabla de #1603**: hay que agregarlas.
- **Criterios (por operación):**
  1. Given dos hilos que aprueban la misma solicitud de carrera, When ambos terminan, Then hay una sola inscripción activa y un solo evento emitido.
  2. Given dos hilos que cargan la asistencia de la misma clase, When ambos terminan, Then no hay filas duplicadas por alumno y clase.
  3. Given dos corridas mensuales para el mismo período, When ambas terminan, Then cada alumno tiene una sola cuota por período.

### E25-S6 · Primera corrida real de rendimiento y ajuste de topes
- **Tipo:** A. **Tamaño:** M. **Dependencias:** entorno con Docker y Postgres de perf (lo provee Gabriel).
- **Alcance:** correr `perf/measure.py` y `perf/load.py` con el seed grande, y los escenarios `load/q15a.js` y `load/read-hotspots.js`; reemplazar los topes provisorios de p99 y de pool de `perf/budget.json` (#1633) por topes medidos; guardar el informe en `perf/`.
- **Criterios:**
  1. Given el backend y Postgres de perf levantados, When corre `perf/measure.py`, Then `perf/out/` tiene p50, p95 y p99 por endpoint y `check_budget.py` termina en verde con los topes nuevos.
  2. Given el escenario de inscripción masiva, When corre k6 con la carga definida en `load/`, Then el informe registra el pico de conexiones y los errores, y ningún endpoint del presupuesto lo supera.
  3. Given un endpoint que hoy supera su tope, When aparece en el informe, Then queda anotado como hallazgo con su `EXPLAIN` (no se agregan índices a ciegas).

### E25-S7 · Cierre administrativo de E25
- **Tipo:** A (proceso). **Tamaño:** S. **Dependencias:** palabra de Gabriel.
- **Alcance:** `.github/epic-board.json` con total 19 y un próximo paso real; registrar en #1603 lo diferido que falta (los 6 de S5, B3, A5 real, C2, D1 y D2, push PKG-06 y PKG-07, fase C4); cerrar #1078 y #1608 cuando Gabriel lo diga.
- **Criterios:**
  1. Given el tablero con total 20, When se aprueba el cambio, Then muestra 19 como total y el avance sale de los merges etiquetados.
  2. Given #1603, When se lee, Then cada diferido de E25 tiene motivo y condición de retomo.

### Rebanadas que NO se proponen (con motivo)
- **B3, Idempotency-Key en POST de plata sin header:** decisión de producto y riesgo; con billing apagado no hay efecto visible. Se reabre cuando se encienda la facturación.
- **Virtualización y memoización de grillas:** solo si un presupuesto de Lighthouse o de pantalla lo marca. Hoy no hay medición que lo pida.
- **Vistas materializadas, caché, push, pruebas con personas, investigación de features:** ya decididos como no o diferidos.

## 4. Preguntas para Gabriel

1. **¿Lanzamos E25-S4 (cuatro ITs de dos hilos) antes del despliegue del 15-dic?** Recomendación: sí. Es solo tests, cubre plata y egreso, y el riesgo de no tenerlos es un doble pago o doble egreso sin detector.
2. **¿Las seis operaciones restantes de B4 van a #1603 (backlog) o se lanzan como S5?** Recomendación: a #1603 con S5 ya definida, y lanzarla después del despliegue del 15-dic.
3. **¿Cambiamos el total de E25 de 20 a 19?** Recomendación: sí, los 19 de la nota; el 20 era una estimación.
4. **El presupuesto de LCP de Lighthouse está en 7,0 s (mediana): ¿lo endurecemos?** Recomendación: no ahora; esperar la corrida real de E25-S6 y el re-styling E36, que cambia fuentes, tamaños y movimiento.
5. **¿Cerramos #1078 y #1608 cuando entren S4 y S7?** Recomendación: sí.

## 5. No verificado

No se corrió ningún build ni test. El estado de la fase C2 y C3 del cifrado del cache se infiere de la presencia de archivos (`offlineCrypto.js`, `offlineKeyVault.js`, `StaleStamp`), no de su comportamiento. La lista de diez operaciones de B4 viene del S0 de #1608 (inferida por sus autores, con columnas orientativas).
