---
proyecto: agustina-bermejo-app
tipo: fase
estado: diseñada
---

# Fase 23.2 — Emisión, vigencia y control de deuda

Convenciones, modelo y reglas de deuda: [[Plan de implementación - Certificado de alumno regular]] (secciones "Reglas de deuda" y "Modelo").

## Depende de
[[Fase 23.1 - Regla de regularidad]]; Épica 21 fase 21.1 ([[Fase 21.1 - Dominio, PDF con QR y emisión individual]]: generador de código, QR vectorial, `CertificateFileStore`, render PDFBox); Épica 19 C3b1 (`GraduationDebtQuery`). Deja sin resolver: excepción (23.3), autoservicio (23.4), configuración editable (23.5; acá `validityDays` sale de una propiedad por defecto de 30 días, D2).

## Flujos y criterios
- **Dado** `FULL`, alumno regular sin deuda vencida, **cuando** staff emite, **entonces** se crea un certificado `VALID`, `standing_basis = BILLING_VERIFIED`, vence a `validityDays`, queda un pedido `ISSUED`.
- **Dado** `FULL` y deuda vencida, **entonces** 409 `STUDENT_HAS_DEBT` y no se crea certificado; el pedido queda `PENDING_STAFF` con motivo `STUDENT_HAS_DEBT` (D3/D4: no hay confirmación manual de "al día"; sale solo por excepción de 23.3 o por rechazo).
- **Dado** `OFF`, **sin** `standingConfirmed`, **entonces** 409 `STANDING_NOT_CONFIRMED` (el servidor no llama a billing).
- **Dado** `OFF` con `standingConfirmed=true` y evidencia, **entonces** se emite con `MANUALLY_CONFIRMED`, `standing_confirmed_by_id` = quien emite, `standing_confirmed_at` = ahora.
- **Dado** `MIRROR`, **entonces** igual que `OFF` (pregunta 6).
- **Dado** que no es regular, **entonces** 409 `NOT_REGULAR` con las razones y pedido `NOT_REGULAR`.
- **Dado** un certificado vigente de esa inscripción, **entonces** 409 `ALREADY_ISSUED` con el id del vigente; **dado** que venció (`expires_at` <= ahora), **entonces** el vencido pasa a `EXPIRED` y se emite uno nuevo con código nuevo.
- **Dado** que el cliente envía otro modo o `standingBasis`, **entonces** se ignora: el modo siempre sale de `BillingModeGate`.
- **Dado** un pedido `PENDING_STAFF` (alumno en `OFF`/`MIRROR`, o con deuda), **cuando** staff confirma "al día" con evidencia en `OFF`/`MIRROR`, **entonces** emite con `issue_channel = STAFF`, `standing_basis = MANUALLY_CONFIRMED` y el pedido pasa a `ISSUED`; **cuando** staff rechaza, **entonces** pasa a `REJECTED` con motivo y el alumno lo ve (D3, a confirmar).

## Patrón de diseño usado
**Strategy** para la verificación de "al día" (`StandingVerification`: `BillingVerifiedStanding`, `ManualConfirmationStanding`, `ApprovedExceptionStanding` en 23.3), elegida por `RegularCertificateStandingGate` según `BillingModeGate.currentMode()`: el modo apagado no puede depender de una llamada a billing. **Port** (`GraduationDebtQuery`, Épica 19) con adaptador "sin billing". **Aggregate** `RegularStudentCertificate` con factory `issue(...)` e invariantes (vence después de emitirse, una sola inscripción). Compositor `RegularCertificateIssuer` (especialista con `@Transactional`; el caso de uso no).

## Diseño técnico
- Entidades `RegularStudentCertificate`, `RegularCertificateRequest` (modelo del plan); Flyway nueva (verificar número en develop y master). Enums en inglés; mostrar en castellano en el front.
- `IssueRegularCertificateUseCase` → `RegularCertificateIssuer.issue(IssueCommand)`: evalúa regularidad (23.1) → gate de deuda → `expireIfDue` → crea snapshot (datos del alumno, carrera/curso, veredicto, modo, base de "al día", plantilla) → genera código/QR/PDF (21.1) → persiste certificado + pedido → publica `RegularCertificateIssuedEvent` (ids planos).
- Endpoints (staff): `POST /regular-certificates` (body: `kind`, `enrollmentId`, `standingConfirmed`, `standingEvidence`, `exceptionId` opcional), `GET /regular-certificates`, `GET /regular-certificates/{id}`, `GET /regular-certificates/{id}/pdf`, `POST /regular-certificates/{id}/revoke`, `GET /regular-certificate-requests` (filtro `status`, alimenta la bandeja R9), `POST /regular-certificate-requests/{id}/confirm` (staff: confirma al día y emite, o tramita con `exceptionId`) y `POST /regular-certificate-requests/{id}/reject` (motivo obligatorio).
- Job `ExpireRegularCertificatesJob` (`@Scheduled`, coordinador → caso de uso `ExpireDueRegularCertificatesUseCase`).
- Hash SHA-256 del PDF guardado, revalidado al descargar (igual que 21.1).

## Tests
Integración con billing en los **tres modos** (`FeatureSnapshotHolder` configurable): FULL con/sin deuda, OFF con/sin confirmación (con `CoreFlowsWithBillingOffIT`: no se invoca `InvoiceQueryService`), MIRROR. **Tiempo simulado** con `Clock`: día 29, día 30 (sigue vigente), día 31 (se puede emitir uno nuevo); concurrencia: dos emisiones simultáneas → una gana, la otra `ALREADY_ISSUED` (índice parcial). **Sabotajes:** (1) quitar el chequeo `standingConfirmed` → debe fallar el test OFF; (2) tomar el modo del request → debe fallar el de modo forzado; (3) quitar el índice único → debe fallar el de concurrencia; (4) `expires_at` con `<` en lugar de `<=` → falla el de borde. Matriz: filas de staff. ArchUnit R10: ningún caso de uso con `@Transactional`.

## Verificación
CI local completo; PDF abierto a mano; revisar log INFO de emisión; `ModularityTest` sin violaciones nuevas (graduation → billing.api/platform.api hacia abajo; sin `InvoiceQueryService` directo salvo la deuda temporal anotada).
