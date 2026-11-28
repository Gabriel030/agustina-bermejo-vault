---
proyecto: tribu
tipo: análisis de impacto
estado: vigente (27-nov-2026)
---

# Plan maestro — Impacto del relevamiento y tanda 1

Índice: [[Indice]] · Plan vigente: [[Plan maestro - Iteración 6]] (delta sobre [[Plan maestro - Iteración 5]] y [[Plan maestro - Iteración 4]]) · Resumen operativo: [[Plan de implementación - Tribu MVP]] · Decisiones que se miden: P-102 a P-128 ([[Decisiones pendientes - Relevamiento detallado]], tanda 1) · Brief del relevamiento: [[Brief - Pasar relevamiento a specs]]

Este documento **mide** cuánto cambió el plan después de dos cosas que pasaron el 27-nov-2026, sin editar el plan:

1. El **relevamiento detallado** de la referencia sumó a cada spec una sección "Pantallas en detalle" y una tanda de criterios nuevos.
2. Gabriel decidió **P-102 a P-128** (tanda 1 de las decisiones pendientes), casi todas hacia la paridad con la referencia: imágenes con banco y recorte, deshacer global, tres modos de respuestas, vista previa doble con respuestas de prueba, editor en pantallas chicas, calificación y resultados para el participante, entre otras.

Las semanas usan **S1 = lunes 4-ene-2027** y la semana n empieza el lunes S1 + (n − 1) semanas. Todas las fechas se calcularon con un script de Python, que además reprodujo las fechas de la iteración 6 (S24 = 14-jun-2027, S68 = 17-abr-2028, S79 = 3-jul-2028, D-FB = 2-ago-2028).

## Resumen

- Las specs pasaron de **1.250 a 1.729 criterios (+479)**. De esos, **336 vienen del relevamiento** ("Pantallas en detalle") y **143 de las decisiones P-102 a P-128**.
- Con el factor de 1,3 puntos por criterio son **~623 puntos nuevos**, unas **31 semanas de trabajo de la célula** a 20 puntos por semana.
- **12 releases quedan por encima de su capacidad**. Los peores: **R1a (~228 puntos)**, **R1b (~202)** y **R2a (~198)**, los tres cerca del doble del límite de 100. **R0a (~125)** ya pasa de 100 antes de sumar los cimientos y los spikes.
- **Diferir solo la paridad no alcanza.** Las decisiones P-1xx que se pueden postergar suman ~117 puntos. El exceso antes de D-AC es de ~528. **El grueso del crecimiento (~70 %) es el relevamiento de pantallas, no la paridad.**
- Escenarios:
  - **A**: mantener las fechas y diferir. Exige sacar ~556 puntos a un bloque nuevo después de D-AC, que termina el 13-may-2029.
  - **B**: mantener todo y correr las fechas. **D-LA pasa al 18-dic-2028** (o al 5-mar-2029 si se alinea con el año lectivo) y **D-AC al 9-abr-2029** (o al 11-jun-2029).
  - **C**: una segunda célula desde S12. Mantiene todas las fechas y todo el alcance, con un costo de ~92 persona-semanas.
- **Recomendación: C, con A como respaldo escrito**, y el factor recalibrado con la estimación de R0a del 31-dic-2026 antes de contratar.

---

## 1. Método y supuestos

| # | Supuesto | De dónde sale |
|---|---|---|
| 1 | Se cuentan IDs únicos de criterio por spec (`| F2-123 |`, `| G-12 |`, `| DS-40 |`, etc.) | Igual que el conteo del [[Plan de implementación - Tribu MVP]] |
| 2 | La línea de base es el conteo del Plan de implementación "después de aplicar la iteración 6": 1.250 criterios | Plan de implementación, sección "Criterios de aceptación y tests" |
| 3 | Factor de **1,3 puntos por criterio** hasta etiquetar | Principio 10 del plan |
| 4 | Célula: **20 puntos por semana** nominales. Capacidad de un release = semanas de trabajo × 20: 5 + 1 → 100; 4 + 1 → 80; 3 + 1 → 60. Tope duro de 100 por release | Iteraciones 5 y 6, sección 14 |
| 5 | Los puntos base de cada release son los de la iteración 6, que ya aplican P-96: P1 y P2 en 60 | Iteración 6, sección 4 |
| 6 | Cada criterio nuevo se asigna al release que construye su pantalla o su comportamiento según el mapeo del plan: F1 → R0a/R0b; F2 y F3 → R1a/R1b, salvo las "Herramientas" de F3 → P1; F4 y la parte de resultados e historial de F7 → R2a; el resto de F7 → R2b; F5 → P1; F6 → P2; F10 → R4a; 8.1 y `/planes` → R4b; checkout, paywalls y facturación → R4c; F9 → R6 | Iteraciones 4 a 6 |
| 7 | Los criterios del Sistema de diseño (DS) se asignan al release que usa el componente por primera vez. La línea de base los contaba aparte (23) y no los repartía | Criterio propio, explicado en la sección 3 |
| 8 | **P-118 (editor en pantallas chicas) se asigna a R1b.** DP-17 lo ponía en R1a, pero la paridad de acciones (P2.22) incluye las de diseño e imágenes, que llegan en R1b | Criterio propio |
| 9 | **Sensibilidad**: los criterios de "Pantallas en detalle" son más finos que los originales (un estado, un texto, un atajo). Se muestra también el resultado con **0,7 puntos** por criterio del relevamiento, y 1,3 para los de decisiones | La regla es 1,3; el 0,7 es solo para medir el riesgo |
| 10 | El factor por criterio **subestima** los ítems de infraestructura: P-115 (cada mutación del editor como comando), P-117 (proveedores externos), P-118 (tres layouts) y P-112 (sesión de prueba). DP los marcaba como L | Decisiones pendientes, DP-11, DP-14, DP-16 y DP-17 |

