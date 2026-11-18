---
proyecto: agustina-bermejo-app
tipo: índice de specs de implementación
fecha: 2026-11-05
---

# Specs de implementación (5-nov) — índice

Cada documento trae por paquete: objetivo, prerrequisitos, checklist con rutas y código esqueleto, tests con nombre exacto en inglés, comandos de verificación, archivos que toca y trampas. Todos están contrastados contra `origin/develop` @ 7711e138 (último Flyway: V179).

## Regla de migraciones

Varias specs usan V180 y V181 a la vez. Ninguna número está reservado: cada paquete toma el siguiente número libre en `origin/develop` y `origin/master` al abrir su PR, y los paquetes con migración se mergean uno a uno.

## Documentos

| Épica | Documento | Paquetes | Necesita mockup antes |
|---|---|---|---|
| 4 / 9 / 10 | [[04-09-10 Pendientes de oferta, personas y gestión académica]] | PK-A a PK-G | PK-B, PK-C, PK-D |
| 18 | [[18 Modularización Fase 3 restante]] | P1 a P14 en tres olas | — |
| 19 | [[19 Multi-instituto y consola]] | E19-01 a E19-11 | E19-08, E19-09 |
| 22 | [[22 Transacciones en especialistas]] | fases 22.2 a 22.14 | — |
| 23 / 21 | [[23-21 Certificados]] | P1 a P10 | fronts de P5 a P10 |
| 24 | [[24-A Seguridad y pentest]] | SEC-1 a SEC-8 | — |
| 24 | [[24-B Resiliencia y errores]] | A a D | D |
| 25 | [[25-A Rendimiento y robustez]] | P0 a P7 | — |
| 25 | [[25-B Experiencia, producto y PWA]] | PKG-01 a PKG-09 | ícono, banner offline, aviso de versión, push |
| 26 | [[26-A Dirección B tokens y primitivos]] | P1 a P6 | shell (G1) |
| 26 | [[26-B Migración de pantallas]] | P0 a P12 | por ola |
| 27 | [[27-A Lotes L4-L6]] | ~23 paquetes de auditoría | — |
| 27 | [[27-B Lotes L7-L9]] | P0 a P5 (P0 es un bug real) | P2, P3 |
| 28 | [[28-A D-L2 académico]] | 28A-0 a 28A-11 | 28A-2, 28A-5, 28A-6, 28A-8, 28A-4 |
| 28 | [[28-B D-L3 personas y períodos]] | P1 a P10 | P5, P10 |
| 28 | [[28-C Calendario, modalidad, configuración y notificaciones]] | P1 a P9 | P6, P8 |

## Ya hecho en develop (no relanzar)

DC-09 completo (#516), V-15 backend (#518), choque de docente (#533), feriados backend (#534, #535), períodos para Administrativo y Director (#532), constancias (#531), P28-02 (#537), P28-03 (#536), 22.0 y 22.1, PERF-1 (N+1 de listados), Épica 9 completa.

## Bug real encontrado

`useMyOpenInvoices` (`frontend/src/hooks/useBilling.js:66-80`) trata como lista una respuesta que es un objeto. "Un comprobante cubre varias cuotas" nunca se ofrece. Paquete P0 de [[27-B Lotes L7-L9]].

## Hecho al 6-nov

- Mergeados hasta #546 (incluido #545, carga diferida por ruta: P4 de [[25-A Rendimiento y robustez]]). Los PR anteriores siguen en "Ya hecho en develop".
- Decisiones del formulario de 61 preguntas: [[01 Decisiones (5-nov)]]. Las specs 28-A, 28-B, 28-C, 26-A y 25-A ya las reflejan (líneas "Decidido (5-nov)").

- Mockup 28A-5 (NT-01): [[Docente · Publicar notas]] (mockup en revisión).

- Mockup del alta de alumno por staff (P4a, P4b, P5, S3): [[Staff · Alta de alumno]] (mockup en revisión)
- Mockup de la PWA (ícono, offline, versión nueva, instalación, push; 25-B PKG-04/07): [[PWA · Piezas visibles]] (mockup en revisión)
