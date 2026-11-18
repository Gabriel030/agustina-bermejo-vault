---
proyecto: agustina-bermejo-app
tipo: índice de épica
estado: en curso (27 %, relevado el 14-nov-2026; ver Tablero de control)
---

# Épica 21 — Certificados de egreso con QR y verificación pública

Decisión de Gabriel (28 de octubre de 2026): cada egreso (de una carrera o de un curso terminado) genera un **certificado de egreso en PDF** con un **QR** que lleva a una **página pública de verificación**. Hoy el módulo `graduation` solo emite *constancias* (alumno regular, materias aprobadas) al vuelo, sin código ni verificación; no existe certificado de egreso.

Spec: [[Plan de implementación - Certificados de egreso]] (12 fases: 21.1 a 21.7 backend, 21.F1 a 21.F5 front). Las preguntas 1 a 16 están respondidas (30-oct); emite el instituto con su propia marca y numeración (nunca la de la Cámara Argentina); nuevo campo carga horaria (21.7). Quedan abiertas la 17 (leyenda al pie) y la 18 (sello opcional).

## Qué se definió

| Tema | Decisión |
|---|---|
| Alcance | **Todas** las carreras y **todos** los cursos |
| Verificación | Página pública `https://<dominio del instituto>/verificar/<código>`, sin pedir DNI, con el DNI **enmascarado** |
| Compartir | El alumno comparte ese mismo link |
| Infraestructura | Una instalación por instituto, cada una con su dominio ([[Épica 19 - Venta multi-instituto]]); `graduation` es módulo **núcleo** |
| Plantillas | Decisión de Gabriel (28-oct): plantillas editables y versionadas por instituto (fondo, logo, sellos, texto con marcadores, dos firmantes, QR, número de registro `NNNNNNN/AAAA`, carga horaria), render con PDFBox; firma digital con validez legal fuera de alcance |
| Revocación | Aceptado el 29-oct: estado `REVOKED` visible en la página pública; reemitir crea un código nuevo |
