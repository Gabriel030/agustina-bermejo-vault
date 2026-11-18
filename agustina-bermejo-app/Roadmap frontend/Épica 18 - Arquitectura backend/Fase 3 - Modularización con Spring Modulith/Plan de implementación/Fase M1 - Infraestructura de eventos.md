---
proyecto: agustina-bermejo-app
tipo: spec de fase
estado: diseñada, no implementada
---

# Fase M1 — Infraestructura de eventos

Parte de [[Plan de implementación - Modularización]] (ola 1, en paralelo con M2 y F0).
Leer sus "Convenciones de paralelización" y la tabla de mecanismos de comunicación.

> **Actualización 2026-10-07 (D-178).** Gabriel aprobó que la Fase V2-00c del Motor de facturación v2 introduzca el registro persistente de eventos de Spring Modulith como etapa de post-procesamiento. Eso adelanta casi todo este documento (dependencia, tabla `event_publication` en V90, executor con MDC, reintento, limpieza, métricas y la conversión de los eventos de email de identity), con dos cambios: starter `spring-modulith-starter-jdbc` en lugar de `-jpa`, y la regla 8 pasa a permitir `@ApplicationModuleListener` en los listeners de post de billing (a confirmar por Gabriel). Diseño vigente en [[Fase V2-00 - Registro de decisiones y validaciones de configuración]] ("Pipeline y registro de eventos"); qué queda de M1, en [[Fase 3 en paralelo con Motor de facturación v2]].

## Depende de

- [[Fase M0 - Fundaciones de Spring Modulith]] mergeada.
- **Queda sin resolver al terminar:** los eventos de negocio existentes siguen donde están
  y siguen llevando entidades. M3 los muda al módulo que los publica y los pasa a ids.
  Esta fase solo deja lista la infraestructura y migra **un** caso real, el email.

## Archivos propios

`backend/pom.xml`; `application*.properties`; `shared/event/` (nuevo);
`config/` (executor y decorator); la migración Flyway de esta fase;
`identity/service/IdentityEmailDispatcher.java` y los eventos de email de identity; un
test de arquitectura nuevo en `src/test/.../architecture/`.

## Qué resuelve (funcional)

- **Hoy un email se pierde si falla el SMTP.** `IdentityEmailDispatcher` escucha
  después del commit y no reintenta, así que si Brevo no responde, el código de
  recuperación de contraseña o de verificación de email no llega nunca. Con el registro de
  eventos, el envío queda guardado como pendiente y se reintenta.
- **Deja lista la infraestructura** para que M3 y M5 publiquen eventos sin decidir cada
  vez cómo.
- **Que lo async se pueda monitorear:** que un evento procesado en otro hilo conserve el
  `requestId`, que sepamos cuántos eventos están pendientes y que una falla genere una
  alerta.

Criterios de aceptación:

- Dado un pedido de recuperación de contraseña con el SMTP caído, cuando se confirma la
  transacción, entonces queda una fila en `event_publication` sin completar. Cuando el
  SMTP vuelve y se reintenta (al reiniciar, o con el reintento programado), el email sale
  y la fila queda completada.
- Dado un evento async, cuando el listener loguea, entonces el log tiene el mismo
  `requestId` y `userId` que el request original y el `correlationId` del evento.
- Dado un evento reintentado al reiniciar la app (sin request de origen), entonces el log
  tiene el `correlationId` del evento.
- Dadas publicaciones incompletas con más de N minutos, entonces la métrica
  `modulith.events.incomplete` lo muestra en `/actuator/prometheus` y hay una regla de
  alerta documentada para Grafana.
- Dado un `@ApplicationModuleListener` en los paquetes de billing o enrollment, cuando
  corre `verify`, entonces falla: plata e inscripción no se procesan async.

## Patrón de diseño usado

- **Transactional Outbox** con el Event Publication Registry de Spring Modulith. El
  evento se guarda en la misma transacción que el cambio de negocio y se entrega después
  del commit, con reintento. Implementa la decisión ya tomada de "Outbox para
  notificaciones", sin escribir el mecanismo a mano.
- **Decorator** (GoF) para el `TaskDecorator` que copia el MDC del hilo del request al
  hilo del listener.

## Cambios

1. `spring-modulith-starter-jpa` (persistencia del registro en Postgres) y
   `spring-modulith-events-api`.
2. **Tabla del registro:** migración Flyway con el DDL de `event_publication` para la
   versión de Spring Modulith usada. Copiarlo del schema que trae el jar, no inventarlo.
   El proyecto usa `ddl-auto=validate`, así que Spring no la crea solo.
3. **Tipo base de evento** en `shared/event/`:

```java
public interface DomainEvent {
    String correlationId();
    Instant occurredAt();
}
```

   Y un `CorrelationIds.current()` que toma el `requestId` del MDC, o genera uno nuevo si
   no hay request (jobs).
4. **Executor** para los listeners async: `ThreadPoolTaskExecutor` con un `TaskDecorator`
   que copia el MDC (`requestId`, `userId`) y agrega el `correlationId` del evento cuando
   el listener lo recibe. `@EnableAsync` en un `@Configuration` de `config/`.
5. **Propiedades:**
   - `spring.modulith.events.republish-outstanding-events-on-restart=true`;
   - política de limpieza de publicaciones completadas (borrar las de más de 30 días con
     un job con ShedLock, o la opción que ofrezca la versión);
   - reintento periódico de incompletas: un job con ShedLock que llama a
     `IncompleteEventPublications.resubmitIncompletePublicationsOlderThan(...)`.
6. **Métricas:** gauge de publicaciones incompletas y de la más vieja, registrado con
   Micrometer. Documentar la regla de alerta en la spec de dashboards y alertas de la
   Épica 17.
7. **Primer caso real:** los eventos de email de identity pasan a `DomainEvent` con ids
   y datos planos, y `IdentityEmailDispatcher` pasa de `@TransactionalEventListener` a
   `@ApplicationModuleListener`.
8. **Regla de arquitectura:** ningún método anotado con `@ApplicationModuleListener` o
   `@Async` en clases de `billing..` o `enrollment..`.

## Migración

`V{N}__event_publication.sql` con el DDL del registro.

## Tests

- Integración: con el `EmailService` mockeado para fallar, un pedido de recuperación deja
  la publicación incompleta. Con el mock arreglado y `resubmit`, se completa. Usar la API
  `Scenario` de `spring-modulith-starter-test`.
- MDC: un listener de prueba captura el MDC y verifica `requestId`, `userId` y
  `correlationId`.
- La regla de arquitectura falla con un listener async de prueba en un paquete `billing`
  de test.
- Los tests existentes de auth y verificación de email, en verde.

## Verificación

- [ ] `./mvnw -f backend/pom.xml verify` en verde.
- [ ] A mano: con el SMTP apagado, pedir recuperación de contraseña. Ver la fila en
      `event_publication`, prender el SMTP, reiniciar y ver el email enviado.
- [ ] El gauge aparece en `/actuator/prometheus`.
- [ ] `docs/context/modules.md`: M0 es su dueño, así que esta fase **no** lo edita. Deja
      en la descripción del PR el texto a agregar sobre cómo publicar un evento async, y M6
      lo incorpora.
