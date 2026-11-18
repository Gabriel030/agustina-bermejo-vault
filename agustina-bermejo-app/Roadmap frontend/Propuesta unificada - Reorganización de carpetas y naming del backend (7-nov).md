---
proyecto: agustina-bermejo-app
tipo: propuesta unificada (síntesis de 3 análisis)
estado: para decidir por Gabriel
fecha: 2026-11-07
---

# Propuesta unificada: carpetas y naming del backend

Síntesis de: [[Análisis 1 - Inventario y anomalías del backend (7-nov)]], [[Análisis 2 - Semántica del patrón y vocabulario (7-nov)]] y [[Análisis 3 - Estructura objetivo, documentación y migración (7-nov)]]. Todos de solo lectura sobre `origin/develop`; ninguno compiló ni corrió ArchUnit.

## Diagnóstico (lo que Gabriel veía, con datos)
- 3.928 clases en main; billing es el 52,5 %. 304 carpetas con clases, 43 con una sola.
- `usecase/<subdominio>` agrega un nivel que `service`, `entity`, `repository` y `dto` no tienen (`academicrecord/usecase/studentrecord`; en `attendance` y `announcement` el subdominio repite el nombre del módulo).
- `Service` nombra dos roles: 304 implementaciones de caso de uso y 72 especialistas en `service/` con el mismo sufijo.
- `service/` (612 archivos) mezcla especialistas, fachadas CRUD, adaptadores y coordinadores (≥12 jobs y ≥12 listeners).
- `api` (142 a 173 tipos) NO es un puerto clásico: 70 clases concretas `@Component`, 52 records, 19 interfaces. "Port" significa dos cosas: 6 puertos invertidos reales y 13 interfaces de la regla R7 congelada (12 implementadas por el mismo módulo).
- Especialistas expuestos (`api`) e internos (`service`) usan los mismos sufijos (`Finder`, `Reader`): por el nombre no se sabe cuál es público.
- Contradicciones con el ADR 0002: `usecase/package-info.java` marca `@NamedInterface("api")` en 7 módulos; `modules.md` ubica los `Current*Service` en `api` y están en `service`.
- Billing tiene dos organizaciones superpuestas (capas planas heredadas y 13 subdominios, D-173). `notification` es plana con 73 clases en la raíz. La raíz `repository/` es solo un PNG.
- 36 `package-info.java`, ninguno con documentación.
- Spring Modulith no depende de los nombres de carpetas hijas; lo que limita un renombre son las reglas ArchUnit y las bases congeladas (1.562 líneas en 38 archivos: `.service.` 413, `.api.` 26, `.usecase.` 1.063).

## Recomendación unificada (3 etapas)
**Etapa 1 – barata, sin renombrar carpetas (~25 archivos, ~3 paquetes, ya):**
1. Documentación: `package-info.java` con plantilla de 4 rótulos en castellano (Qué es / Expone / No hacer / Ejemplo) en los 36 existentes y en los de rol; glosario de roles + diagrama por módulo + árbol de decisión "dónde va cada clase nueva" en `docs/context/modules.md`; la excepción escrita en `CLAUDE.md` y `backend.md`.
2. Corregir las 13 interfaces de R7 (las 12 del proveedor pasan a clase concreta, paso 3 del ADR); renombrar `WithdrawalCorrectsLateFeesPort` (es un adaptador).
3. Quitar `@NamedInterface("api")` de los `usecase/package-info.java` de 7 módulos.
4. Mover el PNG de `repository/` a `docs/` y arreglar `modules.md`.
5. Reglas ArchUnit nuevas en modo detección (congeladas, solo para código nuevo).

**Etapa 2 – ordenar `service` (después de la etapa 1, módulo por módulo):**
- Sacar Jobs y Listeners de `service/` a `job/` y `listener/`.
- Crear `port/` y `adapter/` (6 a 7 archivos reales).
- Los 72 especialistas que se llaman `*Service` pasan a un sustantivo de rol (`Finder`, `Reader`, `Recorder`, `Calculator`); `Service` queda solo para `XxxService implements XxxUseCase`.
- Aplanar `usecase/studentrecord` y renombrar `usecase/attendance` y `usecase/announcement` (el subdominio no puede repetir el módulo).

**Etapa 3 – renombrar `service` a `specialist` (y, si se decide, `api` a una carpeta por rol):**
- Recién cuando `service` quedó solo con especialistas. Costo: ~900 archivos movidos y ~100 clases renombradas, 22 a 26 paquetes de ≤100k tokens, por módulo y con una ventana sin PRs abiertos; billing al final (8 paquetes).
- Requiere un script que reescriba también `archunit-frozen/`, `modulith-baseline/` y los `.puml`, y reglas con `..service..` que acepten ambos nombres durante la transición. Criterio de aceptación: las líneas congeladas no crecen.

## Lo que NO recomienda ninguno de los tres
- Poner `Port` o `Adapter` en todas las clases concretas de `api`: un `SectionTeachingFinder` es un especialista sin interfaz (D1 del ADR) y llamarlo `Port` agrava la confusión. `Port` solo para interfaces (invertidas); implementaciones `*PortAdapter`.

## Diferencia entre los análisis
- Análisis 3: renombrar `service` a `specialist` directo (opción A).
- Análisis 2: sacar antes Jobs y Listeners y recién después renombrar (B en 3 etapas, empezando por la mínima).
- La síntesis adopta el orden del Análisis 2 con el costo del Análisis 3.

## Preguntas cerradas para Gabriel (con recomendación)
1. ¿Empezamos por la etapa 1 (barata) ahora, en paralelo con el 60/40? Recomiendo sí.
2. ¿El destino final es `service` → `specialist` (después de sacar jobs y listeners)? Recomiendo sí.
3. ¿`Port` solo para interfaces invertidas y `Service` solo para la implementación de un caso de uso? Recomiendo sí.
4. ¿Aplanar `usecase/studentrecord` y renombrar los `usecase/<módulo>` que repiten el nombre? Recomiendo sí (etapa 2).
5. ¿Billing se deja para el final (dos organizaciones superpuestas, 52 % del backend)? Recomiendo sí.
6. ¿La regla automática "cero javadoc fuera de `package-info`" (N6)? Recomiendo sí.
7. `@NamedInterface("api")` en `usecase`: quitarlo en la etapa 1. Recomiendo sí.
