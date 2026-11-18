---
proyecto: agustina-bermejo-app
tipo: spec de fase
estado: diseñada, no implementada
---

> [!warning] Archivada (7-oct-2026): fase mergeada, es historia; las reglas de negocio viven en el Registro. Vigente: [[Plan de implementación - Base compartida]], [[Registro de decisiones de facturación]]

# Fase 18.7 — Email normalizado

Parte de [[Plan de implementación - Base compartida]]. Leer también sus "Convenciones
compartidas".

## Depende de

- [[Fase 18.1 - Value Objects compartidos]]: `EmailAddress`.
- **`fix/backend-hardening` mergeado** si toca `RequestPasswordResetService` o
  `SendEmailVerificationService` (B16).
- **Queda sin resolver al terminar:** nada.

## Qué resuelve (funcional)

Hoy el email se busca por igualdad exacta (`PersonRepository.findByEmail`) y se compara
contra el email que devuelve Google al loguearse (`LoginWithGoogleService`). No hay
`toLowerCase` en ningún lado. Si una persona se registró como `Ana.Perez@mail.com` y Google
devuelve `ana.perez@mail.com`, el login con Google no la encuentra. Lo mismo pasa al
recuperar contraseña o verificar el email si se tipea con otras mayúsculas. Además, nada
impide dos cuentas con el mismo email escrito distinto.

Criterios de aceptación:

- Dada una persona registrada con `Ana.Perez@Mail.com`, cuando pide recuperar contraseña
  con `ana.perez@mail.com`, entonces recibe el código.
- Dada esa misma persona, cuando entra con Google y Google devuelve el email en
  minúsculas, entonces se loguea.
- Dado un registro nuevo con `ANA.PEREZ@mail.com` cuando ya existe `ana.perez@mail.com`,
  entonces responde 409.
- Dado un email con espacios al principio o al final, cuando se guarda, entonces queda sin
  espacios.

## Patrón de diseño usado

**Value Object** (`EmailAddress`, de 18.1). La normalización vive en su constructor, así
que todo email que existe en el sistema ya está normalizado: no hay que acordarse de
llamar a `toLowerCase` en cada búsqueda.

## Entidades y repositorio

- `Person.email` → `EmailAddress`, con el converter de 18.1.
- `PersonRepository.findByEmail(EmailAddress)` y equivalentes en `existsByEmail`.
- Los DTOs de request reciben `String` y lo convierten a `EmailAddress` en el borde. Un
  email inválido responde 400 con `INVALID_EMAIL_ADDRESS`. Los responses devuelven el
  string normalizado.

## Migración

`V{N}__normalize_person_email.sql`:

1. Detectar duplicados que aparecerían al normalizar:
   `select lower(trim(email)), count(*) from person group by 1 having count(*) > 1`.
   **Si hay alguno, frenar y consultar a Gabriel** antes de seguir: hay que decidir qué
   cuenta se queda.
2. `update person set email = lower(trim(email)) where email is not null`.
3. Índice único sobre `email` (si ya existe uno case-sensitive, reemplazarlo).

## Tests

- Recuperar contraseña y verificar email con distinta capitalización.
- Login con Google con email en minúsculas contra una cuenta guardada con mayúsculas
  (mock del verificador de idToken).
- Registro duplicado con distinta capitalización → 409.
- Migración con un email con mayúsculas y espacios.

## Verificación

- [ ] `./mvnw -f backend/pom.xml verify` en verde, incluido Karate de auth.
- [ ] A mano: registrarse con mayúsculas y recuperar la contraseña con minúsculas.
