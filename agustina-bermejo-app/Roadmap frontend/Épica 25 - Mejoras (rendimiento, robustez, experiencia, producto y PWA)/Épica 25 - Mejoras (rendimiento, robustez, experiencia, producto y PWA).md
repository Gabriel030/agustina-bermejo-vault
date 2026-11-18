---
proyecto: agustina-bermejo-app
tipo: índice de épica
estado: en curso (21 % sin verificar, relevado el 14-nov-2026; ver Tablero de control)
relacionado: "[[Épica 24 - Resiliencia, errores y seguridad]], [[Épica 22 - Transacciones en especialistas]]"
---

# Épica 25 — Mejoras: rendimiento, robustez, experiencia, producto y PWA

Pedido de Gabriel (3-nov-2026, textual en lo esencial): una épica específica de mejoras que cubra (1) **rendimiento**, (2) **casos borde, errores, concurrencia e idempotencia**, (3) **revisión de la experiencia**, (4) **revisión de features** para una academia y (5) **PWA** con pruebas de todos los casos de uso.

Esta épica empieza con **investigación**: cada bloque arranca con una fase de diagnóstico con datos medidos, y solo después se implementa. Nada de optimizar a ciegas.

## Bloques y fases

### 25.A Rendimiento (investigación grande)
Objetivo: que la API responda más fluida, que las consultas costosas se cacheen con cuidado y que la información histórica relevante se pueda leer rápido.
- **25.A0 Medición base:** perfilar los endpoints reales con el seed ampliado (datos de volumen razonable: cientos de alumnos, miles de inscripciones/asistencias/notas): latencias p50/p95/p99 por endpoint, consultas lentas (pg_stat_statements, `EXPLAIN ANALYZE`), N+1 (Hibernate statistics), tamaños de respuesta, tiempo de arranque, uso de pool de conexiones. Resultado: tabla de los 20 peores endpoints y consultas.
- **25.A1 Consultas e índices:** índices faltantes, paginación obligatoria, proyecciones en vez de entidades completas, consultas de tableros y reportes (billing dashboard, riesgo de asistencia, legajo, grilla de notas, absence-report).
- **25.A2 Caché:** decidir qué cachear (catálogos, configuración del instituto, esquemas de evaluación, `GET /me/modules`, ofertas académicas) y dónde (en memoria con Caffeine por instituto, HTTP caching con ETag/Cache-Control en lecturas estables, React Query en el front). **Política de invalidación por cada caché** (por evento de dominio, por TTL, por versión): tabla caché → clave → qué la invalida → TTL → riesgo de dato viejo. Guarda con lo que varía: datos por usuario/rol, ventanas de inscripción por fecha, estados de cuenta, notas recién cargadas. Regla: no se cachea nada sin medición previa que lo justifique (ya decidido el 28-oct: "caché solo si hay medición").
- **25.A3 Vistas materializadas e histórico:** evaluar vistas materializadas (o tablas de resumen) para información histórica relevante: resumen de asistencia por inscripción, promedios y condición por cursada, avance por carrera, métricas del dashboard financiero, histórico de cuentas corrientes. Definir política de refresco (programada, por evento, concurrente), costo de almacenamiento y consistencia aceptable por informe. Documento de decisión con alternativas.
- **25.A4 Front:** tamaño del bundle, carga diferida por ruta, memoización de tablas grandes, virtualización de grillas, imágenes y fuentes, Web Vitals (LCP, INP, CLS) medidos con Lighthouse en mobile.
- **25.A5 Pruebas de carga:** escenarios k6/Gatling sobre los flujos críticos (inscripción masiva al abrir ventana, carga de notas en fin de cuatrimestre, corrida mensual de facturación) y presupuesto de rendimiento en CI (alerta si un endpoint empeora).

### 25.B Casos borde, concurrencia e idempotencia
Origen: en esta ronda aparecieron dos dobles reservas de aula por concurrencia (aprobación de modificaciones y creación de comisiones) que ningún test detectaba.
- **25.B1 Inventario de operaciones con riesgo:** recorrer todos los casos de uso que escriben y clasificarlos: ¿tiene lock, restricción única, versión optimista o `Idempotency-Key`? Matriz operación → riesgo (doble envío, carrera, reintento, orden de eventos).
  - Resultado: [[Inventario de operaciones con riesgo de concurrencia e idempotencia (25.B1)]] (3-nov-2026).
