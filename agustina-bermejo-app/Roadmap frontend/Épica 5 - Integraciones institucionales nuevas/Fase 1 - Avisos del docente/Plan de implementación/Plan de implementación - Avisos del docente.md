---
proyecto: agustina-bermejo-app
tipo: plan de implementación
estado: diseñado, no implementado
---

# Plan de implementación — Avisos del docente (Épica 5 Fase 1)

Índice maestro de las specs por fase. **Reemplaza, para efectos de implementación, a
[[Spec - Avisos del docente]]**, que quedó obsoleta: describía un aviso plano a toda la
comisión, sin caducidad, sin categorías, sin segmentación y sin envío programado. Nada de
eso sobrevivió al diseño. Esa nota queda como referencia histórica del punto de partida.

La fuente de diseño visual y de las decisiones de producto es
[[Docente · Avisos]] (mockup v16, con las 12 decisiones cerradas y su justificación).

## Método

Cada `Fase` de abajo es **autocontenida**: un agente que va a implementar una fase lee
**solo ese documento**, más las "Convenciones compartidas" de acá. No hace falta leer el
plan entero ni las otras fases. El orden es por **dependencia real**, no cronológico.

## Tabla de fases

| Fase | Qué construye | Documento |
|---|---|---|
| 5.0 | Zona horaria explícita en el backend — prerrequisito bloqueante del envío programado | [[Fase 5.0 - Zona horaria explícita]] |
| 5.1 | `Announcement`, categorías, urgencia, caducidad, publicación a toda la comisión, puntero en la campanita, `GET /me/announcements` | [[Fase 5.1 - Núcleo de avisos]] |
| 5.2 | Segmentación de destinatarios por desempeño, con conteo y preview | [[Fase 5.2 - Segmentación de destinatarios]] |
| 5.3 | Envío programado, con el segmento resuelto y congelado al enviar | [[Fase 5.3 - Envío programado]] |
| 5.4 | Frontend — hub de comisión con pestañas y tabla de avisos | [[Fase 5.4 - Frontend, hub y tabla]] |
| 5.5 | Frontend — Dialog de alta y edición con segmentación y programación | [[Fase 5.5 - Frontend, alta y edición]] |
| 5.6 | Frontend — Novedades del alumno y campanita con navegación | [[Fase 5.6 - Frontend, Novedades del alumno]] |

Dependencias: 5.0 → 5.3. 5.1 → 5.2 → 5.3. 5.1 → 5.4 → 5.5. 5.1 → 5.6.
5.5 necesita 5.2 y 5.3 del lado del backend.

## Convenciones compartidas

Aplican a todas las fases y **no se repiten en cada documento**.

- **Rama base**: `origin/develop` recién fetcheado. Rama propia por fase, PR contra
  `develop`. Ver [workflow.md](workflow.md) del repo. Al momento de escribir esto, el
  worktree de diseño estaba 14 commits atrás de `develop`: no implementar desde ahí.
- **Numeración Flyway**: mirar el último `V*.sql` en `origin/develop` **y** en
  `origin/master` y en PRs abiertos antes de crear uno. Hay otra sesión trabajando en
  `feat/fase-10.1-backend-dominio-gaps` que ya tomó un número.
- **Idioma**: identificadores de código en inglés sin excepción. Texto visible al usuario
  final, en castellano. Cero comentarios y cero javadoc en código nuevo.
- **Estructura backend**: package-by-feature + Use Case (`@UseCase`, interfaz + Service).
  Paquete nuevo `announcement/`. Ver `docs/context/backend.md`, sección "Estructura".
- **La persona autenticada** se resuelve con `CurrentPersonService.resolveCurrentPerson()`,
  nunca de un id de la URL.
- **Errores**: excepción de dominio por caso, registrada en `GlobalExceptionHandler`.
  Los handlers **no devuelven body**, solo status — el frontend arma el mensaje.
- **Frontend**: `docs/context/frontend.md` y `docs/context/components.md` de `develop`
  (ojo: la copia del worktree de diseño está desactualizada). Tabs `variant="segmented"`.

## Modelo de dominio cross-fase

```
Announcement                          (5.1)
  ├─ subjectSection | courseSubjectSection   una de las dos, nunca las dos
  ├─ createdBy: Person
  ├─ category: AnnouncementCategory          (5.1)
  ├─ urgent: boolean                         (5.1)
  ├─ expiresAt: LocalDate?                   (5.1)
  ├─ status: AnnouncementStatus              (5.3)  SCHEDULED | SENT
  ├─ scheduledFor: LocalDateTime?            (5.3)
  ├─ sentAt: LocalDateTime?                  (5.3)
  ├─ audienceSpec: AudienceSpec (embebido)   (5.2)
  ├─ audienceLabel: String                   (5.2)  denormalizado al enviar
  └─ recipients: List<AnnouncementRecipient> (5.2)  lista congelada al enviar
```

`audienceLabel` se denormaliza a propósito: «Desaprobaron 1° y 2° parcial» tiene que
seguir leyéndose bien el año que viene aunque el `EvaluationScheme` de esa comisión haya
cambiado de cantidad de parciales.

## Ciclo de vida de un aviso

```
            publicar ahora
  (nuevo) ───────────────────────────────► SENT ──► (caduca) ──► SENT + expirado
     │                                      │
     │ programar                            │ editar ⇒ re-notifica a los MISMOS
     ▼                                      ▼
  SCHEDULED ──(job resuelve el segmento)──► SENT
     │
     │ editar ⇒ NO notifica, destinatarios editables
     │ cancelar envío ⇒ se elimina, nadie lo recibió
```

La asimetría es deliberada (decisiones 6 y 8 del mockup): un aviso programado todavía no
llegó a nadie, así que editarlo no tiene a quién re-notificar y su audiencia sigue siendo
modificable. Uno enviado ya tiene destinatarios congelados y una notificación en la
campanita de cada uno.

## Deuda técnica que esta épica destapa

Registrada en detalle en [[Docente · Avisos]]. La única **bloqueante** es la zona horaria,
que por eso tiene su propia fase. Las demás (el `Dialog` translúcido de toda la app, los
cuatro `NotificationType` sin traducir, las dos fuentes del legajo, los dos problemas de
contraste, y las columnas fijas de `SectionEvaluationConfig`) no bloquean, pero conviene
que estén en [[Deuda técnica y gaps de QA]].
