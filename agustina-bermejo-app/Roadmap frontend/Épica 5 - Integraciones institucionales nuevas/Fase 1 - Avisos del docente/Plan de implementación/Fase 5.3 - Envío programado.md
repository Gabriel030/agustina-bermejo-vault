---
proyecto: agustina-bermejo-app
tipo: spec por feature
fase: 5.3
estado: diseñado, no implementado
---

# Fase 5.3 — Envío programado

## Depende de

[[Fase 5.0 - Zona horaria explícita]] — **bloqueante**. Sin zona fija, la hora a la que
sale un aviso depende de dónde corra el proceso.
[[Fase 5.1 - Núcleo de avisos]] y [[Fase 5.2 - Segmentación de destinatarios]].

Esta fase **mueve** la resolución del segmento: deja de pasar al publicar y pasa a ocurrir
en el momento del envío.

**Queda sin resolver al terminar**: no hay envío recurrente («todos los lunes»), ni
borrador sin fecha. Un aviso o sale ahora o tiene fecha y hora concretas.

## Flujos de usuario (spec funcional)

### El Docente programa un aviso

1. Escribe el aviso como siempre y en «¿Cuándo se envía?» elige **Programar…**.
2. Pone fecha y hora. La pantalla le confirma en palabras: *«Se envía el martes 30 de
   septiembre a las 08:00 (UTC−3). El grupo de destinatarios se calcula recién en ese
   momento.»*
3. El aviso queda listado como **Programado**. Nadie lo recibió todavía.

### El Docente corrige un aviso programado

Puede cambiar todo, **incluidos los destinatarios**, y **no se notifica a nadie** —
todavía no hay a quién re-notificar. Es la asimetría deliberada con el aviso ya enviado,
donde los destinatarios quedan de solo lectura y guardar sí re-notifica.

### El Docente cancela el envío

El aviso se elimina. Como nadie lo recibió, **no queda rastro para los alumnos**: el
diálogo lo dice con esas palabras, distinto del borrado de un aviso ya enviado.

### Llega la hora

Un job resuelve el segmento **en ese momento**, congela la lista de destinatarios, marca
el aviso como enviado y dispara las notificaciones.

### Por qué el segmento se resuelve al enviar y no al programar

Si programás el lunes «a los que desaprobaron el segundo parcial» y seguís corrigiendo
hasta el viernes, la lista calculada el lunes está mal. Resolver al enviar es la única
opción correcta. La contrapartida es que el conteo que ve el docente al programar es una
**estimación**, y la pantalla lo dice en tres lugares distintos.

### Criterios de aceptación

- **Dado** un aviso programado, **cuando** un alumno pide sus novedades antes de la hora,
  **entonces** no lo ve.
- **Dado** un aviso programado para las 08:00, **cuando** el backend corre con `TZ=UTC`,
  **entonces** igual sale a las 08:00 de Argentina.
- **Dado** un aviso programado a un segmento, **cuando** llega la hora y las notas
  cambiaron, **entonces** la lista de destinatarios es la del momento del envío.
- **Dado** un aviso programado, **cuando** el docente lo edita, **entonces** nadie recibe
  notificación y los destinatarios se pueden cambiar.
- **Dado** un aviso ya enviado, **cuando** el docente lo edita, **entonces** los
  destinatarios son de solo lectura y **los mismos** vuelven a recibir la notificación.
- **Dado** un aviso programado, **cuando** el docente cancela el envío, **entonces** se
  elimina y no queda ninguna notificación.
- **Dado** un aviso cuyo segmento queda vacío al momento del envío, **cuando** corre el
  job, **entonces** el aviso se marca como enviado a cero personas y se loguea en `WARN`,
  no se reintenta ni se borra.
- **Dado** un segmento que hoy no alcanza a nadie, **cuando** el docente lo **programa**,
  **entonces** se acepta igual (a diferencia de publicar de inmediato, que da 400): es el
  caso central de la fase — «los que desaprueben el 2° parcial», programado antes de
  corregir. Rechazarlo contradiría que el segmento se resuelve al enviar.
- **Dado** que el job se cae a mitad de una tanda, **cuando** vuelve a correr,
  **entonces** no reenvía los que ya salieron.

## Patrón de diseño usado

**State** — `AnnouncementStatus` (`SCHEDULED` → `SENT`) no es una etiqueta decorativa: de
ella dependen qué campos son editables, si editar notifica, qué dice el diálogo de borrado
y si el aviso aparece en el feed. Las transiciones viven en métodos de la entidad
(`markAsSent`), no en un service que setea el campo desde afuera — así el invariante «un
aviso enviado no vuelve a programado» es imposible de violar.

