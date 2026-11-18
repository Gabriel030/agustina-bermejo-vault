---
proyecto: agustina-bermejo-app
tipo: fase
estado: diseñada
---

# Fase 23.3 — Excepción por reclamo ante organismo

Convenciones y decisión de no reutilizar `AuthorizationRequest` de billing: [[Plan de implementación - Certificado de alumno regular]] (sección "Patrón de aprobación existente").

## Depende de
[[Fase 23.2 - Emisión, vigencia y control de deuda]]. Deja sin resolver: la bandeja unificada de aprobaciones puede integrar este tipo (F1).

## Flujos y criterios
- **Dado** un alumno regular con deuda que reclamó ante un organismo, **cuando** el administrativo carga el pedido (motivo >= 20 caracteres, tipo de organismo, referencia/expediente), **entonces** queda `PENDING` y el Director recibe un aviso.
- **Dado** `PENDING`, **cuando** el **Director** aprueba con motivo de decisión, **entonces** pasa a `APPROVED` con `valid_until` (7 días por defecto, configurable) y se registra quién y cuándo.
- **Dado** que el Director es quien pidió, **cuando** intenta aprobar, **entonces** 409 `OWN_EXCEPTION_DECISION`.
- **Dado** `APPROVED` vigente, **cuando** staff emite con `exceptionId`, **entonces** el certificado sale con `standing_basis = EXCEPTION_APPROVED`, la excepción pasa a `CONSUMED` (un solo uso) y el certificado lleva la leyenda interna en el registro (no en el PDF público, pregunta de contenido).
- **Dado** `APPROVED` vencida o `CONSUMED`, **entonces** 409 `EXCEPTION_NOT_APPROVED` / `EXCEPTION_ALREADY_CONSUMED`.
- **Dado** una excepción de otro alumno o inscripción, **entonces** se rechaza.
- Cada transición queda en el historial (quién, cuándo, estado anterior y nuevo, motivo).
- La excepción **no** salta la regularidad académica: solo la deuda.

## Patrón de diseño usado
**State machine** explícita (`CertificateExceptionStateMachine`, mismo diseño que `AuthorizationRequestStateMachine` de billing, no reutilizada por la razón del plan). **Domain event** para avisos. Reutiliza el patrón Strategy de 23.2 (`ApprovedExceptionStanding`). Compositor `CertificateExceptionDecider` con `@Transactional` en el especialista.

## Diseño técnico
Entidades `CertificateExceptionApproval` y `CertificateExceptionStatusChange`; endpoints de la matriz (`POST /certificate-exceptions`, `GET`, `approve`, `reject`, `withdraw`); `ExpireCertificateExceptionsJob`. Enum `OrganismKind` (`CONSUMER_DEFENSE`, `EDUCATION_MINISTRY`, `COURT`, `OTHER`); la lista exacta se confirma con Gabriel. Eventos `CertificateExceptionRequestedEvent` / `CertificateExceptionDecidedEvent` para `notification`.

## Tests
Máquina de estados (todas las transiciones válidas e inválidas); auto-aprobación bloqueada; consumo único con dos emisiones concurrentes; vencimiento con `Clock`; billing `OFF` (la excepción es válida aunque no haya deuda: se registra pero no es necesaria, se rechaza el pedido con `NO_DEBT_TO_EXCEPT` solo si `FULL` y sin deuda). **Sabotaje:** quitar el `CHECK decided_by <> requested_by` y el chequeo de dominio → debe fallar; no marcar `CONSUMED` → debe fallar. Matriz: filas de excepciones.

## Verificación
Probar a mano el circuito completo con usuarios `.demo` (administrativo y director); auditar el historial.
