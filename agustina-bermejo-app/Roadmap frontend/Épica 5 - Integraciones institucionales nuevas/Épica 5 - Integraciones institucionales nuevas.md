---
proyecto: agustina-bermejo-app
tipo: índice de épica
estado: en curso (75 % sin verificar, relevado el 14-nov-2026; ver Tablero de control)
---

# Épica 5 — Integraciones institucionales nuevas

Dos features nuevas que salieron de los mockups de [[Alumno · Inicio]] y [[Alumno · Opciones]], ninguna bloqueante para el resto del roadmap: avisos del docente hacia sus alumnos (activa RF-DO-08, que estaba pospuesto), y notificaciones por WhatsApp. Ambas son de menor prioridad que las Épicas 1 a 4 — no bloquean ninguna pantalla core, solo enriquecen dos secciones puntuales que hoy quedan con placeholder.

## Fases de esta épica

1. 🔲 **[[Plan de implementación - Avisos del docente]]** — 7 fases: zona horaria, núcleo de avisos, segmentación de destinatarios, envío programado, y tres de frontend. Mockup: [[Docente · Avisos]]. **Diseñada, todavía no implementada.**
   > [[Spec - Avisos del docente]] quedó **obsoleta** (asumía un aviso a toda la comisión, sin caducidad ni segmentos) y se conserva solo como referencia histórica. Para implementar, leer el plan y el documento de la fase correspondiente.
2. 🔲 **[[Spec - Notificaciones por WhatsApp]]** — canal de notificación nuevo, integración con proveedor externo, verificación de número. **Diseñada, todavía no implementada.**

## Por qué quedan últimas

Ninguna de las dos tiene una pantalla que dependa exclusivamente de ellas para funcionar — [[Alumno · Inicio]] y [[Alumno · Opciones]] (Épica 2) se implementan completas sin estas dos features, solo con esas secciones puntuales en estado "próximamente". Se prioriza así para no demorar el resto del roadmap por una integración externa (WhatsApp) que además requiere decisiones de negocio (qué proveedor, costo por mensaje) fuera del alcance técnico de esta documentación.

## Próximos pasos

Sin orden de dependencia entre sí — se pueden tomar en cualquier momento después de que la Épica 2 esté implementada (para tener el punto de integración real en [[Alumno · Inicio]]/[[Alumno · Opciones]] ya construido).
