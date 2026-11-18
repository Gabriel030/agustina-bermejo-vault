---
proyecto: agustina-bermejo-app
tipo: registro de decisiones
fecha: 2026-11-05
---

# Decisiones del 5-nov (formulario de 61 preguntas)

Todas son la opción recomendada, salvo las dos marcadas con **≠**.

## Cambian lo que dicen las specs
- **≠ B1:** el motivo de baja de un alumno lo ven Director y Administrativo (la spec 28-B decía solo Director).
- **≠ C3:** no se configuran recreos; no hay que construirlos. Sacar los recreos de P8 de la spec 28-C.

## Feriados y mockup
- F1: la v4 del calendario de feriados está aprobada. F2: texto blanco en el botón principal.

## Épica 28
- P13: el docente revierte una nota final hasta cerrar el acta; después solo el Director, con motivo.
- P11: se re-verifica el email nuevo; las cuentas solo-Google no lo editan por el legajo.
- P15: el interruptor de email para avisos no urgentes vive en la consola de switches por instituto.
- QA1: el preceptor está a cargo de una carrera o curso.
- S1: "al día con la asistencia" = no estar libre en ninguna cursada activa.
- S2: reactivar no toca facturación. S3: crear antes el paquete de inscripción por staff.
- M1: mockups por tandas, empezando por mesas de examen y padrón.
- QA4: corregir una nota publicada la re-publica sola con aviso. QA5: bloquear revertir hasta cancelar la solicitud de egreso.
- B2: el Director cierra un período antes de su fecha de fin, con motivo; solo se borran períodos sin comisiones. B3: no se cambia el email de cuentas Google. B4: alumno en riesgo diferido a LEG-01. B5: inscripción próxima = abre en los próximos 30 días.
- C1: la pantalla se llama "Calendario de horarios". C2: validación de grilla opcional por instituto. C4: advertencia al superar cupo en híbridas. C5: Moodle diferido, sin links por ahora.

## Certificados (23/21)
- K1 ruta pública única. K2 registro correlativo también para regular. K3 fin de término = fecha de fin del período del ciclo. K4 gancho de retención por deuda listo pero desactivado.

## Épica 19
- E1 segundo aprobador: Director del instituto (aprueba, no activa). E2 cohortes a `academicstructure`. E3 último medio digital: advertencia. E4 precios ocultos también en espejo.

## Seguridad y resiliencia (24)
- S4 refresh token en cookie HttpOnly. S5 suite automática ahora, pentest externo antes del segundo instituto. S6 webhook MP al final con la cola de Mercado Pago.
- R1 RESILIENCE_ENABLED tras probar el paquete A en demo. R2 Google caído = 502. R3 esperar a Sentry.

## Rendimiento y PWA (25)
- X1 offline: notificaciones, horarios y avisos. X2 fuentes autoalojadas. X3 push al final con cuerpo genérico.
- P1 deudores se destraba (lectura). P2 paginar /students de a 50. P3 caché solo con medición. P0 arreglar ya el bug de `useMyOpenInvoices`.
- L1 auditorías: solo menú por rol (P-L6-3) y P-L4-1, después de la ola actual. L2 no diferir PL-01/02/T-01.

## Arquitectura (22 y 18)
- A1 mover WithdrawStudentWithEnrollmentGuardService a 22.8. A2 mover ProcessedEffectGuard a shared.event.service. A3 aceptar compositores con dos métodos hermanos. A4 integración se verifica en la CI de GitHub, declarándolo en cada PR. A5 EvaluationScheme por id. A6 los ~800 casos de uso con entidades propias no entran. A7 billing se difiere a V2-09. A8 aceptar ~150 casos de paso directo.

## Dirección B (26)
- D1 Sora en títulos. D2 ítem activo suave. D3 filas de 48 px.

## Épicas 4/9/10
- Y1 varias comisiones por ciclo de curso. Y2 copiar docente y aula, editables. Y3 no bloquear la baja de docente; ofrecer reasignar. Y4 ocultar la pestaña Financiero a quien no tiene permiso.

## Proceso
- Z1: lanzar las cuatro tareas sin Maven (bug de pagos, PKG-01, PKG-03, carga diferida).

## Mockups aprobados (5-nov, segunda tanda)
- Padrón de alumnos: editar alumno es una página propia (no modal); "Nuevo alumno" visible para el Director.
- Mesas de examen: acta en PDF descargable como borrador antes de cerrar; Administrativo puede reprogramar y cancelar (según la matriz); el alumno ve "Mesa cancelada" distinto de "De baja" (cambia `TabMesasDeExamen`).
