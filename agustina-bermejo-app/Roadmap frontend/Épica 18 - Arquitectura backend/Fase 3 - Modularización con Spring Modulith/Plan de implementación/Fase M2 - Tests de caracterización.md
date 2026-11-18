---
proyecto: agustina-bermejo-app
tipo: spec de fase
estado: diseñada, no implementada
---

# Fase M2 — Tests de caracterización

Parte de [[Plan de implementación - Modularización]] (ola 1). **Seis paquetes de trabajo
en paralelo**, uno por proceso del recorrido funcional: M2.P1 a M2.P6. Cada agente lee
este documento entero y trabaja solo su sección.

## Depende de

- [[Fase M0 - Fundaciones de Spring Modulith]] mergeada (para partir del mismo `develop`).
- **Queda sin resolver al terminar:** nada. Los tests quedan como red de seguridad de las
  olas 2 a 4 y después siguen como tests de regresión normales.

## Archivos propios

Cada paquete crea **solo archivos nuevos** en
`backend/src/test/java/com/red_escuela/backend/characterization/<proceso>/` y, si hace
falta, fixtures nuevos en `src/test/resources/characterization/<proceso>/`. No modifica
nada existente. Si necesita un builder de datos compartido, lo crea dentro de su carpeta,
nunca en un lugar común.

## Qué resuelve (funcional)

El refactor toca unos 3.500 puntos de acceso entre módulos, con 140 archivos de test
para 1.134 de código. Estos tests fijan **qué hace hoy el sistema**, de punta a punta y a
nivel HTTP, en los flujos que le importan a un instituto. Si un agente de las olas 2 a 4
cambia un comportamiento sin querer, un test de esta fase falla.

Un test de caracterización **no juzga** si el comportamiento es correcto: lo describe. Si
al escribirlo aparece algo que parece un error, se escribe el test con el comportamiento
actual, se anota en la descripción del PR y se avisa a la sesión de Roadmap.

## Patrón de diseño usado

No aplica un patrón de diseño de código. Es **characterization testing** (Michael
Feathers): tests sobre código existente que capturan su comportamiento observable antes
de cambiar su estructura.

## Forma de cada test

- `@SpringBootTest` sobre `AbstractIntegrationTest` (Postgres con Testcontainers), con
  llamadas HTTP (MockMvc o `TestRestTemplate`) y asserts sobre la respuesta **y** sobre
  el estado resultante en las tablas de todos los módulos involucrados.
- Usuarios autenticados con los roles reales.
- Un test por flujo, con nombre que describe el flujo de negocio, en inglés.
- Ver `docs/context/testing.md` para la base de tests de integración.

## M2.P1 — Acceso y cuenta (identity)

- Login con usuario y contraseña; bloqueo tras N intentos fallidos.
- Recuperación de contraseña: pedir código, verificar, cambiar.
- Alta de personal por un administrativo, con la regla de qué rol puede crear qué rol.
- Perfil propio: editar datos y cambiar contraseña.

## M2.P2 — Captación e inscripción

- Aspirante se registra, solicita alta en una carrera con pago de matrícula por
  comprobante, el administrativo aprueba el comprobante y el preceptor aprueba la
  solicitud. Estado final: alumno con `ProgramEnrollment` activa y factura de matrícula
  pagada.
- Inscripción a un curso con cupo; inscripción con el cupo lleno, que entra a lista de
  espera.
- Rechazo de solicitud con motivo.

## M2.P3 — Organización académica

- Crear materia, aprobarla como director y agregarla a un plan.
- Crear comisión. Estado final: comisión creada **y** borrador de configuración de
  evaluación creado (hoy lo hace `SubjectSectionService` llamando a evaluation; M5 lo
  cambia por un evento).
- Crear curso con precio. Estado final: curso **y** su revisión de precio en billing.

## M2.P4 — Cursada y evaluación

- Docente toma asistencia; un pedido de cambio de asistencia aprobado por el preceptor
  recalcula el porcentaje.
- Riesgo de quedar libre con máximo de inasistencias configurado.
- Docente carga parciales; el alumno queda regular; después rinde el final y aprueba.
  Estado final: materia aprobada, nota final y **pedido de egreso automático creado**
  cuando completa la carrera (hoy lo hace `GradeItemService` llamando a graduation).
- Configuración de evaluación: borrador, envío y aprobación del director, con la
  notificación al docente.

## M2.P5 — Cobranza y finanzas

- Generación de facturas de una inscripción; beca porcentual aplicada.
- Recargo por mora con el job, con fecha controlada.
- **Pago que levanta la suspensión:** alumno suspendido por mora paga y queda habilitado
  **en la misma respuesta** (hoy es síncrono, `RegisterPaymentService`, líneas ~116-141).
  Es el test más importante de la fase.
- Pago por Mercado Pago vía webhook simulado, con la firma válida.
- Nota de crédito e imputación.
- Baja de una inscripción con su efecto en facturas y créditos.
- Tablero financiero y lista de deudores con datos conocidos.

## M2.P6 — Excepciones y egreso

- Solicitud de excepción por preceptor y aprobación del director.
- Pedido de egreso: verificación de deuda por administrativo y aprobación del director.
  Estado final: matrícula `COMPLETED` y notificación.
- Egreso bloqueado por una factura impaga (regla: bloquea cualquier impaga, vencida o no).

## Migración

Ninguna.

## Verificación

- [ ] Los tests nuevos pasan contra `develop` **sin tocar código de `main`**.
- [ ] Cada PR lista los flujos cubiertos y cualquier comportamiento sospechoso encontrado.
- [ ] Tiempo agregado al build reportado en el PR: si un proceso suma más de 2 minutos,
      revisar si se pueden compartir contenedores.
