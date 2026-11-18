---
proyecto: agustina-bermejo-app
tipo: spec por feature
fase: 5.0
estado: diseñado, no implementado
---

# Fase 5.0 — Zona horaria explícita en el backend

## Depende de

Nada. Es prerrequisito **bloqueante** de [[Fase 5.3 - Envío programado]] y conviene
hacerla antes que todo lo demás porque toca configuración global.

**Queda sin resolver al terminar**: la migración de `LocalDateTime` a `Instant`/
`OffsetDateTime` en las 137 clases que lo usan. Esta fase hace que el comportamiento sea
**determinístico y documentado**, no que el modelo sea correcto en sentido estricto.

## El problema, verificado

- `git grep -lE "ZoneId|OffsetDateTime|ZonedDateTime"` sobre `backend/src/main/java` de
  `origin/develop` devuelve **un solo archivo**, `identity/infrastructure/JwtService.java`,
  y usa `Instant` solo para el vencimiento del token.
- **137 archivos** usan `LocalDateTime`, que es fecha-hora **sin zona**.
- `application.properties` **no tiene ninguna propiedad de zona horaria**: no hay
  `spring.jackson.time-zone` ni `user.timezone`.

Consecuencia: `LocalDateTime.now()` toma la zona por defecto de la JVM. En una máquina de
desarrollo en Argentina da UTC−3 **por accidente**. En un container —y la Épica 6 es
justamente dockerizar— el default es UTC, y **todos los timestamps se corren 3 horas** sin
forma de detectarlo después, porque el dato guardado no dice en qué zona se escribió.

Hoy eso es un problema cosmético de visualización. **Con envío programado deja de serlo**:
los 4 jobs `@Scheduled` existentes corren con la zona de la JVM, así que la zona define
*a qué hora sale un aviso*. Un aviso programado para las 08:00 saldría a las 05:00.

## Flujo de usuario (spec funcional)

No hay pantalla. El usuario afectado es el Docente que programa un aviso y espera que
salga a la hora que puso, y el que lee «Creado 23/09/2026 14:32» y espera que sea la hora
de Argentina.

### Criterios de aceptación

- **Dado** el backend corriendo en un container con `TZ=UTC`, **cuando** se crea cualquier
  registro con `LocalDateTime.now()`, **entonces** el valor guardado es la hora de
  `America/Argentina/Buenos_Aires`, no UTC.
- **Dado** un job `@Scheduled(cron = "0 0 8 * * *")`, **cuando** corre, **entonces** lo
  hace a las 08:00 de Argentina independientemente de la zona del host.
- **Dado** cualquier endpoint que devuelva una fecha-hora, **cuando** el frontend la
  renderiza, **entonces** coincide con lo que muestra el backend en logs.

## Patrón de diseño usado

**Ninguno.** Esto es configuración, no diseño: forzar un patrón acá sería inventar
complejidad. Se declara explícito para que nadie busque uno.

La alternativa con patrón real —introducir un `Clock` inyectable y un `TimeProvider` de
dominio— **queda fuera de alcance** y anotada como opción futura: sería lo correcto para
poder testear el paso del tiempo sin `Thread.sleep`, pero implica tocar las 137 clases y
no es lo que esta épica necesita.

## Diseño técnico

Dos cambios, los dos en configuración:

1. **Zona por defecto de la JVM**, fijada al arrancar la aplicación:

```java
@PostConstruct
void setDefaultTimeZone() {
    TimeZone.setDefault(TimeZone.getTimeZone(ZoneId.of("America/Argentina/Buenos_Aires")));
}
```

Va en una clase de `config/`, no en `BackendApplication`. Afecta a `LocalDateTime.now()`,
a los cron de `@Scheduled` y a la serialización de Jackson de una sola vez.

2. **La zona como propiedad**, no hardcodeada:

```properties
app.timezone=America/Argentina/Buenos_Aires
spring.jackson.time-zone=${app.timezone}
```

Se elige una zona con nombre IANA y no un offset fijo (`-03:00`) a propósito: si Argentina
volviera a tener horario de verano, el offset cambia y el nombre sigue siendo correcto.

### Docker

El `Dockerfile` de la Épica 6, cuando exista, tiene que setear `TZ` a la misma zona. La
configuración de arriba lo cubre igual, pero tener las dos alineadas evita que los logs
del container y los datos de la base cuenten historias distintas.

## Repositorios / excepciones

Ninguno nuevo.

## Migración

Ninguna. **Ojo**: los datos ya escritos con la zona equivocada, si los hubiera, no se
corrigen — no hay forma de saber cuáles son. En desarrollo no importa; si esto llegara
a producción antes del arreglo, habría que decidir aparte.

## Observabilidad

Loguear la zona efectiva al arrancar, en `INFO`, una sola vez:
`Zona horaria de la aplicación: America/Argentina/Buenos_Aires (offset actual -03:00)`.
Es la línea que le permite a alguien de soporte descartar la zona como causa en treinta
segundos en vez de leer código.

## Tests

- Test de integración que fija `TZ=UTC` en el entorno y verifica que
  `LocalDateTime.now()` dentro del contexto de Spring devuelve la hora de Argentina.
- Test que verifica que la propiedad `app.timezone` se lee y no está hardcodeada.
- **No** se testea el cron: testear que un `@Scheduled` dispara a una hora concreta es
  caro y frágil; alcanza con el test de la zona por defecto, que es la causa raíz.

## Alcance explícito

**Entra**: fijar la zona por configuración, la propiedad, el log de arranque, los tests.

**No entra**: migrar `LocalDateTime` a `Instant`/`OffsetDateTime`; introducir un `Clock`
inyectable; corregir datos históricos; tocar el `Dockerfile` (es de la Épica 6).

## Verificación

- `./mvnw test` en verde.
- Levantar con `TZ=UTC ./mvnw spring-boot:run` y confirmar en el log de arranque que la
  zona efectiva es la de Argentina.
- Crear cualquier registro y verificar en la base que la hora guardada es la local.