La spec de la Fase 2 la estaba editando otro agente en paralelo. Se volvió a contar al final (27-nov, 15:31): **193 criterios**, con F2.10 (P-118) ya escrita.

---

## 2. Criterios por spec: antes y ahora

| Spec | Base (Plan de implementación) | Hoy | Δ | Δ del relevamiento | Δ de P-102 a P-128 |
|---|---:|---:|---:|---:|---:|
| Fase 1 · Sesión en vivo y unión | 84 | 113 | **+29** | 18 (F1.7) | 11 (F1.8) |
| Fase 2 · Editor y opción múltiple | 77 | 193 | **+116** | 53 (F2.8) | 63 (F2.9: 35; F2.10, P-118: 28) |
| Fase 3 · Modo presentación | 73 | 118 | **+45** | 26 (F3.11) | 19 (F3.12) |
| Fase 4 · Quiz competitivo | 58 | 91 | **+33** | 18 (F4.7) | 15 (F4.8) |
| Fase 5 · Nube y abiertas | 40 | 68 | **+28** | 28 (F5.7) | — |
| Fase 6 · Escalas, ranking y Q&A | 50 | 83 | **+33** | 33 (F6.5) | — |
| Fase 7 · Resultados y exportación | 45 | 86 | **+41** | 26 (F7.7) | 15 (F7.8) |
| Fase 8.1 · Grilla | 63 | 63 | 0 | — | — |
| Fase 8 · Cobro | 203 | 229 | **+26** | 26 (F8.32) | — |
| Fase 8.2 · Consola | 136 | 136 | 0 | — | — |
| Fase 9 · Colaboración | 61 | 89 | **+28** | 28 (F9.9) | — |
| Fase 10 · Biblioteca y plantillas | 60 | 103 | **+43** | 43 (F10.9) | — |
| Fase 10.1 · Sitio de marketing | 44 | 44 | 0 | — | — |
| Fase 11 · IA (MCP) | 25 | 25 | 0 | — | — |
| Fase 12 · Evaluaciones | 90 | 90 | 0 | — | — |
| Multilenguaje (i18n) | 48 | 48 | 0 | — | — |
| Notificaciones | 70 | 70 | 0 | — | — |
| Sistema de diseño | 23 | 80 | **+57** | 37 (DS-24 a DS-60) | 20 (DS-61 a DS-80) |
| **Total** | **1.250** | **1.729** | **+479** | **336** | **143** |

Lectura: el crecimiento se concentra en lo que ve el docente en clase: editor, presentación, quiz y resultados (F2, F3, F4 y F7 suman +235). Lo que no tiene pantalla de la referencia no se movió: cobro de fondo, consola, evaluaciones, IA e i18n.

---

## 3. De qué release es cada crecimiento

| Release | Fechas (iteración 6) | Δ del relevamiento | Δ de decisiones | Δ total | Detalle |
|---|---|---:|---:|---:|---|
| **R0a** | S1–S6 · 4-ene → 14-feb-2027 | 22 | 9 | **+31** | F1.7 (`/join`, nombre, lobby: 18); P-102 "Saltar" (F1-103 a F1-106) y P-106 presentador ausente (F1-109 a F1-113); DS-31, DS-37, DS-49 y DS-55 |
| **R0b** | S7–S11 · 15-feb → 21-mar-2027 | 0 | 2 | **+2** | P-105 canal de unión (F1-107, F1-108) |
| **R1a** | S12–S17 · 22-mar → 2-may-2027 | 74 | 26 | **+100** | F2.8 núcleo (44); F3.11 barra, panel de unión, fin, reacciones (21); P-110 (F2-131 a F2-133, F3-107 a F3-110), P-111 banner (F2-134), P-113 (F2-139 a F2-142), P-115 (F2-143 a F2-148), P-106 (F3-112); DS de núcleo (9) y DS de P-110, P-114 y P-115 (7) |
| **R1b** | S18–S23 · 3-may → 13-jun-2027 | 16 | 67 | **+83** | F2.8 de diseño, color, imagen e idioma (9); F3.11 cuenta regresiva (2); **P-118 (F2.10: 28)**; P-117 (F2-149 a F2-154), P-112 (F2-136 a F2-138), P-119 (F2-155 a F2-157), P-121 (F2-158, F2-159), P-122 (F2-160, F2-161), P-123 (F2-162 a F2-165), P-108 (F3-100, F3-101), P-109 (F3-102 a F3-106); DS (5 + 12) |
| **R2a** | S24–S29 · 14-jun → 25-jul-2027 | 41 | 39 | **+80** | F4.7 (18); F7.7 resultados e historial (22); F4.8 (15); F7.8 (15); P-124 y P-128 en F3 (F3-111, F3-113 a F3-118); P-111 en F2 (F2-135); DS-34 y DS-78 |
| **R2b** | S30–S35 · 26-jul → 5-sep-2027 | 4 | 0 | **+4** | Exportación de F7.7 (F7-58, F7-64 a F7-66) |
| R3a, R3b | S36–S47 | 0 | 0 | 0 | Fase 12 sin cambios |
| **P1** | S48–S51 · 29-nov → 26-dic-2027 | 31 | 0 | **+31** | F5.7 (28) + "Herramientas" de F3.11 (F3-87 a F3-89) |
| **P2** | S54–S57 · 10-ene → 6-feb-2028 | 37 | 0 | **+37** | F6.5 (33) + DS de `Slider` y `SortableList` (4) |
| **R4a** | S58–S63 · 7-feb → 19-mar-2028 | 50 | 0 | **+50** | F10.9 (43) + DS de biblioteca, navegación y temas (7) |
| R4o | S64–S67 | 0 | 0 | 0 | Fase 8.2 sin cambios |
| **R4b** | S68–S73 · 17-abr → 28-may-2028 | 19 | 0 | **+19** | F8.32 `/planes`, chips y banners de plan (F8-204 a F8-213, F8-219 a F8-222) + DS de planes y banners (5) |
| **R4c** | S74–S78 · 29-may → 2-jul-2028 | 14 | 0 | **+14** | F8.32 paywalls y Facturación (F8-214 a F8-218, F8-223 a F8-229) + DS-30, DS-47 |
| **R6** | S79–S84 · 3-jul → 13-ago-2028 | 28 | 0 | **+28** | F9.9 |
| **Total** | | **336** | **143** | **+479** | |

