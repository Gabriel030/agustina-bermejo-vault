---
proyecto: agustina-bermejo-app
tipo: índice de épica
estado: obsoleta — reemplazada por Fase 6 del roadmap backend
---

> ⚠️ **OBSOLETA (2026-09-03).** Esta épica queda reemplazada por completo por
> [[Fase 6 - Facturación y cobranzas]] (roadmap backend) — ver [[Plan de
> implementación - Facturación y cobranzas]] para el diseño vigente. Motivo:
> se diseñó Fase 6 sin verificar que esta épica ya tenía su Fase 1
> implementada y mergeada ([PR #25](https://github.com/Gabriel030/agustina-bermejo-app/pull/25)),
> construida sobre el `Invoice`/`Payment` viejo — confirmado con el dueño del
> producto que gana Fase 6, no esta épica.
>
> **Qué hacer con el código ya mergeado de la Fase 1 de esta épica**
> (`FeeSchedule`, `LateFeePolicy`, `BillingPeriod`, `Discount`, `Promotion`,
> `PaymentReceipt` y sus controllers/services/DTOs/tests): se revierte/
> reemplaza como parte de [[Fase 6.0 - Baja del sistema viejo]], no queda
> conviviendo con el modelo nuevo. Las Fases 2, 3 y 4 de esta épica (diseñadas,
> nunca implementadas) **no se implementan** — sus features reales ya
> reconciliadas y migradas a Fase 6: cohortes de carrera y `BillingPeriod`
> (→ [[Fase 6.1 - Núcleo de facturación]]), `PaymentReceipt`/autoservicio de
> pagos del Alumno (→ [[Fase 6.2 - Pagos y allocations]]), dashboard
> financiero del Director (→ [[Fase 6.11 - Productos, cobro manual y
> observabilidad]], reporting).

# Épica 8 — Gestión financiera avanzada (precios, mora y dashboard del Director)

Surge de la auditoría de QA de "Procesos administrativos y financieros" (Invoice/
Payment, ver [[Spec - Administrativo, facturación]] de la Épica 3, ya mergeado y
cubierto por Karate en `backend/src/test/resources/karate/procesos-administrativos/`).
Esa fase resolvió lo mínimo: factura con `amount` a mano libre, pago registrado
manualmente, deuda calculada on-demand. Esta épica es todo lo que falta para que
el Director pueda **definir** los precios (no que Administración los tipee libres) y
**gestionar** la situación financiera de la institución sin consultar la base a mano.

Corresponde al "Corte B" de una discusión de alcance de 3 niveles (A: MVP mínimo, ya
resuelto; B: modelo de precios + estado de cuenta + dashboard del Director, **esta
épica**; C: B + pago online vía Mercado Pago + colas — explícitamente fuera de
alcance por ahora, ver [[Spec funcional - Backend, modelo de precios, mora y becas]]
§Fuera de alcance).

## Fases de esta épica

1. ✅ **[[Spec funcional - Backend, modelo de precios, mora y becas]]** /
   **[[Spec técnica - Backend, modelo de precios, mora y becas]]**. Backend puro:
   `FeeSchedule` (matrícula/cuota, separadas), `LateFeePolicy` (institucional
   única, recargo por período, corte de acceso siempre manual),
   `BillingPeriod`, `Discount`/`Promotion` (se suman), `PaymentReceipt`.
   **Implementada** (2026-08-28,
   [PR #25](https://github.com/Gabriel030/agustina-bermejo-app/pull/25))
   — 330 tests en verde, Karate + Bruno verificados contra el backend real.
   Habilita [[Spec técnica - Detalle de carrera-curso e inscripción con
   pago]] (Épica 7 Fase 3), que la consume para el pago de matrícula/primera
   cuota al inscribirse.
2. 🔲 **[[Spec funcional - Plan de pagos, cohortes y motor de facturación
   recurrente]]** / **[[Spec técnica - Plan de pagos, cohortes y motor de
   facturación recurrente]]**. Surge de casos borde de tiempo detectados al
   revisar Épica 7 Fase 3 (PR #26): `ProgramCohort` (exactamente 2 inicios
   de cursada por año por carrera — marzo y agosto —, con la matrícula de
   la segunda al 50%), plan de pagos (cuotas por año lectivo) y un motor
   `@Scheduled` que genera las facturas mensuales solo, sin que
   Administración las cree a mano, deteniéndose solo al dar de baja/pausar
   sin tocar lo ya facturado. **Desbloqueada (2026-08-28)**, todas las
   preguntas de negocio resueltas — lista para implementar. Depende de la
   Fase 1 (implementada). Bloquea la Fase 3 (sin facturas generadas, no hay
   nada que la grilla de pagos del Alumno pueda mostrar).
3. 🔲 **[[Spec funcional - Autoservicio de pagos del Alumno y revisión de
   comprobantes]]** / **[[Spec técnica - Autoservicio de pagos del Alumno y
   revisión de comprobantes]]**. El Alumno ve su grilla de pagos paginada por
   estado, elige una carrera (confirmado que puede tener más de una) y ve su
   estado de cuenta mes a mes; inicia un pago (QR/transferencia), sube el
   comprobante, queda "Pendiente de Revisión"; Administración lo aprueba o
   rechaza. Depende de las Fases 1 y 2 (las facturas mensuales tienen que
   existir antes de que haya algo que pagar). **Diseñada, todavía no
   implementada.**
4. ➡️ **Absorbida (2026-10-10) por [[Fase V2-19 - Tablero mensual de facturación]] (D-358).** **[[Spec funcional - Dashboard financiero del Director]]** /
   **[[Spec técnica - Dashboard financiero del Director]]**. Pantalla nueva
   (no está en las 26 originales de Vidrio Líquido — se diseña acá desde cero) +
   los endpoints de consulta que necesita: historial de pagos por alumno, búsqueda
   de morosos con antigüedad de mora, aplicar beca/descuento individual, aplicar
   promoción segmentada, generar informe de morosos para pasarle a Administración.
   Depende de las Fases 1, 2 y 3. **Diseñada, todavía no implementada.**

## Fuera de alcance de esta épica

Pago online (Mercado Pago u otra pasarela), webhooks, colas de mensajería
asíncrona — es el "Corte C" de la discusión de alcance original. El flujo de pago
sigue siendo manual: Administración registra el pago directo, o el Alumno sube un
comprobante de transferencia que Administración valida (Fase 2) — esta última
pieza es la única de "Corte C" que se adelanta acá porque no depende de ninguna
pasarela externa, solo de subida de archivos (ya existe el patrón en el proyecto).

## Próximos pasos

Arrancar por la Fase 1 — ni la Fase 2 ni la Fase 3 se pueden especificar en
detalle (contra qué precio se calcula una cuota, qué es "estar en mora") sin que
el modelo de precios y mora ya exista. Además, [[Épica 7 - Autoservicio de
alta (registro independiente)]] Fase 3 depende directo de esta Fase 1 —
implementarlas coordinadas, Fase 1 primero.