**Reutiliza el Domain Event de [[Fase 5.1 - Núcleo de avisos]]** tal cual: el job publica
el mismo `AnnouncementPublishedEvent`. El envío programado no es un canal nuevo, es el
mismo envío disparado por un reloj en vez de por un click. Que sea el mismo evento es lo
que garantiza que el aviso programado y el inmediato se comporten igual.

**Reutiliza los `AudienceResolver` de [[Fase 5.2 - Segmentación de destinatarios]]** sin
cambios — es el mismo Strategy, invocado desde el job en vez de desde el use case.

## Entidades — lo que se agrega

```java
// en Announcement
@Enumerated(EnumType.STRING)
@Column(name = "status", nullable = false)
private AnnouncementStatus status;

@Column(name = "scheduled_for")
private LocalDateTime scheduledFor;

@Column(name = "sent_at")
private LocalDateTime sentAt;

public void markAsSent(LocalDateTime when) {
    if (this.status == AnnouncementStatus.SENT) {
        throw new AnnouncementAlreadySentException(this.id);
    }
    this.status = AnnouncementStatus.SENT;
    this.sentAt = when;
}
```

```java
public enum AnnouncementStatus { SCHEDULED, SENT }
```

Solo dos estados. **No hay `DRAFT`**: un borrador sin fecha es otra feature (guardar sin
compromiso de envío) y no se pidió. Que el enum tenga exactamente los estados que existen
evita el clásico «estado que nadie sabe cuándo se usa».

«Ya no se muestra» **no es un estado**: es un aviso `SENT` con `expiresAt` en el pasado.
Derivarlo en vez de guardarlo evita tener que correr un job que marque avisos como
vencidos, y evita que el estado guardado y la fecha se contradigan.

## Servicios de dominio

```java
@Component
class ScheduledAnnouncementDispatchJob {
    @Scheduled(cron = "0 */5 * * * *")
    void dispatchDue() {
        // 1. buscar SCHEDULED con scheduledFor <= now
        // 2. por cada uno, en su propia transacción:
        //    a. resolver el segmento AHORA
        //    b. persistir AnnouncementRecipient
        //    c. entidad.markAsSent(now)
        //    d. publicar AnnouncementPublishedEvent
        // 3. dejar rastro en BatchExecutionLog
    }
}
```

**Cada aviso en su propia transacción**, no toda la tanda en una: si el aviso número 3
falla, los 1 y 2 ya salieron y el 4 tiene que salir igual. Con una transacción única, un
error deja a todos sin enviar y el reintento duplica los que sí habían salido.

**Grano de 5 minutos**, no diario. Los 4 jobs `@Scheduled` que ya existen
(`0 0 8 * * *`, `0 0 3 * * *`, etc.) son diarios porque barren vencimientos; este tiene
que disparar cerca de la hora pedida. Cinco minutos es el compromiso entre precisión y
carga: el formulario debería redondear la hora elegida a múltiplos de 5 para que no haya
sorpresa.

**Idempotencia**: la condición de búsqueda es `status = SCHEDULED`, y `markAsSent` lanza
si ya está enviado. Con `@Version` en la entidad, dos corridas simultáneas no pueden
enviar el mismo aviso dos veces.

**Rastro**: usar `BatchExecutionLog` (`billing/entity`, ya existente y ya usado por los
otros sweeps) para que cada corrida deje registro. No inventar otra tabla de log.

## Repositorios / excepciones

```java
List<Announcement> findByStatusAndScheduledForLessThanEqual(AnnouncementStatus status, LocalDateTime now);
```

- `AnnouncementAlreadySentException` → 409 (también al intentar reprogramar uno ya enviado)
- `ScheduledDateInThePastException` → 400, al crear o editar con una fecha ya pasada
- `CannotChangeAudienceOfSentAnnouncementException` → 409

`UpdateAnnouncementCommand`/`UpdateAnnouncementRequest` ganan `scheduledFor` y `audience`:
sin eso no hay forma de cumplir «editar un programado permite cambiar los destinatarios».

## Endpoints

No hay endpoints nuevos. Cambian dos contratos:

- `POST .../announcements` acepta `scheduledFor` opcional. Sin él, el aviso nace `SENT`
  con `sentAt = now` (el comportamiento de la 5.1, intacto).