---

## 4. Puntos por release, recalculados

Puntos nuevos = puntos base + Δ criterios × 1,3. La columna de sensibilidad usa 0,7 para los criterios del relevamiento y 1,3 para los de decisiones.

| Release | Semanas | Capacidad | Base (criterios / puntos) | Nuevo (criterios / puntos) | Exceso | Sensibilidad (0,7) | Estado |
|---|---|---:|---|---|---:|---:|---|
| **R0a** | 5 + 1 | 100 | 65 / 85 + cimientos y spikes | 96 / **125** + cimientos y spikes | **+25** (más C1, C16, C18, S5 y S8) | 112 | 🔴 Pasa de 100 antes de estimar los cimientos |
| R0b | 4 + 1 | 80 | 64 / 83 | 66 / **86** | +6 | 86 | 🟡 Ya estaba en 83; dentro del tope de 100 |
| **R1a** | 5 + 1 | 100 | 75 / 98 | 175 / **228** | **+128** | 184 | 🔴 Más del doble |
| **R1b** | 5 + 1 | 100 | 72 / 94 | 155 / **202** | **+102** | 192 | 🔴 El doble |
| **R2a** | 5 + 1 | 100 | 72 / 94 | 152 / **198** | **+98** | 173 | 🔴 Casi el doble |
| **R2b** | 5 + 1 | 100 | 76 / 99 | 80 / **104** | +4 | 102 | 🟡 Pasa de 100 por poco |
| R3a | 5 + 1 | 100 | 75 / 98 | 75 / 98 | — | 98 | 🟢 |
| R3b | 4 + 1 (+1 de holgura) | 80 | 60 / 78 | 60 / 78 | — | 78 | 🟢 Su holgura (S47) ya es el colchón de P1 (P-96) |
| **P1** | 3 + 1 | 60 | 50 / 60 (con el corte de P-96) | 81 / **100** | **+40** | 82 | 🔴 |
| **P2** | 3 + 1 | 60 | 50 / 60 (con el corte de P-96) | 87 / **108** | **+48** | 86 | 🔴 Pasa de 100 aun con 5 + 1 |
| **R4a** | 5 + 1 | 100 | 66 / 86 (+ hasta 14 del corte de R0a, P-99) | 116 / **151** | **+51** | 121 | 🔴 Ya no puede recibir el corte de R0a |
| R4o | 3 + 1 | 60 | 45 / 60 | 45 / 60 | — | 60 | 🟢 |
| **R4b** | 5 + 1 | 100 | 70 / 91 | 89 / **116** | **+16** | 104 | 🔴 |
| **R4c** | 4 + 1 | 80 | 55 / 72 | 69 / **90** | **+10** | 82 | 🔴 Sobre su capacidad de 4 semanas |
| **R6** | 5 + 1 | 100 | 70 / 91 | 98 / **127** | **+27** | 111 | 🔴 Después de D-AC: no mueve hitos |
| R7 | 2 + 1 | 40 | 28 / 40 | 28 / 40 | — | 40 | 🟢 |

**Exceso acumulado:** ~502 puntos antes de D-LA, **~528 antes de D-AC** y ~556 contando R6. Con la sensibilidad de 0,7, el exceso antes de D-AC baja a ~344 puntos. Sigue siendo más de 17 semanas de la célula, así que **la conclusión no depende del factor**: R1a, R1b y R2a pasan de 100 en cualquier caso.

**R0a, aparte.** Su corte de respaldo (P-97, P-99) se diseñó para recortar hasta ~17 puntos y mandarlos a R4a, que tenía unos 14 libres. Hoy R0a pasa de 100 por ~25 puntos **antes** de sumar C1, C16, C18, S5 y S8, y R4a está 51 puntos arriba. **El destino del corte de R0a ya no existe** (pregunta 3).

---

## 5. Cuánto pesa cada decisión P-102 a P-128

