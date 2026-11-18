---
proyecto: agustina-bermejo-app
tipo: spec técnica
estado: absorbida por Fase V2-19 (2026-10-10)
rama base: la que integre la Fase 3 de esta épica (autoservicio de pagos del Alumno)
---

# Spec técnica — Dashboard financiero del Director

> [!warning] ABSORBIDA (2026-10-10) por [[Fase V2-19 - Tablero mensual de facturación]] (D-358)
> El dashboard financiero del director se une al tablero mensual de facturación, que evoluciona la página "Financiero" y la abre también al administrativo con montos (D-355). Dónde quedó cada pieza: KPIs y selector de alcance → `StatCard` y filtros por carrera/curso de V2-19d2; lista de riesgo de mora → "Para contactar" de [[Fase V2-18 - Avisos de cobranza]] (V2-18f/18g2, D-339); legajo financiero → V2-15; becas y descuentos individuales → V2-07; "Crear campaña" → [[Épica 12 - Campañas de cobranza]], con "Para contactar" como primer segmento. Esta spec queda como historia: **no implementar**.


Ver también: [[Spec funcional - Dashboard financiero del Director]]. **No
implementar todavía** — depende de que la Fase 1 (modelo de precios/mora/becas) y
la Fase 3 (autoservicio de pagos y `PaymentReceipt`) estén implementadas, y de
sus propias preguntas abiertas (desglose por carrera/curso, formato del informe
de morosos).

## Contexto verificado

- No existe mockup en `Diseño UI - Vidrio Líquido/Pantallas/` para esta pantalla
  — es feature nueva post-diseño original, mismo caso que ya documentó
  [[Spec técnica - Frontend, registro y catálogo de autoservicio]] (Épica 7,
  Fase 3) para su propia pantalla sin mockup.
- `controller/InvoiceController.java:42-46` — `GET /students/{id}/invoices` ya
  es accesible por `DIRECTOR` (no solo `ADMINISTRATIVO`), así que el historial de
  pagos por alumno individual puede reusar ese endpoint sin cambios de
  autorización. `GET /students/{id}/payment-standing` (línea 63-67) también.
- No existe ningún endpoint de **listado agregado** (todos los alumnos morosos de
  la institución, no uno por uno) — confirmado por `grep` sobre
  `controller/*.java`: todos los endpoints de facturación son `/students/{id}/...`
  o `/me/...`, ninguno es un listado global. Este es el gap principal que esta
  fase tiene que resolver del lado backend.

## Decisiones tomadas

- **El dashboard consulta agregados calculados on-demand, igual que
  `PaymentStanding`** — no se mantiene una tabla de "resumen financiero"
  desnormalizada que haya que sincronizar; los números se calculan contra
  `Invoice`/`Payment`/`LateFeePolicy` en el momento de la consulta. Coherente con
  la decisión ya tomada en la Fase 1.
- **El informe de morosos es una vista filtrada, no un artefacto separado** (a
  confirmar contra la pregunta abierta de negocio) — por default de diseño, más
  simple: un endpoint de listado con filtro `?estado=MOROSO` que tanto Director
  como Administrativo pueden consultar, en vez de generar y persistir un
  documento. Si la pregunta abierta se resuelve por "necesita ser exportable",
  se reevalúa con la skill `xlsx` o `pdf` del lado del cliente, no server-side.

## Patrones de implementación

- **Query object / Specification para "alumnos morosos"** (táctico DDD): la
  condición "está en mora" ya la define `LateFeePolicy` de la Fase 1 — acá se
  reusa esa misma Specification para filtrar la colección completa de alumnos,
  en vez de reimplementar el cálculo de mora en una query nueva. Evita que la
  regla de "qué es estar en mora" viva en dos lugares distintos que se puedan
  desincronizar.
- **DTO de agregado (`FinancialDashboardResponse` o similar)** para la vista
  general — un objeto de solo lectura, sin identidad de dominio (no es una
  Entity ni un Value Object del dominio, es una proyección para la UI), armado
  por un método de servicio que combina varias queries. No amerita ningún patrón
  GoF — es un cálculo directo.

## Diseño técnico (borrador, sujeto a la Fase 1 y a las preguntas abiertas)

**Backend, endpoints nuevos** (todos `@PreAuthorize("hasRole('DIRECTOR')")`
salvo que se indique):
- `GET /financial-dashboard` — agregado general (cantidad al día/en mora, monto
  total adeudado; desglose por carrera si la pregunta abierta se resuelve así).
- `GET /students?estado=MOROSO&sort=antiguedad|monto` — listado filtrable,
  `hasRole('DIRECTOR') or hasRole('ADMINISTRATIVO')` si el informe termina siendo
  una vista compartida (ver decisión tomada arriba).
- Reuso de `GET /students/{id}/invoices` y `GET /students/{id}/payment-standing`
  para el historial de pagos por alumno — sin endpoint nuevo.
- Endpoints de la Fase 1 (`POST /students/{id}/discounts`, `POST /promotions`)
  se consumen desde esta pantalla, no se duplican acá.

**Frontend**: pantalla nueva `Director · Financiero` (nombre a definir junto con
el mockup pendiente) — necesita, como mínimo: un panel de agregados (cards con
los números del dashboard), una tabla/grilla de alumnos morosos con orden y
filtro, un buscador de alumno para el historial individual, y dos formularios
(descuento individual, promoción segmentada) que probablemente conviene resolver
como modales sobre la misma pantalla en vez de rutas separadas, dado el patrón ya
usado en pantallas densas como [[Spec - Administrativo, facturación]].

## Observabilidad

Igual criterio que la Fase 1: alta de descuento/promoción logueada en `INFO` con
actor y valores. La consulta del dashboard en sí (lectura) no necesita logging
más allá del estándar de acceso — no hay side-effects que reconstruir.

## Tests

- Karate: alumno con factura vencida hace N días → aparece en
  `GET /students?estado=MOROSO` con la antigüedad correcta; alumno al día → no
  aparece; Administrativo intenta `GET /financial-dashboard` → depende de si se
  confirma acceso compartido o exclusivo del Director (pregunta abierta).
- Frontend: mismo patrón de testing de UI que el resto de las pantallas de staff
  — a definir el nivel exacto según `docs/context/testing.md` del repo cuando se
  implemente (no hay convención de tests de frontend E2E confirmada para
  pantallas de staff todavía, verificar contra el repo real al implementar, no
  asumir).

## Alcance explícito

Entra: dashboard agregado, búsqueda de morosos con antigüedad, historial de
pagos por alumno, interfaz para aplicar descuento/beca/promoción (backend ya
resuelto en Fase 1), listado/informe de morosos consultable por Administración.
No entra: exportación a PDF/Excel (salvo que la pregunta abierta lo confirme),
notificaciones automáticas a Administración, contacto directo al alumno.

## Verificación

- `./mvnw test` completo en verde, incluyendo Karate nuevo de esta fase.
- Verificación manual: crear un alumno con factura vencida, confirmar que
  aparece en el listado de morosos con la antigüedad correcta; aplicar un
  descuento desde la pantalla, confirmar que se refleja en la próxima factura.