- `PUT /announcements/{id}` rechaza cambiar `audienceSpec` si el aviso está `SENT`.
- `DELETE /announcements/{id}` sigue igual, pero el frontend muestra un texto distinto
  según el estado.

`GET /me/announcements` filtra `status = SENT`, así que un programado nunca se filtra al
alumno.

## Migración

```sql
alter table announcement add column status varchar(16) not null default 'SENT';
alter table announcement add column scheduled_for timestamp;
alter table announcement add column sent_at timestamp;
alter table announcement alter column status drop default;

update announcement set sent_at = created_at where sent_at is null;

create index ix_announcement_due on announcement (status, scheduled_for)
    where status = 'SCHEDULED';
```

El índice es **parcial**: la consulta del job solo mira los programados, que van a ser una
fracción mínima de la tabla. Es el patrón de índice parcial de Postgres que
`docs/context/backend.md` ya menciona para reglas de tipo «solo un X activo por Y».

`sent_at` queda **nullable**, y el `update` solo rellena los avisos que ya existían (todos
enviados al crearse). Un aviso `SCHEDULED` por definición no tiene fecha de envío hasta que
el job lo manda, así que un `not null` haría imposible insertar un programado — el
invariante correcto es `status = SENT` ⟺ `sentAt != null`, y lo valida la entidad en el
mismo callback `@PrePersist`/`@PreUpdate` que ya chequea el XOR de las dos comisiones.
(La primera versión de esta spec pedía `set not null`; se corrigió al implementarla.)

## Observabilidad

Esta es la fase que **más** la necesita: es trabajo que ocurre sin nadie mirando.

- `INFO` por corrida: cuántos avisos vencidos encontró, cuántos envió, cuántos fallaron.
  Si son cero, no loguear — si no, el log se llena de ruido cada 5 minutos.
- `INFO` por aviso enviado: id, comisión, segmento, conteo resuelto, y **la diferencia
  contra el conteo estimado al programar** si cambió. Ese delta es la pregunta que
  siempre aparece: «lo programé para 8 y dice que salió a 6».
- `ERROR` por aviso que falla, con su id, sin cortar la tanda.
- `WARN` cuando un aviso sale a cero destinatarios.
- `BatchExecutionLog` por corrida.

## Tests

Regla de capas en `docs/context/testing.md`. **Excepción justificada**: el job se testea
desde Java y no desde Karate, porque hay que controlar el reloj y la transaccionalidad —
es el mismo criterio por el que `RateLimitingTest` y `EnrollmentConcurrencyTest` viven en
MockMvc. El contrato HTTP de los endpoints sí va en Karate.

Además, un test recorre el contexto y falla si cualquier método `@Scheduled` no declara
`zone`: la [[Fase 5.0 - Zona horaria explícita]] fijó la zona de los 4 jobs que existían,
pero nada garantizaba que un job nuevo la llevara — y en esta fase es justamente lo que
define a qué hora sale un aviso.

`*ServiceTest`:
- `markAsSent` sobre un aviso ya enviado lanza.
- Un aviso con `scheduledFor` en el pasado no se puede crear.
- Cambiar la audiencia de un aviso `SENT` lanza; de uno `SCHEDULED` no.

Del job (Java, por el control del reloj):
- El job envía un aviso vencido y no toca uno futuro.
- Dos corridas seguidas no envían dos veces el mismo aviso.
- Un aviso que falla no impide que se envíen los demás de la tanda.
- El segmento se resuelve al enviar: cambiar una nota entre programar y enviar cambia la
  lista de destinatarios.
Karate — contrato HTTP:
- `GET /me/announcements` no devuelve programados.
- Con `TZ=UTC` en el entorno, un aviso programado a las 08:00 sale a las 08:00 de
  Argentina — **este test es el que justifica la Fase 5.0** y no debería poder pasar sin
  ella.

## Alcance explícito

**Entra**: los dos estados, la fecha de envío, el job de 5 minutos, la resolución del
segmento al enviar, la asimetría de edición, cancelar el envío.

**No entra**: recurrencia; borrador sin fecha; reintento automático de un envío fallido
(queda `SCHEDULED` y sale en la corrida siguiente); avisar al docente de que su aviso
salió.

## Verificación

- `./mvnw test` y Karate en verde, con conteo real.
- Programar un aviso a 5 minutos vista y confirmar que sale, mirando el log de la corrida.
- Repetir con `TZ=UTC` para confirmar la Fase 5.0.
- Cambiar una nota entre programar y enviar, y confirmar que la lista congelada refleja el
  estado del envío y no el de la programación.