| Decisión | Criterios nuevos | Puntos (×1,3) | Release | ¿Se puede diferir sin romper el núcleo? | Si se difiere, qué queda mientras tanto |
|---|---:|---:|---|---|---|
| **P-118** Editor en pantallas chicas, tres layouts | 28 | **36,4** (L real) | R1b | Sí | Aviso "El editor funciona mejor en una pantalla más grande", con Vista previa, Presentar y Resultados (DP-17 A). **Reabre P-118** |
| **P-128** Calificación con 5 estrellas + "Ver los resultados" en el celular | 19 | **24,7** | R2a | Sí | "Ver los resultados" (7 criterios, 9,1 puntos) se difiere sin costo. La calificación (12 criterios, 15,6 puntos) se puede dejar o diferir |
| **P-117** Banco de fotos, ilustraciones y GIFs, recorte, 8 layouts | 11 | **14,3** (L real) | R1b | Sí, salvo formatos y 15 MB | Subida propia con GIF, AVIF y HEIC a 15 MB (F2-149, DS-69) y un layout. El banco, el recorte y los layouts se difieren (9 criterios) |
| **P-110** Tres modos de mostrar respuestas | 10 | 13,0 | R1a y R2a | Solo "Privadas" | "En vivo" y "Al hacer clic", con default "Al hacer clic" y "Aplicar a todas". "Privadas" (F2-132, F3-110, F7-74, F7-75) se difiere |
| **P-115** Deshacer y rehacer global | 9 | **11,7** (L real) | R1a | Sí | Deshacer de tipeo por campo (F2-101). Conviene sumar el `Toast` "Deshacer" de DP-14 B para los borrados sin confirmación. **Reabre P-115** |
| P-102 "Saltar" en la pantalla de nombre | 7 | 9,1 | R0a y R2a | No conviene: es la métrica de entrada de R0a | — |
| P-109 Vista del participante como panel | 6 | 7,8 | R1b | Sí | Ventana aparte (F3-32) |
| P-119 Ayuda "?" con modal de videos | 6 | 7,8 | R1b | El modal sí (3 criterios) | Diálogo de atajos y link al centro de ayuda. Además, **los videos hay que producirlos** |
| P-106 Aviso de presentador ausente | 6 | 7,8 | R0a | **A R0b** (lo preveía DP-05) | — |
| P-112 Vista previa doble con respuestas de prueba | 5 | 6,5 (L real) | R1b y R2a | Sí | Vista previa solo en el celular (F2-65) |
| P-111 Banner de resultados en el editor | 4 | 5,2 | R1a y R2a | Barato; conviene dejarlo | — |
| P-113 Máximo de selecciones | 4 | 5,2 | R1a | Barato | — |
| P-123 Respuesta correcta en opción múltiple | 4 | 5,2 | R1b | Sí | Respuesta correcta solo en quiz y evaluaciones |
| P-108 Cuenta regresiva personalizada | 3 | 3,9 | R1b | Barato | — |
| P-114 `NumberInput` con ajuste explicado | 3 | 3,9 | R1a | No: es una regla del DS | — |
| P-121 Avisos de accesibilidad | 3 | 3,9 | R1b | Barato | — |
| P-124 Revelado automático del quiz | 3 | 3,9 | R2a | No: cambia la máquina de estados | — |
| P-105 Canal de unión | 2 | 2,6 | R0b | No | — |
| P-122 Columnas y animar ítems en Texto | 2 | 2,6 | R1b | Sí | Una columna |
| P-126 Top 10 y podio | 2 | 2,6 | R2a | Barato | — |
| P-127 Tres temas de música | 2 | 2,6 | R2a | Parcial | Un tema (DP-26 A). Baja de tres licencias a una |
| P-116 Límites de la referencia | 1 | 1,3 | R1a y R2a | No: es esquema | — |
| P-120 Badge de Resultados | 1 | 1,3 | R2a | No | — |
| P-125 Animación del ranking sin salto | 1 | 1,3 | R2a | No | — |
| P-103, P-104, P-107 | 0 | 0 | R0a y R1a | — | Cambiaron criterios existentes, no sumaron |
| DS-80 (transversal) | 1 | 1,3 | R1b | — | — |
| **Total** | **143** | **~186** | | **Diferible: ~117 puntos** | |

**Diferible** = P-118 completa (36,4) + P-128 completa (24,7) + banco, recorte y layouts de P-117 (11,7) + "Privadas" de P-110 (5,2) + P-115 (11,7) + P-109 (7,8) + modal de P-119 (3,9) + P-112 (6,5) + P-123 (5,2) + P-122 (2,6) + dos temas de P-127 (1,3) ≈ **117 puntos**. Es el 22 % del exceso. El resto, ~410 puntos, son criterios de "Pantallas en detalle".

---

## 6. Opciones por release excedido

Cada fila tiene tres caminos: **diferir** (qué se mueve y a dónde), **partir** el release, o **aceptar el corrimiento** (cuántas semanas se corre todo lo que sigue, si se toma solo ese camino).

| Release | Exceso | Diferir (concreto) | Partir | Correr la fecha |
|---|---:|---|---|---|
| **R0a** | +25 y cimientos | P-106 (F1-109 a F1-113, 6,5 puntos) a R0b, como preveía DP-05. Corte de respaldo (I18N.B, reconexión, arnés de 1.000) **con destino nuevo**: célula B (escenario C) o R8 (escenario A). Estados secundarios de F1.7 (F1-89 contador de 429, F1-98 chip "+N", F1-100 medidas del lobby, F1-101) a R0b+ | R0a (100) + R0a+ (2 + 1) | +3 semanas (S1 se queda; todo lo demás, +3) |
| R0b | +6 | Absorber en su semana de margen, como ya pasaba con 83, o pasar P-105 a R1a | — | +1 si no entra |
| **R1a** | +128 | P-115 (11,7) y "Privadas" de P-110 (2,6) a R8. De F2.8: atajos del riel y menú contextual (F2-85 a F2-91), catálogo con teclado y vista previa al pasar (F2-92 a F2-94), formato enriquecido (F2-96, F2-97, F2-127, F2-128), animaciones de layout (F2-129, F2-130). De F3.11: barra y tooltips (F3-74 a F3-78) y modal de atajos y slug (F3-96, F3-97). Suma ~35 puntos más: **no alcanza** | R1a (núcleo para pilotos, 100) + R1a+ (100) + R1a++ (28) | +9 semanas: los pilotos pierden el 1.er cuatrimestre de 2027 |
| **R1b** | +102 | **P-118 (36,4)**, P-117 banco, recorte y layouts (11,7), P-109 (7,8), P-112 (3,9), modal de P-119 (2,6 + DS-74), P-122 (2,6), P-123 (5,2) a R8: ~71 puntos. El resto, ~31 puntos de F2.8 y DS, a R1b+ | R1b (100) + R1b+ (4 + 1) | +6 semanas; **K2 despliega con R1b**, así que D-PV se corre salvo que K2 se desacople (escenario B) |
| **R2a** | +98 | P-128 (24,7) y dos temas de P-127 (1,3) a R8. Selector de resultados con el teclado y estados de F7.7 (F7-46, F7-49 a F7-53, F7-59 a F7-63, F7-67, F7-68) a R2b+ (~18) | R2a (quiz + resultados, 100) + R2a+ (100) | +6 semanas |
| R2b | +4 | F7-58 (Excel de una pregunta) y F7-64 a F7-66 al etiquetar: el corte de respaldo de R2b los saca | — | 0 si se corta |
| **P1** | +40 | El corte de P-96 pasa de ~5 a **~40 puntos**: con P-101, los criterios de F5.7 menos pedidos van a después de D-AC | P1 a 5 + 1: usa S47 (holgura de R3b) + 1 semana más | +2 semanas |
| **P2** | +48 | El corte de P-96 pasa de ~5 a **~48 puntos** (F6.5 menos pedidos) | P2 (3 + 1) + P2+ (3 + 1) | +4 semanas |
| **R4a** | +51 | F10.9: selección múltiple, árbol con teclado, filtros y estados vacíos (F10-67 a F10-89) a R8. **Deja de ser el destino del corte de R0a** (P-99) | R4a (100) + R4a+ (3 + 1) | +4 semanas: D-LA se corre |
| **R4b** | +16 | F8-211 a F8-213 (tabla fija, celular, preguntas frecuentes) y DS-44 a R5, que no construye | — | +2 semanas: D-AC se corre, D-LA no (D-LA es el primer día de R4b) |
| **R4c** | +10 | Pulido de Facturación (F8-224 a F8-229) a las semanas posteriores a D-AC; los paywalls (F8-214 a F8-218) se quedan | — | +1 semana: D-AC se corre |
| **R6** | +27 | F9.9 a un R6+ de 2 + 1 | R6 (100) + R6+ (2 + 1) | +3 semanas para R6 y R7; ningún hito se mueve |

