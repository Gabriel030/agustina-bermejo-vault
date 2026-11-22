---
proyecto: agustina-bermejo-app
tipo: resumen de estado del Coordinador
fecha: 2026-11-22 (00:40 hs Buenos Aires)
---

# Estado y próximos pasos (22-nov, madrugada)

## Resumen
Desde las 15:20 hs del 21-nov se mergearon más de 45 PRs. Release 29 está en master (V270 a V278). Hay 5 líderes y hasta 3 workers por líder (5 con Maven). El freno real es el CI de GitHub (cola larga) y los permisos de push que pide el clasificador.

## Por líder
- **líder-1 (certificados):** T5 mergeado (V308/V309). #1140 alta directa del Director a renumerar V350/V351 y mergear; después rebanada B del Director, 23.F1 (excepciones en la bandeja de Aprobaciones, mockup aprobado), #1221 D6 (lado certificados, desde V352), planificar release 30. Pidió relevo por contexto cargado.
- **líder-2 (permisos #1108):** G1 a G5, G2b (sensibles), piloto avisos/auditoría, dataimport, rol Subdirector (#1184 mergeado, front #1192 en CI) hechos. attendance #1215 (V330) en CI, platform (V331) en curso. Orden siguiente: identity, notification, graduation, enrollment, evaluation, academicrecord, academicstructure, billing (monetario al final). Alumno queda fuera de la grilla (#1135 cerrado). Director conserva todo. Migraciones desde V330.
- **líder-3 (diseño, calendario, rendimiento):** Calendario completo (C1b, C2, C3a, C3b), Inicio del personal y Auditoría hechos. E26-B P1-P5 y P6a/P6b mergeados. E26-C: mockup piloto Alumno APROBADO (codificando); siguen Administrativo, Director, Docente, Platform admin. En curso: #1209 E19-04, #1218 B1 proyección de egreso (B2 después), #1186 índice (V360), #1200 H4, E31, #1078. Migraciones desde V360.
- **líder-4 (seguridad y deuda):** E22 casi completa (identity, academicstructure, announcement, enrollment, evaluation en CI). G6, G8, #956 cerrados. #1221 D6 lado importador, #1071 plan aprobado. PAUSADO por permiso: Issues E29 (#1198, #1203, #1199, #1201, #1195, #1196) y relevamientos Sentry/bulkhead/E18. Migraciones desde V320.
- **líder-5 (constancias):** C0 (#1210) en revisión: 2 revisores NO MERGEABLE (conflictos y 2 mayores de seguridad), rehaciéndolo por #1211. Plan #1211 aprobado: constancias automáticas (regular, inscripción a examen NUEVA, examen rendido, materias aprobadas), TODAS exigen estar al día con pagos, excepción por deuda D1 (V316), QR con dominio propio en todas. Mockup aprobado. Decisiones: 15 días antes del examen, vigencias (inscripción hasta el examen, examen 30 días), 1 emisión por tipo por día. Migraciones V310 a V319. #1212 (J3) con etiqueta de contrato puesta.

## Pendiente de Gabriel (en orden)
1. Aprobar `git push` en 4 sesiones (el clasificador lo pide por sesión): worker C0 (session_01JBHG1BkyhHTBwJPtYYtCYm, rama contract/cell-1103-constancias-c0), líder-5 (docs/cell-1103-plan), líder-4 (reanudar Issues E29), worker #1102 (fix/cell-1102-remove-guilloche). Elegir 'durante toda la sesión' si se ofrece.
2. Checklist de producción: servidor y dominio (A2), registro de imágenes (A4, recomendado GHCR), abogado (C4, incluye regla de bloqueo por deuda), cuentas Brevo/Google/Mercado Pago, origen de datos a importar (D12), pentest externo, backups con claves age.
3. Confirmar si el vidrio líquido se retira (Épica 26-D); por ahora se conserva.
4. Usar el restablecimiento gratis cuando el semanal esté por agotarse (vence 10-dic).

## Próximos pasos de la célula
- Mergear #1140, T5 ya está; después release 30 (C1b ya en develop).
- Constancias: re-hacer C0, luego E1, V1, M1, R1, X1, N1, D1 y front.
- Permisos: attendance a SHADOW, platform, identity, notification, graduation, enrollment, evaluation...
- Diseño: pilotos por rol de E26-C con mockup aprobado cada uno.
- Producción: Issues E29 (#1195 a #1203), G7 pentest interno (plan), Sentry, bulkhead, E18.

## Reglas vigentes
- Numeración Flyway: siempre mayor al máximo de develop al mergear. Rangos: líder-5 V310-V319, líder-4 V320+, líder-2 V330+, líder-1 V350+, líder-3 V360+.
- Tope 3 workers por líder, 5 con Maven. Si hay 429, reanudar al renovarse la ventana.
- Coordinador puede poner `contract-break-approved` verificando el diff (ver 'Permisos delegados al Coordinador').
- Hora siempre en Buenos Aires (UTC-3).
