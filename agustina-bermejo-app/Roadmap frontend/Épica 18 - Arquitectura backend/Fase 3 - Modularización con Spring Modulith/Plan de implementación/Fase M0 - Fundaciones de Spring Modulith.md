---
proyecto: agustina-bermejo-app
tipo: spec de fase
estado: diseñada, no implementada
---

# Fase M0 — Fundaciones de Spring Modulith

Parte de [[Plan de implementación - Modularización]] (ola 0, un solo agente). Leer sus
"Convenciones de paralelización" y su sección "Arquitectura destino".

## Depende de

- 18.2 (jerarquía de excepciones) y 18.3 (limpieza de paquetes raíz) mergeadas. Sin la
  18.3, Spring Modulith toma `entity`, `service`, `controller`, etc. de la raíz como
  módulos falsos.
- **Queda sin resolver al terminar:** todas las violaciones existentes, que quedan
  congeladas en la línea base. Las bajan M3, M4 y M5.

## Archivos propios

`backend/pom.xml`; `package-info.java` de cada módulo y de sus subpaquetes `api`, `events`
y `model`; anotaciones `@NamedInterface` a nivel de tipo en las entidades expuestas;
`backend/src/test/java/.../architecture/`; `backend/src/test/resources/modulith-baseline/`;
`docs/context/modules.md`; `docs/architecture/`; `shared/` (solo su `package-info`).

## Qué resuelve (funcional)

Para quien desarrolla, sea Gabriel o un agente:
- Que los límites entre módulos queden escritos en el código y se verifiquen solos.
- Que exista un mapa generado de qué módulo usa a cuál.
- Que **ninguna violación nueva** pueda entrar en un PR, aunque las existentes sigan ahí.

Criterios de aceptación:

- Dado el build, cuando corre `verify`, entonces Spring Modulith reconoce exactamente
  estos módulos: `identity`, `academicstructure`, `enrollment`, `attendance`,
  `evaluation`, `billing`, `graduation`, `announcement`, `notification`, más `shared`
  como módulo abierto. Si quedó `academicrecord` de la 18.3, es un módulo de composición
  en la capa superior.
- Dado un PR que agrega un acceso nuevo de `billing` a `enrollment.repository.X`, cuando
  corre `verify`, entonces falla con un mensaje que dice qué módulo, qué tipo, y que hay
  que usar la API pública.
- Dado un PR que solo elimina violaciones, cuando corre `verify`, entonces pasa y avisa
  qué líneas de la línea base sobran, para que el PR las borre.
- Dado `docs/architecture/`, entonces contiene el diagrama de módulos generado por
  `Documenter`.

## Patrón de diseño usado

- **Monolito modular** (Spring Modulith): los paquetes de primer nivel son módulos, y
  solo su API declarada es accesible desde afuera.
- **Fitness function con línea base** (prueba automática de una propiedad de la
  arquitectura): el test compara las violaciones actuales contra un archivo por módulo y
  solo falla con violaciones nuevas. Es el equivalente del modo freeze de ArchUnit, que
  Spring Modulith no trae.

## Cambios

1. **Dependencias:** `spring-modulith-bom` 1.4.x (la línea compatible con Boot 3.5) en
   `dependencyManagement`; `spring-modulith-starter-core` en compile y
   `spring-modulith-starter-test` en test.
2. **Declaración de módulos:** un `package-info.java` por módulo con
   `@ApplicationModule(displayName = "...", allowedDependencies = {...})`, según la capa del
   plan. Por ejemplo, `billing` declara `{"shared", "identity :: api", "identity :: model", "academicstructure :: api", ...}`.
   `shared` se declara `@ApplicationModule(type = Type.OPEN)`.
3. **Interfaces nombradas iniciales:**
   - `@NamedInterface("api")` en los paquetes `usecase` de cada módulo (con sus Commands y
     resultados).
   - `@NamedInterface("events")` en el paquete de eventos de cada módulo (puede estar vacío
     hasta M3).
   - `identity.service.CurrentPersonService` y `CurrentStudentService` pasan a ser API de
     identity: se mueven a `identity.api` o se anotan a nivel de tipo. Son los tipos
     internos más usados desde afuera (156 y 55 usos).
4. **Modelo expuesto inicial (`@NamedInterface("model")` a nivel de tipo):** las entidades
   que otro módulo referencia **por relación JPA** (no por `findById`). Lista de partida, a
   confirmar contra el código: `Person`, `Student`, `Institution` (ya movida a identity en
   M3 o expuesta desde academicstructure mientras tanto), `Program`, `Course`, `Subject`,
   `SubjectSection`, `CourseSubjectSection`, `Instructor`, `ProgramEnrollment`,
   `CourseEnrollment`, `SubjectSectionEnrollment` y `CourseSubjectSectionEnrollment`.
   - Regla para decidir: si la relación se puede cambiar por un id sin migración y sin
     perder una consulta necesaria, no se expone.
   - Se documenta en `modules.md` con el motivo de cada una.
5. **Test de línea base** (`ModularityTest`):
   - `ApplicationModules.of(BackendApplication.class).detectViolations()`.
   - Agrupa los mensajes por módulo de origen y los compara contra
     `modulith-baseline/<módulo>.txt` (ordenados, uno por línea).
   - Falla si hay mensajes que no están en la línea base, y lista las líneas sobrantes.
   - Los ciclos van en `modulith-baseline/cycles.txt`, un par de módulos por línea
     (`billing<->enrollment`), para que el test no dependa del texto exacto de cada camino.
6. **Documenter:** un test que escribe el diagrama de módulos (PlantUML o C4) y los
   canvases de cada módulo en `docs/architecture/`.
7. **`docs/context/modules.md`:**
   - las capas;
   - la tabla de los tres mecanismos de comunicación con un ejemplo real de cada uno;
   - qué es `api`, `events` y `model`;
   - cómo se agrega una consulta pública;
   - cómo leer un fallo del test.

   Es el documento que lee un agente antes de tocar cualquier módulo. Referenciarlo desde
   `CLAUDE.md`, en la tabla "Qué leer según la tarea".

## Migración

Ninguna.

## Tests

- `ModularityTest` en verde con la línea base generada.
- Prueba del propio test: un fixture en `src/test` (o una verificación a mano documentada
  en el PR) que agrega un acceso prohibido y confirma que falla.
- `Documenter` genera archivos sin errores.

## Verificación

- [ ] `./mvnw -f backend/pom.xml verify` en verde.
- [ ] La descripción del PR incluye el conteo de violaciones de la línea base por módulo y
      de ciclos. Es el punto de partida que las olas siguientes tienen que llevar a cero.
- [ ] `docs/context/modules.md` revisado por Gabriel antes de mergear, porque define las
      reglas para todos los agentes siguientes.