---

## 7. Escenarios

### A — Fechas fijas: diferir la paridad y triar las pantallas

**Qué es.**
- Todos los releases vuelven a su capacidad.
- Lo que sobra va a un bloque nuevo, **R8 · Paridad y pulido**, después de R7.
- Primero salen las decisiones diferibles de la sección 5 (~117 puntos).
- Después, al etiquetar cada release con el ranking de P-101, los criterios de "Pantallas en detalle" que no entran (~410 puntos, unos 315 criterios).

| Hito | Fecha |
|---|---|
| D-PV | S24 · 14-jun-2027 (igual) |
| D-LA | S68 · 17-abr-2028 (igual) |
| D-AC | S79 · 3-jul-2028 (igual) |
| D-FB | 2-ago-2028 (igual) |
| Fecha límite de pilotos (ola 1) | 2-oct-2028 (igual) |
| **R8 · Paridad y pulido** (~556 puntos con R6+) | **S88–S123 · 4-sep-2028 → 13-may-2029** (5 × (5 + 1) + (3 + 1), con el receso S104–S105 adentro) |

**Consecuencias.**
- **Reabre 10 decisiones** que Gabriel tomó a favor de la paridad: P-109, P-110 en parte, P-112, P-115, P-117 en parte, P-118, P-119 en parte, P-122, P-123 y P-128. Para P-115 y P-118 hay que decidir qué se ve mientras tanto (sección 5).
- La paridad que Gabriel eligió llega a los clientes **un año después de lo pensado**. Los pilotos y la ola 1 de la preventa compran sobre la versión sin paridad.
- **No ahorra todo lo que parece.** Muchos criterios del relevamiento son estados de error, vacíos y sin red (F1-89, F1-90, F2-124, F7-68, F10-85). Si se difieren, la célula igual los resuelve al construir, pero improvisando y sin test. Por eso el triaje de P-101 tiene que dejar adentro todo estado de error o de carga, y diferir solo el pulido: atajos, animaciones y tooltips.
- Preventa: sin cambios (P-92, D73).

### B — Todo el alcance, fechas corridas

**Qué es.** Cada release se parte en bloques de ≤ 100 puntos (5 + 1) y la secuencia se corre. Se respeta el receso de fin de año (S52–S53 y S104–S105).

| Release | Puntos | Semanas | Fechas |
|---|---:|---|---|
| R0a | 125 | 5 + 1 · 2 + 1 | S1–S9 · 4-ene → 7-mar-2027 |
| R0b | 86 | 5 + 1 | S10–S15 · 8-mar → 18-abr-2027 |
| R1a | 228 | 5 + 1 · 5 + 1 · 2 + 1 | S16–S30 · 19-abr → 1-ago-2027 |
| R1b | 202 | 5 + 1 · 5 + 1 | S31–S42 · 2-ago → 24-oct-2027 |
| R2a | 198 | 5 + 1 · 5 + 1 (+ receso) | S43–S56 · 25-oct-2027 → 30-ene-2028 |
| R2b | 104 → 100 con su corte | 5 + 1 | S57–S62 · 31-ene → 12-mar-2028 |
| R3a | 98 | 5 + 1 | S63–S68 · 13-mar → 23-abr-2028 |
| R3b | 78 | 4 + 1 + 1 | S69–S74 · 24-abr → 4-jun-2028 |
| P1 | 100 | 5 + 1 | S75–S80 · 5-jun → 16-jul-2028 |
| P2 | 108 | 5 + 1 · 1 + 1 | S81–S88 · 17-jul → 10-sep-2028 |
| R4a | 151 | 5 + 1 · 3 + 1 | S89–S98 · 11-sep → 19-nov-2028 |
| R4o | 60 | 3 + 1 | S99–S102 · 20-nov → 17-dic-2028 |
| R4b (**D-LA**) | 116 | 5 + 1 · 1 + 1 (+ receso) | S103–S112 · 18-dic-2028 → 25-feb-2029 |
| R4c | 90 | 5 + 1 | S113–S118 · 26-feb → 8-abr-2029 |