- **25.B2 Restricciones en la base como segunda red:** constraint de exclusión en `section_schedule_slot` (aulas), únicos parciales, checks.
- **25.B3 Idempotencia:** `Idempotency-Key` en las escrituras no idempotentes (según el catálogo de errores de 24.1: solo 8 POST la aceptan hoy), reintentos seguros de listeners y jobs.
- **25.B4 Tests de concurrencia:** dos hilos reales con sabotaje verificado para cada operación crítica (cupos, última vacante, notas simultáneas, pagos, aprobaciones, bajas), y tests de propiedades/fuzz para validaciones de fechas, montos y estados.
- **25.B5 Casos borde de dominio:** zonas horarias y cambio de horario, fin de año lectivo, feriados, alumnos en varias carreras, bajas con deuda, reinscripciones, cambios de comisión a mitad de cuatrimestre, datos históricos al cambiar un esquema de evaluación.

### 25.C Revisión de la experiencia
- **25.C1 Auditoría heurística** pantalla por pantalla por rol (Nielsen y los patrones del sistema Vidrio Líquido) con el agente de usabilidad: textos, estados vacíos y de error, jerarquía, accesibilidad (teclado, lector de pantalla, contraste, tamaño táctil de 44 px), mobile.
- **25.C2 Medición real:** pruebas de uso con 3 a 5 personas por rol (alumno, docente, preceptor, administrativo, director) sobre las tareas principales; tiempos y errores.
- **25.C3 Plan de mejoras** priorizado por impacto y esfuerzo.

### 25.D Features para una academia (descubrimiento de producto)
- **25.D1 Investigación:** estudiar competidores y necesidades de academias e institutos (comunicación con familias, campus virtual, agenda y recordatorios, biblioteca, pagos y becas, certificados, constancias, asistencia por QR, calendario académico, mensajería, tablero de riesgo de deserción, encuestas, portal de familias, integración con videollamadas, reportes para dirección, importación masiva de alumnos).
- **25.D2 Propuesta:** lista priorizada con valor para el negocio, esfuerzo, dependencias y riesgo, y qué módulos serían add-on (modelo de venta por instituto). Decisiones a tomar con Gabriel.

### 25.E PWA
- **25.E1 Diagnóstico y diseño:** manifest, service worker (Workbox), estrategia de caché por tipo de recurso (app shell, lecturas, nada de datos sensibles en caché sin cifrado ni expiración), instalación, íconos, pantalla de arranque, actualización de versión, qué funciona sin conexión (lectura de horarios, notas y asistencia ya cargadas; escrituras en cola con reintento; ojo con la política de reintentos e idempotencia de la Épica 24), notificaciones push (opcional, con consentimiento).
- **25.E2 Implementación** y compatibilidad (iOS Safari, Android Chrome, desktop).
- **25.E3 Pruebas de todos los casos de uso en la PWA:** matriz caso de uso × estado (online, offline, conexión lenta, reanudación, actualización de versión, sesión vencida) con Playwright (modo offline y throttling) y Lighthouse PWA; reutiliza los flujos de punta a punta de la Épica 18 (fase 5).

## Orden sugerido
1. 25.A0 y 25.B1 primero (miden y listan sin tocar código de producción) en paralelo.
2. 25.B2 a 25.B4 (robustez) antes que caché: una caché sobre operaciones con carreras multiplica los problemas.
3. 25.A1 a 25.A3 según lo que muestre 25.A0.
4. 25.C y 25.D en paralelo (son de producto).
5. 25.E al final de lo anterior, porque depende de la política de reintentos (Épica 24.2), del contrato de errores (24.1) y de que las pantallas estén estables.

## Decisiones abiertas para Gabriel (cuando se arranque)
1. Caché: ¿solo en memoria de la aplicación (un proceso por instituto) o se acepta Redis? Recomendación: en memoria hasta que una medición demuestre otra cosa (consistente con "no broker externo").
2. Vistas materializadas: ¿se acepta eventual consistencia de minutos en reportes históricos? Recomendación: sí para históricos, no para estados de cuenta ni notas.
3. PWA: ¿funcionamiento offline solo de lectura o también escritura en cola? Recomendación: lectura primero.
4. Pruebas de uso con personas reales: ¿se pueden conseguir 3 a 5 por rol?

## Relación con otras épicas
- Épica 24 (errores y seguridad): comparte el contrato de errores, la idempotencia y los límites de pedidos; 25.B no repite 24 sino que cubre el dominio.
- Épica 22 (transacciones en especialistas): cambia dónde viven las transacciones; conviene coordinar con 25.B4.
- Épica 18, fase 5 (calidad transversal): los flujos de punta a punta son la base de 25.E3.

- Cifrado del cache offline (7-nov, borrador): [[Plan de implementación - Cifrado del cache offline]]
