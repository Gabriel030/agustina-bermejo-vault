---
proyecto: agustina-bermejo-app
tipo: spec de fase
estado: diseñada, no implementada
---

# Fase Q11 — Auditoría de dependencias (OWASP Dependency-Check + npm audit)

Parte de [[Plan de implementación - Pruebas de sistema]]. Un agente. Verificado en
`origin/develop` `b5ee88e2`.

## Depende de

- Nada. Se puede disparar ya.
- **Necesita de Gabriel** antes de mergear: un `NVD_API_KEY` cargado como secret del
  repo (pregunta abierta 2 del plan). Sin la clave, la primera descarga del NVD tarda
  decenas de minutos y el NVD limita las consultas.
- **Queda sin resolver al terminar:** el análisis dinámico (OWASP ZAP contra la app
  levantada) queda fuera (pregunta abierta 6); Dependabot o Renovate también.

## Pregunta de riesgo que responde

¿Alguna librería que empaquetamos (Spring, Jackson, PDFBox, POI, jjwt, el SDK de Mercado
Pago, Google API client, o cualquier paquete npm que termina en el bundle) tiene una
vulnerabilidad conocida y publicada? Ningún test funcional lo ve: el código puede andar
perfecto con una versión que tiene un CVE de deserialización.

## Archivos propios

`backend/pom.xml` (perfil nuevo `security`), `backend/dependency-check-suppressions.xml`,
`.github/workflows/ci.yml` (paso de `npm audit` en el job `frontend`, job
`dependency-check` condicionado), `.github/workflows/nightly.yml` (nuevo; Q14 le agrega
su job), `docs/context/testing.md` (fila del mapa y subsección).

## Flujo (spec funcional)

No hay flujo de usuario. El "usuario" es quien abre un PR:

1. Un PR que **no** toca `backend/pom.xml` solo paga `npm audit` (segundos).
2. Un PR que toca `backend/pom.xml` corre Dependency-Check; si aparece una dependencia
   con CVSS ≥ 7 sin supresión vigente, el job falla y el reporte HTML queda como artifact.
3. De noche, Dependency-Check corre sobre `develop` aunque nadie haya tocado el `pom`,
   porque los CVE se publican sobre versiones que ya teníamos.
4. Si el hallazgo es un falso positivo o no aplica (la función vulnerable no se usa), se
   agrega una supresión con motivo y **fecha de vencimiento**; al vencer, el job vuelve a
   fallar y obliga a revisarla.

Criterios de aceptación:

- Dado un PR que agrega una dependencia con un CVE de CVSS ≥ 7 conocido, cuando corre el
  CI, entonces el job `dependency-check` falla y el artifact muestra el CVE.
- Dado un PR que no toca `backend/pom.xml`, entonces el job `dependency-check` no
  consume minutos (se saltea por `paths`).
- Dada una supresión con `until` vencido, cuando corre el nocturno, entonces falla.
- Dado un paquete npm de producción con vulnerabilidad `high` o `critical`, cuando corre
  el job `frontend`, entonces falla `npm audit --omit=dev --audit-level=high`.
- Dada una vulnerabilidad solo en `devDependencies` (Vite, Vitest, ESLint), entonces no
  bloquea el PR (no llega al navegador del usuario); se ve en el reporte nocturno.

## Patrón de diseño usado

No aplica un patrón de diseño: es configuración de build. La decisión de fondo es
**política como código**: el umbral (`failBuildOnCVSS`) y las excepciones (supresiones
con vencimiento) viven versionados en el repo y pasan por revisión de PR, en vez de ser
una conversación que se pierde.

## Diseño técnico

**Backend — perfil Maven `security`** (no se suma al `verify` por defecto para no
cobrarle 5 minutos a cada PR):

```xml
<profile>
  <id>security</id>
  <build><plugins><plugin>
    <groupId>org.owasp</groupId>
    <artifactId>dependency-check-maven</artifactId>
    <version>${dependency-check.version}</version>
    <configuration>
      <failBuildOnCVSS>7</failBuildOnCVSS>
      <suppressionFiles><suppressionFile>dependency-check-suppressions.xml</suppressionFile></suppressionFiles>
      <nvdApiKeyEnvironmentVariable>NVD_API_KEY</nvdApiKeyEnvironmentVariable>
      <formats><format>HTML</format><format>JSON</format></formats>
      <nodeAnalyzerEnabled>false</nodeAnalyzerEnabled>
      <assemblyAnalyzerEnabled>false</assemblyAnalyzerEnabled>
    </configuration>
  </plugin></plugins></build>
</profile>
```

