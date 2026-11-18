---
proyecto: agustina-bermejo-app
tipo: plan de implementación
estado: diseñado, no implementado
---

# Plan de implementación — Modularización con Spring Modulith (Épica 18 Fase 3)

Índice maestro de [[Épica 18 - Arquitectura backend]] Fase 3. Convierte el backend en un
**monolito modular completo**: cada feature es un módulo de Spring Modulith, sin ciclos,
y ningún módulo usa el interior de otro. El front se reorganiza con los mismos límites.
El resultado se verifica en cada PR con `ApplicationModules.verify()`.

Decisión de Gabriel (3 de octubre de 2026): ir por el patrón **completo**, no a medias.
Antes se le pidió a dos agentes que refutaran el plan. Sus objeciones se resolvieron así:
- "Completo" no significa "todo async": la plata y la inscripción nunca quedan con
  consistencia eventual.
- La observabilidad de los eventos async se resuelve en la misma fase que los introduce.
- Cada corte se protege con tests de caracterización escritos **antes**.

## Método

Cada documento de fase es **autocontenido**: un agente lee solo ese documento, más las
"Convenciones" de acá, más su sección si el documento tiene secciones por módulo o por
proceso. El trabajo está organizado en **olas**:
- Dentro de una ola, los paquetes de trabajo pueden correr **en paralelo**, con agentes
  distintos, porque cada uno es dueño de archivos distintos.
- Una ola arranca cuando la anterior está mergeada.

## Punto de partida (medido)

Spring Modulith 1.4.13 sobre `develop` `089e0ae`, en una copia descartable: **3.574
violaciones**.
- 100 caminos de ciclo.
- 3.474 accesos a tipos internos de otro módulo, sobre 302 clases:
  - `entity`: 2.128
  - `repository`: 572
  - `service`: 383
  - `exception`: 266 (casi todo `GlobalExceptionHandler`)
  - `dto` y `usecase`: 121

Unas 390 vienen de los paquetes raíz, que desaparecen con las fases 18.2 y 18.3. El
reporte completo quedó en el scratchpad de la sesión de diseño. M0 lo vuelve a generar
sobre el `develop` de ese momento, así que no hace falta conservarlo.

Matriz de accesos internos (fila usa a columna), sin contar paquetes raíz:

| desde ↓ / hacia → | iden | acad | enr | att | eval | bill | grad | noti |
|---|---|---|---|---|---|---|---|---|
| identity | · | 19 | 22 | · | · | 23 | · | · |
| academicstructure | 55 | · | 4 | · | 22 | 24 | · | · |
| enrollment | 273 | 318 | · | 5 | 11 | 175 | · | · |
| attendance | 53 | 161 | 94 | · | 5 | · | · | · |
| evaluation | 43 | 192 | 147 | 20 | · | · | 4 | · |
| billing | 323 | 120 | 334 | · | 17 | · | · | · |
| graduation | 60 | 5 | 77 | · | · | 14 | · | · |
| announcement | 59 | 62 | 47 | 7 | 42 | 8 | · | 10 |
| notification | 80 | 14 | 41 | 27 | 29 | 21 | 14 | · |

## Arquitectura destino

### Capas permitidas

Un módulo solo puede depender de módulos de una capa **inferior**. Así los ciclos son
imposibles por construcción. Spring Modulith lo hace cumplir con
`@ApplicationModule(allowedDependencies = ...)`.

```mermaid
flowchart BT
    shared["shared (abierto)"]
    identity --> shared
    academicstructure --> identity
    enrollment --> academicstructure
    attendance --> enrollment
    evaluation --> attendance
    billing --> evaluation
    graduation --> billing
    announcement --> graduation
    notification --> announcement
```

La flecha significa "puede depender de esta capa y de todas las de abajo". Las
dependencias que hoy van **hacia arriba** son las que se cortan, por ejemplo
`academicstructure → billing`, `enrollment → billing` o `identity → enrollment`.

Por qué este orden:
- **identity:** es la base (personas). Se le agrega `Institution`, que hoy está en
  academicstructure y es el concepto de "instituto cliente" (clave para multi-tenancy).
- **academicstructure:** la oferta.
- **enrollment:** inscribe a personas en esa oferta.
- **attendance** y **evaluation:** cursada sobre inscripciones; evaluation lee el riesgo de
  asistencia.
- **billing:** factura inscripciones.
- **graduation:** verifica deuda y aprobación.
- **announcement** y **notification:** escuchan a todos y nadie depende de ellos.

