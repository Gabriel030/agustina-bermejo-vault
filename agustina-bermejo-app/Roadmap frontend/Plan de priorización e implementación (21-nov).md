---
proyecto: agustina-bermejo-app
tipo: plan de priorización
fecha: 2026-11-21
base: relevamiento de 4 agentes contra origin/develop (9d1f1dd9, última migración V274; master V269)
estado: borrador para aprobación de Gabriel
---

# Plan de priorización e implementación (21-nov)

Objetivo: dejar todo al 100 %. Criterio: primero lo que protege a los usuarios reales y lo que no depende de decisiones ni servidor; después lo que sí depende; al final lo deseable; fuera del primer despliegue lo que depende de facturación.

El Tablero de control (14-nov) está desactualizado: E23, E31, E32, E33, E29 y E6 avanzaron más de lo que dice; `docs/security/plan-produccion.md` dice que la cookie HttpOnly no está implementada y sí lo está.

## P0 - En curso con la célula

| Ticket | Líder |
|---|---|
| #1083 certificados, firmantes, constancias, trámites (S0 #1109, S1 V279, pantalla Firmantes #1114, bloque constancias V280-V284) | líder-1 |
| #1108 Roles y permisos (G1 mergeado, G2 en curso desde V285) | líder-2 |
| #1101 Modificar horario (B1a ahora, B1b notificaciones después) | líder-2 |
| #1088 Inicio del personal, #1099 Calendario (V286), #1100 Auditoría | líder-3 |

## P1 - Antes del primer despliegue, sin servidor ni decisiones

| Bloque | Paquetes | Tam. | Maven | Dueño sugerido |
|---|---|---|---|---|
| Seguridad (E24) | Cerrar hallazgos abiertos A4/B1 (#955), A7 (#991); 24.3b circuit breaker MP y Brevo; G5/G6 matriz de autorización | M, M, S | sí | líder-2 |
| Rendimiento | E33.3 índice `subject_section_enrollment(program_section_id,status)`; E31 cascadas de `/me` y duplicados del Director; presupuestos y `check_budget` en CI | S, M, S | E33.3 sí; E31 no | líder-3 |
| E29 sin servidor | A6/H1 recarga por versión nueva; E3-E9 huecos de primeros días; F1-F5/F7 rendimiento; J1-J4 integridad | S, M c/u | mixto | líder-3 |
| Observabilidad | F6 Sentry back y front con DSN vacío por defecto (respetar CSP connect-src) | M | sí | líder-2 |
| Certificados | E21 F4/F5 editor de plantilla e imágenes; Mis certificados; E23 endpoint de excepción, front de excepciones y de configuración | L, M, S, M, M | back S sí | líder-1 |
| Académico | E5 5.6 Novedades y deep-link; E19-04 catálogo sin precios; E2 2.3 proyección de egreso | S, S, M | 2.3 y E19-04 sí | líder-3 |
| Comunicación masiva | Fase 4 `wa.me`; smoke real de correo | M, S | no | líder-3 |

## P2 - Dependen de servidor o de decisiones de Gabriel

A2 proveedor y dominio; A4 registro y deploy automatizado; B3-B5 monitoreo en vivo y simulacro de restauración; C4 texto legal (abogado); I1 Brevo; I2/I3 Mercado Pago real; D12 conversor (origen de datos); D13 ensayo de importación; D6 egreso importado; claves age para backups; 24.6a pentest interno sobre staging; 24.7 remediación; E30 CSP con nonce en Report-Only (decidir antes cómo sacar index.html del precache); 24.6b pentest externo antes de vender.

## P3 - Deseable, después del primer despliegue (o en tandas si sobra capacidad)

E26-B migración de pantallas por tandas (120 archivos con gradient, 20 con blur, 209 GlassCard); E10 10.0; E7 7.4; E3 Fase 6; E2 2.4 mapa curricular; E22 22.7 a 22.14; E18 modularización por módulo tras cerrar E22; E32; E25 A2/A5/B2; E17 F2/F3 Grafana Cloud.

## P4 - Fuera del primer despliegue (dependen de facturación)

E20 AFIP (diferida por Gabriel el 21-nov), E12 y E13 campañas (diferidas por Gabriel el 21-nov), E27 billing, E19-05/06, E18 motor v2 restante, E14, E15, E16.

## Descartado

Asistencia por token o QR: descartada por Gabriel el 21-nov; se eliminaron sus dos specs del vault (recuperables desde git).

## Reglas de ejecución

- Tope global 5 workers y 2 con Maven; el extra es solo frontend.
- Coordinador asigna números de migración (V275-V284 líder-1, V285 líder-2 G2, V286 líder-3 #1099-C2; nuevas desde V287).
- E22 y E18 modularización no corren en paralelo sobre el mismo módulo; la etapa 3 de reorganización exige ventana sin PRs.
- E31 y E25-A tocan las mismas pantallas; E32 y E33 comparten seed y `perf/`.
- Cadencia de release según CLAUDE.md (15 PRs o 5 al cierre de jornada).

## Decisiones de Gabriel (21-nov)

1. Facturación apagada en el primer despliegue: confirmado. Sale P4.
2. E22 (22.7 a 22.14) y E18 modularización (P1 a P13, sin billing, que va último) **antes del release**: decidido por Gabriel contra la recomendación. Consecuencia: compite por los 2 puestos de Maven; se hacen en serie por módulo, empezando por identity (22.7 y 22.8), y cada módulo cierra E22 antes que su modularización. Motor v2 y etapa 3 de reorganización quedan fuera (billing apagado, requiere ventana sin PRs).
3. E26-B **antes del primer despliegue**: decidido contra la recomendación. Se hace en tandas de frontend (no usa Maven) con los puestos extra de frontend, empezando por P0 y las pantallas de mayor uso.
4. E10 10.0 se absorbe en #1088 (Inicio del personal): confirmado.

Nota (21-nov): Gabriel reconoce que la modularización de E18 no es lo más importante; se adelanta solo lo que no compita por Maven con seguridad, #1108 y #1101, y va al final de la cola de líder-2.

## Asignación resultante

| Líder | Bloques |
|---|---|
| líder-1 | #1083 completo, E21 F4/F5, Mis certificados, E23 (excepción, configuración) |
| líder-2 | #1108, #1101, seguridad E24 (hallazgos abiertos, 24.3b, G5/G6), Sentry, luego E22 identity y modularización en serie |
| líder-3 | #1088 (+10.0), #1099, #1100, E31, E33.3, E26-B por tandas, E5 5.6, E19-04, E2 2.3, comunicación masiva Fase 4 |

Si la cola de planificación crece, abrir líder-4.

## Pendiente de confirmar

Comunicación masiva Fases 1-3 y 5 están implementadas aunque la spec figuraba como borrador P1-P9; confirmar que las preguntas fueron respondidas.
