---
proyecto: agustina-bermejo-app
tipo: fase
estado: diseñada
---

# Fase 19C-2 — Medios de pago por instituto

Plan y matriz: [[Plan de implementación - Consola de features]]. Decisiones D-477, D-480, D-481, D-485 propuestas.

## Depende de
[[Fase 19C-1 - Núcleo de features y habilitaciones]] (snapshot y `institute_setting`). Retoma D-226 y el flujo de comprobantes de transferencia (V2-04b1c). Queda abierto: hay que decidir cómo se presenta al alumno el medio apagado (mockup M7).

## Flujos y criterios
- Dado efectivo apagado por el director, cuando el administrativo registra un pago en efectivo (`POST /students/{id}/cash-payments` y su `/preview`), entonces 409 `PAYMENT_METHOD_UNAVAILABLE`, sin escribir nada.
- Dado transferencia apagada, cuando el alumno o el staff suben un comprobante (`/me/bank-transfer-receipts`, `/me/invoices/{id}/bank-transfer-receipts`, `/students/{id}/bank-transfer-receipts`), entonces 409; un comprobante **ya subido** sigue pudiendo aprobarse o rechazarse (la plata ya entró).
- Dado MP apagado o no habilitado por la plataforma, cuando se pide `mp-preference`, entonces 409 (hoy ya lo hace `PaymentGatewayAvailabilityPolicy`); el webhook responde 200, registra el pago y avisa (D-256/D-485).
- Dado el plugin `PAYMENT_METHOD_*` apagado por plataforma, el switch del director queda deshabilitado y el medio no está disponible aunque su switch esté prendido.
- Dado el último medio digital y oferta 100 % online o facturas online abiertas, cuando el director lo apaga, entonces 409 con el motivo (D-481, Q9).
- Dado un `ADMINISTRATIVO`, cuando llama a `PUT /payment-config` con `mpEnabled`, entonces el campo se ignora (el resto de los datos bancarios se guarda como hoy).
- Cada cambio queda auditado (quién, cuándo, antes/después, motivo).

## Paquete C2a (~80k)
Backend completo. Interfaz `PaymentMethodAvailability` en `billing.payment.policy`; `PaymentMethodAvailabilityPolicy` agregada a `PaymentPolicySetsConfiguration`; contexto nuevo `PaymentMethodAvailabilityContext(method, platformAllows, instituteEnabled)`; `PaymentGatewayAvailabilityContext.enabledByConfiguration` pasa a leerse del snapshot (se elimina la consulta de `PaymentGatewayRegistry.java:59-60`). Se invoca desde `RegisterCashPaymentOperation`/`CashPaymentOperationRunner`, `BankTransferReceiptSubmissionRunner` y `CreateMpPreferenceService`. `PUT /institute-settings/payment-methods/{code}` (DIRECTOR) con preflight. `GET /me/payment-methods`. Migración de datos: `mp_enabled` → `institute_setting.PAYMENT_METHOD_GATEWAY`; el valor viejo deja de leerse.

## Patrón de diseño usado
Reutiliza `Policy`/`PolicySet` de V2-04 (`@PolicyRule(violationCodes="PAYMENT_METHOD_UNAVAILABLE", decisions={"D-477","D-480"})`): una regla por medio con el mismo contexto, en vez de `if` en cada operación; Strategy implícita por `PaymentMethodType`/`PaymentGatewayCode`.

## Tests
`PaymentMethodAvailabilityPolicyTest` (tabla: plataforma × instituto × medio, 8 combinaciones); `cashPaymentIsRejectedWhenCashMethodIsDisabled`; `transferReceiptUploadIsRejectedWhenTransferIsDisabledButExistingReceiptCanBeApproved`; `staffReceiptUploadHonorsTheSameSwitch`; `gatewayWebhookIsAcknowledgedAndRecordedWhenGatewayIsDisabled`; `lastDigitalMethodCannotBeDisabledWithOnlineOffering`; `administrativoCannotToggleMpEnabledThroughPaymentConfig`; `methodChangeIsAudited`; `directorCannotEnableMethodDisabledByPlatform`. Matriz de seguridad con las filas del plan.

## Verificación
Probar a mano cada medio apagado desde alumno, administrativo y director; confirmar con `curl` que el backend rechaza aunque el front no ofrezca el botón; CI local.
