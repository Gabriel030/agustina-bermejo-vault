---
proyecto: agustina-bermejo-app
tipo: registro de decisiones
fecha: 2026-11-24 (Buenos Aires)
decidido por: Gabriel
---

# Decisiones de Gabriel (24-nov)

## Proceso de la célula
| Tema | Decisión |
|---|---|
| Ritmo | Se levanta el ritmo reducido: los líderes toman tareas del fondo de cola con spec o contrato. Se mantienen 4 workers por líder y 2 con Maven. |
| Merge de backends | El worker revisa su propio diff (regla 19) y activa solo `gh pr merge --squash --auto`, sin esperar el APROBADO del líder. Se mantienen las migraciones a mano por la cola #1393 y las dos revisiones en plata, contrato y seguridad. |
| Skill `spec-writing` | Se suma al repo (PR #1418). |
| Archivar | Sesiones viejas completadas se archivan por instrucción directa de Gabriel. |

## Seguridad y contrato
| Tema | Decisión |
|---|---|
| #1401 `refreshToken` fuera del cuerpo del login | No hay clientes no web que lo lean. `contract-break-approved` en #1403 (mergeado). |
| #1400 (24.7) y #1405 (mail compartido) | `contract-break-approved` autorizado tras verificar el diff. |
| Mail compartido de alumno y tutor (#1404) | Bloquear duplicados: se excluye la cuenta cuyo mail coincide con el del tutor (motivo `SHARED_EMAIL`). |
| E25 B2-S3 (#1406, V464) | EXCLUDE de aula y docente acotado a franjas de secciones ACTIVE; el flujo borrador → aprobación no cambia. |
| #1131 | Exención permanente documentada, sin permiso nuevo. |
| #919 CSP estricta | Se levanta la espera: líder-seguridad arranca el inventario. |

## Diseño y frontend (26-D, #1407)
| Tema | Decisión |
|---|---|
| D1 valores de `vl` | Se borran (quedan en git). |
| D2 `accent-2` | Alias a `brand`, sin cambio visual. |
| D3 skill de mockups | Se renombra a `mockup-direccion-b` (la skill local de Gabriel). |
| D4 a D6 | T5 como propuesta, baselines con prefijo `b-`, deshabilitado con tokens de contraste ≥ 3:1. |
| #1317 tablas y migas | Aprobadas: fade lateral en `ui/table.jsx` y migas colapsadas en «…» bajo `md`. |
| #1240 pestañas de Tomar asistencia | Aplanar a un nivel; mockup v2 en curso con los ajustes de `ux-advisor`. |

## Specs aceptadas (todas las recomendaciones)
| Spec | Resumen |
|---|---|
| #1193 `minGrade` de correlativas | Se aplica en las acciones de empezar y en el progreso curricular; solo hacia adelante; el mínimo vale para APPROVED y nota final; aprobada sin nota cuenta como cumplida; varios intentos, la mejor nota. No afecta la aprobación automática por ahora. |
| #1233 proyección de egreso | MEDIUM con `closed >= 2 \|\| approved >= 3`; si no converge en 40 períodos, NOT_PROJECTABLE con motivo nuevo `PROJECTION_HORIZON_EXCEEDED`. |
| #921 lista de espera | Corregir el aviso que promete reembolso (reembolso manual, épica aparte); 4 tipos de notificación propios; historial desde el archivo de auditoría; posición del alumno con mockup. |
| #1335/#1336 equivalencias | Marca «Equivalencia» en el mapa del alumno sin lista aparte; Subdirector sin acceso a Cargar/Anular; Administrativo ve por rol y se apaga ante 403; pasada de `ux-advisor` antes de A1 y E2. |

## Corrección de la spec 2.3 (proyección de egreso)
La fase 2.3 figura «Sin spec todavía» en el vault; el texto vive en el comentario de #1174. Ese texto tiene un error: el ejemplo numérico y el test de §6.2 dicen MEDIUM para 6 períodos cerrados y 18 aprobadas, pero su propia regla da HIGH. Corrección: en el ejemplo, «confianza MEDIUM» pasa a HIGH; en §6.2, «(rango [6, 8], MEDIUM)» pasa a «(rango [6, 8], HIGH, año 2029)»; la definición de confianza sigue lo decidido en #1233 D1. El código y `paceFromHistoryDrivesPeriodsWhenStudentHasEnoughHistory` están bien.

## Pendiente de Gabriel
- V431 (borra grants de dinero de roles no-Director): confirmar con el Director.
- Ventana de despliegue del release 30 (app parada y backup previo a V285).
- Borrar la rama remota `release/30` (el push desde la sesión fue rechazado con 403).
- Merge de #1418 (skill `spec-writing`).
- Proveedor para el tope global de rate limit del túnel F6, requisitos GlitchTip y #933 (Brevo apagado).
- Servidor y dominio, cuentas Brevo/Google/Mercado Pago, origen de datos, texto legal para abogado, pentest externo.