| Hito | Plan (iteración 6) | **B directo** | **B' alineado al año lectivo** |
|---|---|---|---|
| D-PV | S24 · 14-jun-2027 | S24 si K2 se desacopla de R1b; si no, después de R1b (S43 · 25-oct-2027). Recomendado: **después de R1a, S31 · 2-ago-2027** | Igual que B |
| Cierre de la ola 1 | 31-oct-2027 | 31-oct-2027 (D-PV en S24) o **30-nov-2027** (D-PV en S31, por el tope de D73) | Igual que B |
| Ola 2 (regla D73: R4a + 7 días) | 14-feb → 31-mar-2028 | **18-sep → 3-nov-2028** | Igual por la regla. **P-92 ("feb–mar") hay que redecidirla** |
| **D-LA** | S68 · 17-abr-2028 | **S103 · 18-dic-2028** (+35 semanas) | **S114 · 5-mar-2029** |
| **D-AC** | S79 · 3-jul-2028 | **S119 · 9-abr-2029** (+40 semanas) | **S128 · 11-jun-2029** |
| D-PA | 21-jul-2028 | 27-abr-2029 | 29-jun-2029 |
| **D-FB** | 2-ago-2028 | **9-may-2029** | **11-jul-2029** |
| Fecha límite de pilotos | 2-oct-2028 | **9-jul-2029** | **11-sep-2029** |

**Consecuencias.**
- **Pilotos.** R1a termina el 1-ago-2027 y no el 2-may. Los pilotos **pierden el 1.er cuatrimestre de 2027** y arrancan en el 2.º. Las evaluaciones (R3a–R3b) pasan al 1.er cuatrimestre de 2028.
- **D-LA directo cae el 18-dic-2028**, en vacaciones de verano. Contradice el chequeo de calendario del plan (lanzar en el primer mes de clases). Por eso B' lo lleva al **5-mar-2029**. Las 11 semanas entre R4o (termina S102) y D-LA (S114) se usan para adelantar R6.
- **Preventa, ola 1 (P-92).** Si D-PV se queda en S24, la preventa se vende antes de que algún piloto haya dado una clase. Llevarla a S31 la acorta a ~17 semanas (2-ago → 30-nov-2027).
- **Ola 2 (P-92).** Con la regla de D73 abre en sep-2028. Eso ya no es "feb–mar antes del lanzamiento": con B' queda a 4 meses de D-LA. Hay que redecidir P-92 o la regla.
- **Fecha límite de los pilotos (P-94).** **B se tiene que decidir antes de abrir la ola 1.** Si la ola 1 abre con el plan actual, sus facturas imprimen 2-oct-2028 y, con D-AC en 2029, **todos los pilotos de la ola 1 ganan el derecho al reembolso completo desde el 2-oct-2028**. Una fecha impresa no se cambia nunca (principio 12).
- **No pilotos (D72).** El job de extensión les regala cobertura mientras el checkout no abre:

  | Comprador | Plan | B | B' |
  |---|---:|---:|---:|
  | Pagó el 14-jun-2027 | 49 días | **329 días** | **392 días** |
  | Pagó el 31-oct-2027 | 0 días | **190 días** | **253 días** |

- **Primer peso del motor:** ~9 a 11 meses después que en el plan.
- **Costo de equipo.** La célula principal (2 o 3 personas) trabaja ~35 a 40 semanas más antes de D-AC, y el carril de cobro (1 persona) ~40 semanas más. Son ~125 a 160 persona-semanas, sin contar el ingreso que se demora.

### C — Segunda célula desde S12 (variante de capacidad)

**Qué es.** Una **célula B de 2 personas desde S12 (22-mar-2027)**, nombrada antes del **1-mar-2027**.
- Toma el **exceso de cada release** y lo entrega "un release después": el núcleo para pilotos sale con la célula principal y el detalle llega ~5 semanas más tarde.
- Toma **P1 y P2 completos**.
- La célula principal usa los huecos que deja P1/P2 para hacer R4a entero.
- Supone 20 puntos por semana para B (como la variante de la iteración 6), con 4 semanas al 50 % para el arranque.

| Bloque de la célula B | Semanas | Contenido | Puntos |
|---|---|---|---:|
| B0 | S12–S16 · 22-mar → 25-abr-2027 (arranque) | R0a+ (incluye el corte de respaldo de R0a, que deja de ir a R4a), R0b+, primeros 9 de R1a+ | ~40 |
| B1 | S17–S22 · 26-abr → 6-jun-2027 | R1a+ (P-115, "Privadas" de P-110, F2.8 y F3.11 que no entraron) | 100 |
| B2 | S23–S28 · 7-jun → 18-jul-2027 | Resto de R1a+; R1b+ (**P-118**, P-117 banco y recorte, P-109, P-112) | 100 |
| B3 | S29–S34 · 19-jul → 29-ago-2027 | Resto de R1b+; R2a+ (P-128, F7.7 que no entró) | 100 |
| B4 | S35–S40 · 30-ago → 10-oct-2027 | Resto de R2a+, R2b+, P1 (empieza) | 100 |
| B5 | S41–S46 · 11-oct → 21-nov-2027 | Resto de P1, P2 (empieza) | 100 |
| B6 | S47–S57 · 22-nov-2027 → 6-feb-2028 (con el receso adentro) | Resto de P2 (~32) y ~16 % de holgura | ~32 + holgura |

| Célula principal | Semanas | Cambio |
|---|---|---|
| R0a a R3b | Igual que la iteración 6 | Cada release se etiqueta en ≤ 100; lo que sobra va a la célula B |
| R4a completo (151) | **S48–S59** · 29-nov-2027 → 20-feb-2028 (con el receso adentro) | Usa las semanas de P1 y P2. La revisión de la lista de precios (7-feb-2028) y la apertura de la ola 2 siguen ancladas a su fecha (D71, D73): son eventos de la CLI, no del código de R4a |
| R4o | **S60–S63** · 21-feb → 19-mar-2028 | Entrada: R4a y F82.1 en staging (F82.1 termina en S59) ✓ |
| Colchón | **S64–S67** · 20-mar → 16-abr-2028 | Absorbe R4b+ (16), R4c+ (10) y lo que falte de los cimientos de R0a |
| R4b, R4c, R5, R6, R7 | Igual | R6+ (27) en la semana de margen de R6 o en un 2 + 1 después |

