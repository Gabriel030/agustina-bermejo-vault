---
proyecto: agustina-bermejo-app
tipo: registro de decisiones
fecha: 2026-11-22 (12:00 hs Buenos Aires)
decidido por: Gabriel
---

# Decisiones de Gabriel (22-nov, mediodía)

## Decisiones
| Tema | Decisión |
|---|---|
| Mockups 26-C: Administrativo, Director, Docente, Platform admin | Aprobados. Se codifican por líder-3. |
| "Pedir documentación" en el Administrativo | No expresado por Gabriel; se deja afuera (recomendación del Coordinador). Si lo quiere, avisa. |
| ux-advisor | Revisión manual, marcada "sin ux-advisor" (mismo criterio que el piloto Alumno). |
| Billing monetario B1 #1252 (V382) y B2 #1253 (V383) | Se migran a la grilla, todos los permisos sensibles. Billing queda en LEGACY hasta resolver #1254. |

## Estado de la migración de permisos (#1108), 22-nov
- Migrados a la grilla (LEGACY): avisos/auditoría, dataimport, attendance, platform, identity, notification, graduation (V334), enrollment (V335), evaluation (V336), academicstructure (V338), billing A1 (V380) y A2 (V381).
- Academicrecord: nada que migrar.
- Pendientes: billing B1/B2, constancias #1103 (después de cada merge de líder-5), PR de cierre de la tanda, #1254 (lógica por rol Director real en billing).

## Rangos de migración
líder-5 V340-V349, líder-1 V350+, líder-3 V360+ (V361 reservada P3, V362 libre), líder-4 V370+, líder-2 billing V380-V389.

## Pendiente de Gabriel
Checklist de producción (servidor y dominio, registro de imágenes, abogado, cuentas Brevo/Google/Mercado Pago, origen de datos a importar, pentest externo, claves age); retiro del vidrio líquido (26-D); `git push` en sesiones que lo pidan; reseteo semanal gratis antes del 10-dic.