### Cómo se comunican los módulos

| Mecanismo | Cuándo se usa | Transacción |
|---|---|---|
| **Llamada a la API pública** (use case o consulta expuesta del módulo inferior) | Necesito una respuesta, o que algo pase sí o sí en el mismo momento | La misma |
| **Evento síncrono** (`@EventListener`), publicado por el módulo inferior y escuchado por uno superior | El inferior no debe conocer al superior, pero el efecto tiene que ser atómico | La misma |
| **Evento async con registro** (`@ApplicationModuleListener` + Event Publication Registry) | Efectos secundarios y canales externos donde un reintento es aceptable | Una nueva, después del commit |

Reglas que no se negocian:
- **Todo lo que mueve plata o el estado de una inscripción es síncrono.** Por ejemplo,
  registrar un pago y levantar la suspensión.
- **Los eventos llevan ids y valores, nunca entidades JPA.**
- **Todo evento lleva `correlationId`**, para seguirlo en los logs aunque se procese
  después.
- Notificaciones in-app: evento **síncrono**, se quedan atómicas con el cambio de negocio.
  Email y WhatsApp: **async con registro**.

### Qué expone cada módulo

- `api` (`@NamedInterface`): las interfaces `*UseCase` con sus `Command` y resultados, y
  las consultas para otros módulos (`*Queries`), que devuelven records de lectura, no
  entidades.
- `events` (`@NamedInterface`): los eventos que publica el módulo.
- `model` (`@NamedInterface` a nivel de tipo): solo las entidades que otro módulo
  referencia por relación JPA y no tiene sentido cambiar por un id (por ejemplo
  `Person` como auditoría `createdBy`). La lista exacta la define M0 y la ajusta M4.
- Todo lo demás (`repository`, `service`, `entity` no expuestas, `dto` internos,
  `exception`) es interno.

## Olas y paralelización

| Ola | Paquetes de trabajo (uno por agente) | En paralelo | Documento |
|---|---|---|---|
| 0 | M0 — Fundaciones de Spring Modulith | 1 agente | [[Fase M0 - Fundaciones de Spring Modulith]] |
| 1 | M1 — Infraestructura de eventos | hasta 9 agentes | [[Fase M1 - Infraestructura de eventos]] |
| 1 | M2.P1 a M2.P6 — Tests de caracterización, uno por proceso | (misma ola) | [[Fase M2 - Tests de caracterización]] |
| 1 | F0 — Estructura base del front | (misma ola) | [[Fase F0 - Estructura base del front]] |
| 2 | M3 — Reubicación de clases | 1 agente (toca todo) | [[Fase M3 - Reubicación de clases]] |
| 3 | M4.\<módulo\> — API pública de cada módulo proveedor (7 paquetes) | hasta 7 agentes | [[Fase M4 - APIs públicas por módulo]] |
| 3 | F1.\<módulo\> — Front por módulo (8 paquetes) | (misma ola, otros agentes) | [[Fase F1 - Front por módulo]] |
| 4 | M5.\<módulo\> — Corte de dependencias de cada módulo consumidor (9 paquetes) | hasta 9 agentes | [[Fase M5 - Corte de dependencias por módulo]] |
| 5 | M6 — Cierre: `verify()` obligatorio, lint del front en error, documentación | 1 agente | [[Fase M6 - Cierre y verificación obligatoria]] |

```mermaid
flowchart LR
    F1base["Fase 1: 18.2 y 18.3 mergeadas"] --> M0
    M0 --> M1 & M2 & F0
    M1 & M2 --> M3
    M3 --> M4
    F0 --> F1
    M4 --> M5
    M5 & F1 --> M6
```

F1 puede arrancar apenas F0 está mergeada, en paralelo con M3, M4 y M5, porque solo toca
el front.

## Convenciones de paralelización

Aplican a todos los paquetes de trabajo y **no se repiten en cada documento**.

1. **Un agente = un worktree = una rama = un PR.** Rama `refactor/<paquete>`, por ejemplo
   `refactor/m5-billing`. PR contra `develop`.
2. **Propiedad de archivos.** Cada paquete dice qué rutas son suyas. Un agente **solo
   modifica archivos existentes dentro de sus rutas**. La única excepción es **agregar
   archivos nuevos** en el paquete `api`, `events` o `listener` de otro módulo, cuando
   el documento lo autoriza. Nunca editar un archivo existente de otro módulo.