| Hito | Fecha |
|---|---|
| D-PV, D-LA, D-AC, D-FB, olas y fecha límite | **Iguales a la iteración 6** (14-jun-2027, 17-abr-2028, 3-jul-2028, 2-ago-2028, P-92 y 2-oct-2028) |

**Costo y riesgos.**
- **Costo:** 2 personas × 46 semanas = **~92 persona-semanas**, menos que las ~125 a 160 de B y sin demorar ingresos.
- **Riesgo 1 — dos células en el mismo código.** Las dos trabajan sobre el editor y la presentación. Mitigación: la célula B es dueña de piezas separables.
  - Componentes nuevos del DS de la sección 5.
  - `StockMediaProvider` e `ImageTranscoder`.
  - Los dos layouts chicos de P-118 (`EditorShellCompact`, `EditorShellMobile`).
  - `EditorHistory` de P-115, con una revisión cruzada obligatoria porque toca todas las mutaciones.
  - Fases 5 y 6 enteras.
- **Riesgo 2 — la célula B rinde menos.** Si rinde 14 puntos por semana y no 20, su capacidad hasta S57 baja de ~700 a ~490 puntos y no alcanza para los ~571 de su cola. En ese caso P-118 y P-117 (banco) pasan a R8, como en A.
- **Riesgo 3 — P1 y P2 se etiquetan antes.** Pasan de noviembre a **~13-ago-2027**, con menos datos de pilotos para el ranking de P-101.
- **Opcional.** Con la holgura de B6 y algo más de tiempo, la célula B podría además tomar O3a y O3b, como en la variante de la iteración 6, y adelantar D-AC. No se calcula acá.

### Comparación

| | A · Fechas fijas | B · Fechas corridas | B' · Alineado al año lectivo | **C · Segunda célula** |
|---|---|---|---|---|
| D-LA | 17-abr-2028 | 18-dic-2028 | 5-mar-2029 | **17-abr-2028** |
| D-AC | 3-jul-2028 | 9-abr-2029 | 11-jun-2029 | **3-jul-2028** |
| D-FB | 2-ago-2028 | 9-may-2029 | 11-jul-2029 | **2-ago-2028** |
| Paridad P-102 a P-128 | ~117 puntos después de D-AC (hasta may-2029) | Completa, en su release | Completa | **Completa; el detalle llega 1 release después** |
| Pantallas en detalle | ~410 puntos a R8 | Completas | Completas | **Completas** |
| Pilotos en el 1.er cuatrimestre de 2027 | Sí | No | No | **Sí** |
| Preventa (P-92, P-94) | Sin cambios | Ola 2 y fecha límite a redecidir; 190 a 329 días regalados | 253 a 392 días regalados | **Sin cambios** |
| Costo extra | 0, pero reabre 10 decisiones | ~125 a 160 persona-semanas + ~9 meses sin ingresos del motor | Lo mismo que B + ~2 meses | **~92 persona-semanas** |
| Riesgo principal | Producto menos pulido en el lanzamiento; estados improvisados | El año comercial | El año comercial | Coordinar dos células; contratar a tiempo |

---

## 8. Recomendación

**C, con A escrito como respaldo, y con el factor recalibrado antes de contratar.**

1. **Medir el factor real con R0a** (31-dic-2026, P-97).
   - F1.7 y F1.8 tienen 29 criterios del mismo tipo que el resto del relevamiento. La estimación S/M/L de Gabriel y el agente dice cuánto pesa de verdad un criterio de "Pantallas en detalle".
   - Si da ~0,7 o menos, el exceso antes de D-AC baja de ~528 a ~344 puntos. La célula B puede terminar alrededor de S41 en lugar de S57, o ser de una sola persona.
2. **Decidir el escenario antes del 15-ene-2027**, con la validación de R0a hecha (4 y 5-ene). Así la célula B se nombra antes del 1-mar-2027 y empieza en S12.
3. **Si la célula B no está confirmada el 1-mar-2027, se aplica A** en este orden, release por release, al etiquetar:
   1. P-118 (con el aviso de DP-17 A mientras tanto);
   2. P-128;
   3. P-117 banco, recorte y layouts;
   4. P-115 (con el `Toast` "Deshacer" de DP-14 B);
   5. P-109;
   6. P-112;
   7. "Privadas" de P-110;
   8. el modal de P-119;
   9. P-123;
   10. P-122;
   11. dos de los tres temas de P-127;
   12. después, el pulido de "Pantallas en detalle" con el ranking de P-101, sin sacar nunca estados de error, de carga ni de accesibilidad.
4. **B no se recomienda.** Corre D-LA fuera del año lectivo, hace perder el 1.er cuatrimestre de 2027 a los pilotos y fuerza a redecidir P-92. Si aun así se elige, **tiene que decidirse antes del 14-jun-2027** (apertura de la ola 1), para que las facturas de los pilotos impriman la fecha límite nueva.
5. **En cualquier escenario, R0a necesita un destino nuevo para su corte de respaldo**, porque R4a ya no tiene lugar. La recomendación es la célula B (C) o R8 (A), y aplicar ya P-106 a R0b, como preveía DP-05.

---

## 9. Dependencias externas nuevas

