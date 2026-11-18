---
proyecto: agustina-bermejo-app
tipo: spec (evaluación de viabilidad y decisión)
estado: borrador para revisión de Gabriel (14-nov-2026); recomendación: NO HACER por ahora
fecha: 2026-11-14
esfuerzo: L si se hiciera; 0 recomendado
prioridad: no hacer (revisar con el disparador de la sección 5)
---

# Selector de idioma e internacionalización (i18n)

Índice: [[Indice]].

## Paso previo (solo si se decide hacerlo)

`ux-advisor` y mockup aprobado del selector antes de codificar. Mientras la decisión sea "no hacer", no hay diseño que revisar.

## 1. Problema

El producto está escrito solo en español, sin biblioteca de internacionalización (inventario 2.14: `lang="es"`, textos directos en los componentes, sin selector de idioma). La pregunta es si vale la pena el costo para el mercado objetivo.

## 2. Hechos verificados

- **Mercado objetivo:** institutos privados de Argentina; la venta es por instituto con infraestructura separada (memoria del proyecto: "Venta por instituto"). El informe de mercado compara con proveedores argentinos y latinoamericanos; ninguno de los revisados se vende por idioma. El idioma de un instituto de idiomas (la enseñanza) no es el idioma de la interfaz.
- **Magnitud del cambio:** todo el texto de usuario está literal en JSX y en mensajes del backend. El backend devuelve mensajes de error en castellano (por ejemplo `RateLimitExceededException("Demasiados intentos de login...")` en `identity/controller/AuthController.java`), y las notificaciones (unas 80 clases de evento) y correos tienen texto propio. Un recuento exacto de cadenas no se hizo; la proporción esperable es de miles de cadenas entre front, backend, correos y PDF. Es una estimación, no un dato.
- **Reglas vigentes:** todo lo que ve el usuario va en castellano; los enums se traducen en el front a español; el test `labelVocabulary.test.js` ya vigila el vocabulario. Esto es una ventaja: los textos ya están bastante centralizados por vocabulario, pero no externalizados.
- **Documentos legales y oficiales** (analítico, constancias, términos, privacidad) son en castellano por su naturaleza legal; una traducción no tiene valor oficial.
- **Fechas y números:** hoy se formatean para Argentina; no se verificó un formateador central.

## 3. Evaluación

| Criterio | Evaluación |
|---|---|
| Demanda del mercado objetivo | Baja: el alumno, docente y personal de un instituto argentino leen castellano. El informe no lista el idioma de la interfaz como esperada ni diferencial |
| Costo | Alto: front, mensajes del backend, correos, notificaciones, PDF, textos legales, vocabulario de enums, pruebas por idioma |
| Riesgo | Medio-alto: los tests y la regla "castellano para el usuario" están acoplados a literales; cada texto nuevo pasa a ser un trabajo doble |
| Beneficio | Solo si aparece un instituto en otro país de habla no hispana (portugués de Brasil, inglés) o un instituto con alumnado migrante significativo |
| Alternativa barata | Español rioplatense neutro y claro, y lenguaje simple (ya hay una regla de UI con poco texto) |

## 4. Alcance mínimo (si algún día se hiciera)

- Un solo idioma adicional por instituto (configuración del instituto, no por usuario), empezando por español neutro latinoamericano o portugués, según el cliente que lo pida.
- Solo interfaz del front (React) con una biblioteca estándar de i18n y archivos por idioma; backend, correos, PDF y textos legales quedan en castellano.
- El selector aparece solo si el instituto tiene más de un idioma habilitado.
- Fechas, números y moneda por configuración regional.

Alcance completo (no recomendado): backend, notificaciones, correos y documentos también traducidos, y selector por usuario.

## 5. Decisión recomendada y disparador

**No hacer ahora.** No se implementa ni se prepara código (no se externalizan cadenas "por las dudas": es trabajo sin retorno y complica cada PR). Lo único barato y útil: **no agregar texto de usuario nuevo en lugares donde no esté ya el patrón actual**, y mantener los formateadores de fecha y moneda en un solo helper cuando se toquen.

**Disparador para reabrir:** un instituto concreto fuera de Argentina que lo pida como condición de contratación, o más de un tercio de los prospectos que lo mencionen. En ese caso se escribe una spec nueva con el recuento real de cadenas, medido por herramienta, y se estima.

## 6. Criterios de aceptación (de la decisión)

- Queda registrado en este documento y en el Índice que la decisión es "no hacer" con su disparador.
- No se abre ningún ticket de implementación.

## 7. Esfuerzo y prioridad

**Esfuerzo si se hiciera: L** (front M-L, más backend, correos y PDF). **Prioridad: no hacer.** Justificación: costo alto, beneficio bajo para el mercado objetivo, y compite por capacidad con ítems de valor directo (Inicio del Director, analítico, analítica).

## 8. Preguntas abiertas

| Pregunta | Recomendación |
|---|---|
| ¿Hay prospectos fuera de Argentina? | Si no, cerrar el tema; si sí, reabrir con el disparador |
| ¿Idioma por usuario o por instituto? | Por instituto (la venta es por instituto) |
| ¿Se acepta que correos y PDF queden en castellano en un eventual primer paso? | Sí, es lo único razonable para el alcance mínimo |