3. **Archivos calientes**, con un único dueño por ola:

   | Archivo | Dueño |
   |---|---|
   | `backend/pom.xml` | M0, M1 |
   | `application*.properties` | M1 |
   | `GlobalExceptionHandler` | nadie (lo dejó listo la 18.2) |
   | `shared/` | M0, M1 |
   | `docs/context/modules.md` | M0, M6 |
   | `frontend/src/routes/AppRouter.jsx` y config de ESLint | F0, M6 |
   | `package.json` del front | F0 |

4. **Línea base de violaciones dividida por módulo:** `backend/src/test/resources/modulith-baseline/<módulo>.txt`.
   Cada agente solo borra líneas del archivo de su módulo. Nunca se agregan líneas: el
   test de M0 falla si aparece una violación nueva.
5. **Flyway:** los paquetes de las olas 3 y 4 no deberían necesitar migraciones. Si alguno
   la necesita, el número se asigna **al mergear**: el último PR en entrar renumera su
   archivo al siguiente libre, en un commit propio. Mirar siempre `develop`, `master` y
   los PRs abiertos.
6. **Tests de caracterización intocables.** Los de M2 se escriben antes y fijan el
   comportamiento actual. Un PR de las olas 2 a 4 **no puede modificarlos**. Si uno falla,
   el refactor cambió el comportamiento y es un bug del PR. La única excepción es un
   cambio de nombre de paquete por un import, y tiene que figurar en la descripción del PR.
7. **Contrato HTTP congelado.** Ninguna ruta, método ni forma de JSON cambia en esta fase.
   Si un endpoint se muda de controller (por ejemplo, de `StudentController` a uno de
   billing), conserva su ruta exacta. Los 33 `.feature` de Karate lo verifican.
8. **Verificación de cada PR:** `./mvnw -f backend/pom.xml verify` (incluye el test de
   línea base y Karate), `npm --prefix frontend run lint` y `npm --prefix frontend test`
   si tocó el front. Rebase sobre `develop` antes de pedir merge.
9. **Idioma, comentarios y estructura:** igual que la Fase 1 (inglés, cero comentarios,
   package-by-feature con Use Case).

## Relación con el resto de la épica

- **Requisito:** de la [[Plan de implementación - Base compartida|Fase 1]], 18.2 (jerarquía
  de excepciones) y 18.3 (limpieza de paquetes raíz) mergeadas antes de M0.
- **Orden con los Value Objects (18.1, 18.4 a 18.7):** cambian tipos de campos en
  entidades y DTOs de todos los módulos y chocarían con M3 a M5. Tienen que estar
  mergeadas **antes de M3**. M0, M1, M2 y F0 pueden convivir con ellas.
- **18.9 (ArchUnit):** las reglas de ciclos, de repositorios de otra feature y de
  controllers quedan reemplazadas por Spring Modulith. Se mantienen la regla de
  primitivos de plata, porcentaje y nota, la de `@UseCase` y una nueva de M1 (sin
  listeners async en billing ni en enrollment).
- **Fase 2 (dominio rico) y Fase 4 (Programa/Curso):** van después de esta fase. Con los
  módulos aislados, cada una se paraleliza por módulo con las mismas convenciones.

## Módulos activables (decisión del 3 de octubre de 2026)

Gabriel decidió vender por instituto con infraestructura separada y **módulos como
add-ons** que su perfil de administrador de plataforma activa o desactiva
([[Épica 19 - Venta multi-instituto]]). Esto **no** bloquea esta fase (ya no hay
multi-tenant compartido que toque las mismas entidades), pero agrega una regla para M4
y M5:

- **Un módulo núcleo nunca depende de forma obligatoria de un add-on.** Si necesita algo
  de él, lo pide por un **puerto** que define el núcleo, con una implementación de "módulo
  apagado", o publica un **evento** que el add-on escucha si está activo.
- Add-ons decididos: **billing** (con la factura electrónica adentro) y **analytics**; a
  futuro, control de horas y liquidación de sueldos. Todo lo demás (incluidos graduation
  y announcement) es núcleo. Las capas de este plan ya ponen a billing arriba de
  enrollment, así que el corte de M5.enrollment → billing es justamente lo que permite
  apagarlo.


Ver también: [[Plan de implementación - M4.academicstructure y M5 educativos]] (refinamiento de M4.academicstructure y M5 de los módulos educativos, 30-oct-2026).
