---
proyecto: agustina-bermejo-app
tipo: fase
estado: diseñada
---

# Fase 23.5 — Configuración y plantilla

Convenciones: [[Plan de implementación - Certificado de alumno regular]].

## Depende de
[[Fase 23.2 - Emisión, vigencia y control de deuda]]. La plantilla editable depende de [[Fase 21.5 - Plantillas, versionado e imágenes]] y [[Fase 21.6 - Render con marcadores y vista previa]]; sin ellas se usa la integrada.

## Flujos y criterios
- **Dado** el Director, **cuando** cambia los días de vigencia (1 a 180), **entonces** aplica a los certificados **futuros**; los emitidos conservan su `expires_at`.
- **Dado** un valor fuera de rango, **entonces** 400.
- **Dado** la opción "evidencia obligatoria" activa (pregunta 9), **entonces** emitir en `OFF`/`MIRROR` sin evidencia da 400.
- **Dado** la validez de excepción (días), configurable.
- **Plantilla:** tipo nuevo `REGULAR_STUDENT` (alumno/carrera y curso) con los marcadores de la Épica 21 más `{{fechaVencimiento}}`, `{{vigenciaDias}}`; el texto propuesto está en la pregunta 7.

## Patrón de diseño usado
Configuración como **Value Object** inmutable (`RegularCertificateSettings`, con `ValidityDays` validado en el constructor); lectura por especialista y snapshot en cada emisión. Plantillas: reutiliza tal cual el patrón de 21.5/21.6 (versión inmutable + resolución por tipo).

## Diseño técnico
Tabla `regular_certificate_settings` (una fila por instituto, `version` para locking optimista); `GET/PUT /certificate-settings/regular`; migración de datos con los defaults (30, 7). Extensión del enum de tipo de plantilla (aditiva).

## Tests
Rango de `ValidityDays`, snapshot no afectado por cambios posteriores, locking optimista (dos ediciones). **Sabotaje:** leer la configuración vigente al descargar en vez del snapshot → debe fallar. Matriz: filas de settings (Director edita, Administrativo solo lee).

## Verificación
Cambiar vigencia y emitir; confirmar `expires_at`.