| Dependencia | Viene de | Qué hace falta | Cuándo | Riesgo |
|---|---|---|---|---|
| **Banco de fotos** (candidatos a verificar: Unsplash, Pexels, Pixabay) | P-117, F2-150, F2-151 | Elegir el proveedor y revisar su licencia: atribución, si obliga a enlazar al original o permite copiar a `BlobStorage`, aviso de descarga, cuota y aprobación de la clave de producción | Antes de etiquetar R1b (o R1b+): **abr-2027** | Si el proveedor obliga a enlazar al original, cada participante descarga la imagen desde un CDN externo: hay que sumarlo a la CSP (`img-src`) y la clase depende de un tercero. La consulta del docente sale a un tercero: no enviar ningún dato de la persona |
| **Ilustraciones** (candidatos: Openverse, repositorios con licencia libre) | P-117 | Verificar licencia por recurso: las licencias CC mezcladas exigen guardar la atribución por imagen | Igual | Atribución mal guardada = incumplimiento de licencia |
| **GIFs** (candidatos a verificar: GIPHY, Tenor; confirmar que sus API siguen vigentes) | P-117, F2-154 | Filtro de contenido apto para todo público (F2-154), atribución "Powered by" si la piden, aprobación de la clave de producción | Igual | Contenido inapropiado en un aula; GIF de hasta 15 MB a 1.000 celulares |
| **Música del quiz: 3 temas** | P-127, P-5, F4-86, F4-87 | Composición propia con cesión de derechos, o licencia libre de regalías que **cubra la reproducción pública que hace el cliente** (aulas, eventos de empresas). Archivar las licencias en `assets/audio/quiz/LICENSES.md` y, si es propia, registrar la obra | Antes de R2a: **jun-2027** | Las bibliotecas libres de regalías no siempre cubren la reproducción pública en eventos. Hace falta consulta al abogado (sumar a su checklist). Con un tema en vez de tres, se baja a un tercio |
| **Videos de ayuda** | P-119, F2-155, F2-156 | Producir los videos y elegir dónde se alojan: un video embebido de un tercero carga cookies y rastreo, así que conviene alojarlos en `BlobStorage` | El modal en R1b; el centro de ayuda en R4b | Es contenido, no código: alguien tiene que hacerlo y mantenerlo con cada cambio de la UI |
| **Puerto `StockMediaProvider`** | P-117, F2 (Patrones) | Entra al catálogo de puertos de [[Arquitectura - Monolito modular hexagonal]] (hoy no está). Adapter por proveedor, adapter falso para `local`, suite de contrato, variable `TRIBU_STOCK_MEDIA_PROVIDER` (convención de D76) y `STOCK_PROVIDER_UNAVAILABLE` (503) en el registro de `ErrorCode` (DS-20) | Registro de `ErrorCode`: con R0a-2 (1-ene-2027); puerto: antes de R1b | Sin el código en el registro, el CI falla (DS-20) |
| **Puerto `ImageTranscoder`** | P-117, R2.8 | HEIC y HEIF → WebP. **A verificar:** las imágenes precompiladas de la librería de imágenes habitual en Node (sharp) no traen HEIC por las patentes de HEVC; hace falta una compilación propia de libvips con libheif o una alternativa. Conviene que el mismo puerto genere **tamaños derivados** para el celular | Antes de R1b | CPU del VPS al convertir 15 MB al subir (mejor como job). Con P-116 (15 MB), una imagen sin derivados a 1.000 participantes son ~15 GB por slide: afecta el arnés de carga de R0b |

---

## 10. Inconsistencias encontradas de paso

Para que las corrija quien edite cada documento. Este análisis no los toca.

| Dónde | Qué | Corrección |
|---|---|---|
| [[Sistema de diseño y biblioteca de componentes]], ficha de `UndoRedoButtons` ("Responsive") | Dice que "en < 1024 px el editor muestra el aviso de pantalla chica (P-118)". P-118 eliminó ese aviso: tres layouts con cortes en 960 y 600 px | Alinear con R2.14 y P2.22 de la Fase 2 |
| [[Plan de implementación - Tribu MVP]], tabla de criterios | Total de 1.250. Hoy son **1.729** (sección 2) | Recalcular cuando se aplique el escenario |
| [[Arquitectura - Monolito modular hexagonal]], catálogo de puertos | No tiene `StockMediaProvider` ni `ImageTranscoder` | Sumarlos con su variable de entorno |
| Registro de `ErrorCode` (R0a-2) | No tiene `STOCK_PROVIDER_UNAVAILABLE` | Sumarlo en el barrido del 1-ene-2027 |
| Plan, P-99 | Manda el corte de R0a a R4a, que ahora está 51 puntos arriba | Pregunta 3 |

---

## 11. Preguntas para Gabriel

1. **¿Qué escenario tomas?**
   - a) **C, una segunda célula de 2 personas desde S12 (22-mar-2027), nombrada antes del 1-mar-2027, con A como respaldo automático si no está confirmada en esa fecha.** **(Recomendado: mantiene D-PV, D-LA, D-AC y la preventa tal como están, entrega toda la paridad que elegiste y cuesta menos persona-semanas que correr las fechas.)**
   - b) A: fechas fijas, paridad y pulido a R8 (hasta may-2029). Reabre 10 de tus decisiones.
   - c) B o B': todo el alcance, con D-LA en dic-2028 o mar-2029. Hay que decidirlo antes del 14-jun-2027 y redecidir P-92.
2. **¿Usamos la estimación de R0a (31-dic-2026) para recalibrar el factor de los criterios de "Pantallas en detalle" antes de decidir el tamaño de la célula B?**
   - a) **Sí: la decisión final se toma el 15-ene-2027 con el factor medido.** **(Recomendado: el exceso va de ~344 a ~528 puntos según el factor, y eso cambia si la célula B dura 30 o 46 semanas.)**
   - b) No: se decide ya con 1,3.
3. **¿A dónde va el corte de respaldo de R0a, si R4a ya no tiene lugar (P-99)?**
   - a) **P-106 (aviso de presentador ausente) pasa a R0b ya, y el resto del corte va a la célula B (C) o a R8 (A).** **(Recomendado: R0a pasa de 100 antes de sumar los cimientos y empieza el 4-ene-2027, así que el destino tiene que estar escrito antes del 1-ene-2027.)**
   - b) Se acepta correr R0a 3 semanas (S1–S9) y todo lo que sigue.
