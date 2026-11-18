---
tipo: referencia-dev
estado: activo
---

# Usuarios de prueba — entorno local

Base de datos: `agustina_bermejo` (Docker `educacion-zona-oeste-de1472-postgres-1`)

## Contraseña de todos los usuarios demo

```
Demo1234!
```

Para resetear todas las contraseñas demo (si el hash cambió o la DB se reinició):

```bash
docker exec educacion-zona-oeste-de1472-postgres-1 psql -U postgres -d agustina_bermejo -c \
  "UPDATE person SET password = '\$2y\$10\$QK1B1E8HoqmUAEoi4U1lDuNJf67jpRolQVnjEo2kWDIZbLSjZS7Te' WHERE username LIKE '%.demo';"
```

## Tabla de accesos por rol

| Rol | Username | Email | Contraseña |
|---|---|---|---|
| Alumno | `alumno.demo` | alumno.demo@demo.local | `Demo1234!` |
| Docente | `docente.demo` | docente.demo@demo.local | `Demo1234!` |
| Preceptor | `preceptor.demo` | preceptor.demo@demo.local | `Demo1234!` |
| Administrativo | `administrativo.demo` | administrativo.demo@demo.local | `Demo1234!` |
| Director | `director.demo` | director.demo@demo.local | `Demo1234!` |

## Alumnos reales de prueba

Estos son alumnos con rol ALUMNO que tienen datos más completos (útiles para probar el legajo):

| Username | Email |
|---|---|
| `agustin.torres` | agustin.torres@mail.com |
| `camila.rodriguez` | camila.rodriguez@mail.com |
| `mateo.lopez` | mateo.lopez@mail.com |
| `sofia.herrera` | sofia.herrera@mail.com |
| `nicolas.fernandez` | nicolas.fernandez@mail.com |

> Sus contraseñas no se conocen (hashes distintos). Para probar el padrón de alumnos,
> acceder como `preceptor.demo` y verlos en la lista — no es necesario loguearse con ellos.

## Notas

- El campo de login acepta **username** o **email**.
- Si el backend está apagado, arrancarlo desde IntelliJ o con `./mvnw spring-boot:run` en `/backend`.
- El frontend dev server corre en `http://localhost:5173`.
