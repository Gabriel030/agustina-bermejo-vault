---
proyecto: agustina-bermejo-app
tipo: spec de fase
estado: diseñada, no implementada
---

# Fase F1 — Front por módulo

Parte de [[Plan de implementación - Modularización]] (ola 3, en paralelo con M4 y M5).
**Diez paquetes de trabajo en paralelo**, uno por carpeta de
[[Fase F0 - Estructura base del front]]: F1.identity, F1.academic-structure,
F1.enrollment, F1.attendance, F1.evaluation, F1.billing, F1.graduation,
F1.announcements, F1.notifications y F1.workspace (este último va **al final**, después
de los otros nueve).

## Depende de

- F0 mergeada.
- **Fase 1 de la épica:** 18.4 y 18.5 cambian páginas de billing, asistencia y catálogo
  (`formatMoney`, `...Percent`). Tienen que estar mergeadas antes de mover esas páginas,
  para no chocar.
- **Queda sin resolver al terminar:** nada. M6 pone la regla de límites en `error`.

## Archivos propios

`frontend/src/features/<módulo>/` completo, más **borrar** de `pages/`, `hooks/` y
`components/<rol>/` los archivos que se mudan. Si un hook por rol mezcla módulos
(`useAlumno.js`, `useDocente.js`, `useDirector.js`), cada agente **copia** a su módulo
solo las funciones de su módulo y no borra el archivo original. F1.workspace borra los
hooks por rol cuando ya no los usa nadie.

## Qué resuelve (funcional)

Nada visible: mismas pantallas, rutas y comportamiento. Para quien desarrolla:
- cuando algo falla en cobranza, todo lo de cobranza del front está en `features/billing/`,
  igual que en el backend;
- un agente puede trabajar en un módulo sin cargar el resto del front.

Criterios de aceptación:

- Dado el módulo, entonces sus páginas, componentes, hooks y llamadas HTTP están en
  `features/<módulo>/`, y sus rutas en su `routes.jsx`.
- Dada la regla de límites, entonces el módulo no genera warnings.
- Dados los tests del front que se mudan con sus archivos, entonces pasan sin cambios en
  lo que verifican.

## Patrón de diseño usado

Feature folders, el mismo que [[Fase F0 - Estructura base del front]] (reutiliza tal cual).
Las llamadas HTTP de cada módulo pasan a su `api.js` sobre el `api/client.js` compartido
(**Facade** por módulo, el equivalente front de la API de M4).

## Asignación inicial

Basada en los nombres de archivo de `develop` `089e0ae`. El agente la confirma mirando
qué endpoints usa cada archivo. Si una página usa varios módulos, va a `workspace`.

| Paquete | Archivos |
|---|---|
| F1.identity | `Login`, `Registrarse`, `ForgotPassword`, `VerificacionEmail`, `features/gestion-personas/*` (renombrar) |
| F1.academic-structure | `features/gestion-academica/*`, `features/oferta-academica/*` (renombrar) |
| F1.enrollment | `Catalogo`, `DetalleCarrera`, `DetalleCurso`, `InscripcionCarrera`, `InscripcionCurso`, `DetalleSolicitud`, `components/catalogo/*` (salvo `BankAccountDetails` → billing), `hooks/useCatalogo`, `DirectorAprobacionesExcepciones`, `DirectorExcepcionDetalle`, `components/alumno/InscripcionMaterias` |
| F1.attendance | `DocenteTomarAsistencia`, `AdministrativoSolicitudesAsistencia`, `components/alumno/SeccionAsistencia`, `TabAsistencia`, `hooks/useDocenteAsistencia`, `hooks/useSolicitudesAsistencia` |
| F1.evaluation | `DirectorEsquemasEvaluacion`, `DocenteConfiguracionEvaluacion`, `DirectorAprobacionesConfigEvaluacion`, `DirectorRevisarConfiguracion`, `PreceptorMesaExamen`, `components/alumno/TabNotas`, `TabMesasDeExamen`, `hooks/useMesasDeExamen` |
| F1.billing | `AlumnoPagos`, `AlumnoPagoDetalle`, `AlumnoPagarSeleccion`, `AlumnoPagarTransferencia`, `AlumnoPagarOnline`, `AlumnoPagoEstado`, `AdministrativoFacturacion`, `DirectorFinanciero`, `components/alumno/AmountBreakdown`, `InvoiceSummary`, `components/catalogo/BankAccountDetails`, `hooks/useBilling` |
| F1.graduation | `DirectorAprobacionesEgresos`, `DirectorEgresoDetalle` |
| F1.announcements | `features/avisos/*` (renombrar), `hooks/useNovedades` |
| F1.notifications | `hooks/useNotifications` y la campanita |
| F1.workspace (al final) | `AlumnoInicio`, `AlumnoMisCarreras`, `AlumnoMateriaDetalle`, `DirectorAprobaciones`, `DocenteMisComisiones`, `components/director/BandejaTramites`, y lo que quede de `components/alumno` que combine módulos. Borra `useAlumno`, `useDocente` y `useDirector` cuando ya no tengan usos |

Quedan compartidos: `NoAutorizado`, `Placeholder`, `CargaInicial`, `hooks/useBreadcrumb`,
`useOrdenamiento`, `useSlidingIndicator`, y componentes genéricos como
`SortableColumnHeader`, `AnioColumnFilter`, `EstadoColumnFilter` y `Paginador` si los usa
más de un módulo.

## Migración

No aplica.

## Tests

- Los tests existentes se mudan junto con su archivo y siguen pasando.
- Lint del módulo sin warnings de límites.

## Verificación

- [ ] `npm --prefix frontend run lint`, `test` y `build` en verde.
- [ ] A mano: recorrer las pantallas del módulo con los usuarios `.demo` del rol que
      corresponda.
- [ ] `git diff -M --stat`: los movimientos aparecen como renombres, no como archivos
      nuevos con contenido cambiado.
