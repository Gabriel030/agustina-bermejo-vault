---
proyecto: agustina-bermejo-app
tipo: spec
epica: E3
fecha: 2026-11-28
---

# Épica 3 — Brecha y rebanadas (28-nov)

Relevado contra `origin/develop` del 28-nov. **Conclusión: la épica está cumplida (~98 %).** Las Fases 1 a 5 están entregadas y la Fase 6 (correcciones UI de facturación), diferida el 26-nov por facturación apagada (#1603), resultó estar casi toda absorbida por el trabajo posterior de billing. Queda un residuo menor (#1240). Propongo cerrar la épica.

## 1. Fases y estado

| Fase | Spec | Estado | Evidencia |
|---|---|---|---|
| 1 | Docente, tomar asistencia | HECHO | `attendance/pages/DocenteTomarAsistencia.jsx`, `TabAsistencia`, justificaciones y exportación |
| 2 | Preceptor, mesa de examen | HECHO | `evaluation/pages/PreceptorMesaExamen.jsx`, `StaffSectionRoster.jsx` |
| 3 | Administrativo, facturación | HECHO | `billing/pages/AdministrativoFacturacion.jsx` (pestañas Estado de cuenta / Comprobantes / Contacto), `AdministrativoCargarComprobante.jsx`, `CashPaymentDialog` |
| 4 | Director, aprobaciones | HECHO | `workspace/pages/DirectorAprobaciones.jsx`, `DirectorAprobacionesExcepciones`, `DirectorAprobacionesConfigEvaluacion` |
| 5 | Docente, configuración de evaluación y mesas | HECHO | `DocenteConfiguracionEvaluacion.jsx`, `DirectorEsquemasEvaluacion.jsx`, `DirectorRevisarConfiguracion.jsx`, `DocenteMisComisiones.jsx`; planilla y cierre (`DocenteClosureSheet`) |
| 6 | Correcciones UI de facturación | HECHO en lo sustancial (diferida formalmente) | ver tabla siguiente |

### Fase 6, punto por punto

| Punto de la spec | Estado | Evidencia |
|---|---|---|
| 1. Montos que se salen de la tarjeta (Resumen financiero) | HECHO por reescritura | el dashboard se rehízo: `billing/dashboard/FinancialDashboardPage.jsx` + `financialPanels.js` (#1172, #1308, #1546) |
| 2. Tabs gigantes, título, `?tab=` | HECHO | pestañas «Estado de cuenta» y Comprobantes con `useSearchParams` en `AdministrativoFacturacion.jsx`, variante `line` (#1664) |
| 3. Columna Fecha de pago, formatos, importe + saldo | HECHO | columnas Vencimiento / Fecha de pago, `PaymentDateCell`, `InvoiceAmountCell` |
| 4. Detalle de pago y comprobante por cuota | HECHO | fila expandible con `InvoiceDetail.jsx` (referencia con copiar, origen «comprobante subido por el alumno», `ReceiptBlock`), `AdminInvoicePaymentResponse` con `receiptId` |
| Pregunta 1: tarjeta crédito vs débito | FALTA (decisión) | el modelo sigue con `CARD` + cuotas |
| Pregunta 7: fecha real del pago (`paidAt` = momento de carga) | FALTA (decisión) | sin campo en `CashPaymentDialog` |
| Pregunta 3: mismo formato en `AlumnoPagoDetalle` | NO VERIFICADO | hay `MeInvoicePaymentResponse`; no se revisó la pantalla |

## 2. Lo que falta

### Rebanada E3-R1 — Renombrar las pestañas de Tomar asistencia (Issue #1240)
- **Tipo:** B (cambia una pantalla, solo texto). **Tamaño:** S. **Depende de:** nada. **Mockup:** no hace falta (renombre; #1240 dice «decidir con el diseño del Docente aprobado», ver pregunta 2).
- **Alcance:** la pestaña superior de `DocenteTomarAsistencia` se llama «Asistencia» igual que la primera interna. Renombrar la superior a «Tomar asistencia» / «Mis pedidos». Solo front, sin contrato.
- **Criterios de aceptación:**
  1. Given el docente entra a Tomar asistencia, when lee las pestañas superiores, then ve «Tomar asistencia» y «Mis pedidos» y ninguna otra se llama igual que una pestaña interna.
  2. Given un lector de pantalla, when navega por las pestañas, then cada `tab` tiene un nombre accesible único dentro de su nivel.
  3. Given el docente abre un link viejo con la pestaña anterior, when carga, then cae en «Tomar asistencia» (los valores de `?tab=` no cambian).

### Fase 6, remanente de decisión (sin rebanada hasta que Gabriel responda)
Tarjeta crédito/débito y fecha real del pago son dos cambios de modelo (migración + modal) sobre un módulo apagado. No conviene hacerlos antes de encender facturación. Si se aprueban después, serían: **E3-R2 (A, S)** «fecha real de pago en el registro de cobro» y **E3-R3 (A + B, M)** «tipo de tarjeta»; no se especifican ahora.

## 3. Tareas de documentación (para el coordinador)

- Nota de la épica: Fases 1 a 6 en ✅; marcar la Fase 6 como «absorbida por billing, ver evidencia».
- Actualizar #1603: la fila de E3 pasa a «cerrada».
- Subir `done` de E3 a 6/6 en `.github/epic-board.json`.

## 4. Preguntas para Gabriel

1. **¿Damos por cumplida la Fase 6 y descartamos tarjeta crédito/débito y fecha real de pago hasta que se encienda facturación?** Recomiendo **sí**: lo visible ya salió y los dos cambios restantes son modelo de datos sobre un módulo apagado.
2. **Renombre de pestañas (#1240): ¿«Tomar asistencia» / «Mis pedidos» te sirve?** Recomiendo **sí** (la alternativa, aplanar a un nivel, cuesta más y cambia el diseño aprobado).

## 5. Recomendación

**Cerrar la épica E3** con tu palabra, y hacer E3-R1 como rebanada suelta (Issue #1240).