Comando: `./mvnw -P security org.owasp:dependency-check-maven:check` desde `backend/`.

**Supresiones** (`backend/dependency-check-suppressions.xml`): cada `<suppress>` lleva
`until="AAAA-MM-DDZ"` (máximo 90 días) y un `<notes>` con el motivo y el link al CVE.
Ninguna supresión sin `until`.

**Front:** `npm audit --omit=dev --audit-level=high` como paso del job `frontend`
existente, después de `npm ci`.

**CI:**
- Job `dependency-check` en `ci.yml`, con `if:` sobre el diff contra la base (mismo
  mecanismo que el job `mutation`, que ya detecta cambios de `backend/`) restringido a
  `backend/pom.xml`.
- `actions/cache` sobre `~/.m2/repository/org/owasp/dependency-check-data` con clave
  por semana, para no bajar el NVD entero en cada corrida.
- `nightly.yml` nuevo, `schedule: cron "0 6 * * *"` (03:00 de Argentina) y
  `workflow_dispatch`, solo sobre `develop`; job `dependency-check` + `npm audit` completo
  (sin `--omit=dev`) solo informativo.

## Observabilidad

Reporte HTML y JSON como artifact (`dependency-check-report`, retención 14 días). El
nocturno fallido aparece como workflow rojo en GitHub; no hay alertas extra en esta fase
(las alertas son de [[Épica 17 - Observabilidad]]).

## Migración

No aplica.

## Tests

- Prueba de la configuración, una vez, a mano y documentada en el PR: agregar en una
  rama descartable una versión vieja con CVE conocido (por ejemplo una de
  `jackson-databind` 2.9.x) y mostrar el job en rojo; revertir.
- Supresión vencida: una entrada con `until` en el pasado hace fallar la corrida local.

## Criterio: cuándo un PR tiene que tocar esto

- Agrega o sube una dependencia del backend: el job corre solo; si falla, el PR arregla
  la versión o agrega una supresión justificada.
- Agrega una dependencia npm de producción: `npm audit` corre solo.
- Nadie escribe "tests" de este tipo: el trabajo recurrente es revisar el nocturno rojo.

## Riesgos y mitigaciones

| Riesgo | Mitigación |
|---|---|
| El NVD lento o caído rompe PRs que no tienen nada que ver | Solo corre en PRs que tocan el `pom`; caché semanal; `NVD_API_KEY` |
| Falsos positivos por CPE mal asignado (pasa seguido con librerías de Google) | Supresión con motivo y vencimiento, revisada en el PR |
| `npm audit` bloquea por una vulnerabilidad sin fix disponible | `--omit=dev` y `--audit-level=high`; si no hay fix, se documenta en [[Deuda técnica y gaps de QA]] y se usa `overrides` de npm o se acepta con fecha |
| Ruido nocturno que nadie mira | Pregunta abierta 7: quién y cómo se entera del nocturno rojo |

## Verificación

- [ ] `./mvnw -P security org.owasp:dependency-check-maven:check` en verde local (ocupa un turno del semáforo).
- [ ] `npm audit --omit=dev --audit-level=high` en verde.
- [ ] PR de prueba con CVE conocido en rojo (captura en el PR), revertido.
- [ ] PR sin cambios de `pom` no corre el job (captura del check saltado).
- [ ] `nightly.yml` disparado con `workflow_dispatch` en verde.
- [ ] Fila "OWASP Dependency-Check" del mapa en `testing.md` actualizada.

**Estimado:** ~90k tokens.

> [!warning] Cambio 8-oct-2026 (Gabriel)
> Por el tope de ~1000 min/mes de GitHub Actions, esta prueba corre **solo en local** (`scripts/system-tests.sh`, con el semáforo), nunca en Actions: ni nocturno, ni por etiqueta, ni `workflow_dispatch`. Donde este documento diga "nocturno" o "workflow", leer "corrida local obligatoria según el criterio de `docs/context/testing.md` y antes de cada release". Ver [[Plan de implementación - Pruebas de sistema]].
