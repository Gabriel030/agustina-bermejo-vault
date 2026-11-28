---
proyecto: agustina-bermejo-app
tipo: tablero de control
estado: generado el 2026-11-14 (inicial, relevado a mano contra PRs y código; luego lo mantiene on-merge.py); actualizado a mano el 2026-11-26 por coordinador-7 (E10, E3, E27, E22, E23, E24, E18, E7)
---

# Tablero de control

Copia para ver desde el celular: https://claude.ai/artifact/3xhSCzZG4dutetWaB8acxd (privada; se refresca a mano).

Cálculo: paquetes hechos sobre paquetes totales de cada épica, marcados solo con PR mergeado o evidencia en el código de `origin/develop`. Los `estado:` de las notas están viejos y no se usaron. «sin verificar» = porcentaje armado con datos de la propia nota o por títulos de PR. Datos: `~/.claude/epica18/tablero.json`.

<!-- avance-github:start -->
## Avance automático (GitHub, Issue #1730)

Lo genera `vault.rb board` a partir del tablero que recalcula GitHub en cada merge. No editar a mano. _Actualizado: 2026-11-28T21:11:10Z UTC · línea base: 2026-11-14 · paquetes del 2026-11-24 más PRs mergeados a develop desde 2026-11-24T21:00:00Z_

Actividad: 🟢 activa = PR mergeado en los últimos 3 días · ⏸ pausada = avance parcial y último PR más viejo · ❔ sin PRs etiquetados `epic:*` · ⏳ en cola = sin avance. Mide actividad reciente, no trabajo en curso.

| Épica | % 2026-11-14 | % hoy | Paquetes | Últimos PRs | Próximo paso | Actividad |
| --- | --- | --- | --- | --- | --- | --- |
| E1 | 100 % | 100 % | 4/4 | — | — | ✅ completa |
| E2 | 18.2 % | 63.6 % | 7/11 (est.) | — | — | ❔ sin PRs etiquetados |
| E3 | 83.3 % | 83.3 % | 5/6 | — | — | ❔ sin PRs etiquetados |
| E4 | 100 % | 100 % | 4/4 | — | — | ✅ completa |
| E5 | 75 % | 87.5 % | 7/8 | — | — | ❔ sin PRs etiquetados |
| E6 | 100 % | 100 % | 2/2 | — | — | ✅ completa |
| E7 | 75 % | 100 % | 5/4 | [#1583](https://github.com/Gabriel030/agustina-bermejo-app/pull/1583), [#1578](https://github.com/Gabriel030/agustina-bermejo-app/pull/1578) | — | ✅ completa |
| E9 | 100 % | 100 % | 5/5 | — | — | ✅ completa |
| E10 | 87.5 % | 100 % | 8/8 | — | — | ✅ completa |
| E12 | — | — | 0/? | — | — | ⏳ en cola |
| E13 | — | — | 0/? | — | — | ⏳ en cola |
| E14 | — | — | 0/? | — | — | ⏳ en cola |
| E15 | — | — | 0/? | — | — | ⏳ en cola |
| E16 | — | — | 0/? | — | — | ⏳ en cola |
| E17 | 50 % | 50 % | 3/6 | — | — | ❔ sin PRs etiquetados |
| E18 | 80.8 % | 91.3 % | 157/172 | [#1600](https://github.com/Gabriel030/agustina-bermejo-app/pull/1600), [#1604](https://github.com/Gabriel030/agustina-bermejo-app/pull/1604), [#1599](https://github.com/Gabriel030/agustina-bermejo-app/pull/1599) | — | ❔ sin PRs etiquetados |
| E19 | 54.5 % | 63.6 % | 7/11 | — | — | ❔ sin PRs etiquetados |
| E20 | 0 % | 0 % | 0/4 | — | — | ⏳ en cola |
| E21 | 21.4 % | 100 % | 15/14 (est.) | [#1752](https://github.com/Gabriel030/agustina-bermejo-app/pull/1752) | Completa: PDF del certificado aprobado por Gabriel el 28-nov (D5). Cerrar #1609 | ✅ completa |
| E22 | 46.7 % | 100 % | 15/15 | [#1535](https://github.com/Gabriel030/agustina-bermejo-app/pull/1535), [#1525](https://github.com/Gabriel030/agustina-bermejo-app/pull/1525), [#1524](https://github.com/Gabriel030/agustina-bermejo-app/pull/1524) | — | ✅ completa |
| E23 | 45.5 % | 100 % | 11/11 (est.) | [#1742](https://github.com/Gabriel030/agustina-bermejo-app/pull/1742), [#1567](https://github.com/Gabriel030/agustina-bermejo-app/pull/1567), [#1534](https://github.com/Gabriel030/agustina-bermejo-app/pull/1534) | PDF de R1 y N1 aprobados por Gabriel el 28-nov; cierra con #1742 (requests de Bruno, Fixes #1523) | ✅ completa |
| E24 | 45.5 % | 100 % | 14/11 (est.) | [#1573](https://github.com/Gabriel030/agustina-bermejo-app/pull/1573), [#1587](https://github.com/Gabriel030/agustina-bermejo-app/pull/1587), [#1585](https://github.com/Gabriel030/agustina-bermejo-app/pull/1585) | — | ✅ completa |
| E25 | 20 % | 55 % | 11/20 (est.) | [#1588](https://github.com/Gabriel030/agustina-bermejo-app/pull/1588), [#1551](https://github.com/Gabriel030/agustina-bermejo-app/pull/1551), [#1550](https://github.com/Gabriel030/agustina-bermejo-app/pull/1550) | — | ❔ sin PRs etiquetados |
| E26 | 18.8 % | 81.3 % | 26/32 (est.) | [#1543](https://github.com/Gabriel030/agustina-bermejo-app/pull/1543) | — | ❔ sin PRs etiquetados |
| E27 | 77.8 % | 77.8 % | 7/9 | — | — | ❔ sin PRs etiquetados |
| E28 | 72.7 % | 100 % | 18/11 | [#1634](https://github.com/Gabriel030/agustina-bermejo-app/pull/1634), [#1629](https://github.com/Gabriel030/agustina-bermejo-app/pull/1629), [#1626](https://github.com/Gabriel030/agustina-bermejo-app/pull/1626) | — | ✅ completa |
| E29 | 42.3 % | 78.9 % | 56/71 | [#1565](https://github.com/Gabriel030/agustina-bermejo-app/pull/1565), [#1544](https://github.com/Gabriel030/agustina-bermejo-app/pull/1544), [#1540](https://github.com/Gabriel030/agustina-bermejo-app/pull/1540) | — | ❔ sin PRs etiquetados |
| E30 | — | — | 0/? | — | — | ⏳ en cola |
| E31 | 0 % | 100 % | 3/3 | [#1545](https://github.com/Gabriel030/agustina-bermejo-app/pull/1545), [#1533](https://github.com/Gabriel030/agustina-bermejo-app/pull/1533) | — | ✅ completa |
| E32 | — | — | 2/? | [#1566](https://github.com/Gabriel030/agustina-bermejo-app/pull/1566), [#1562](https://github.com/Gabriel030/agustina-bermejo-app/pull/1562) | — | ⏳ en cola |
| E33 | 0 % | 100 % | 7/6 | [#1548](https://github.com/Gabriel030/agustina-bermejo-app/pull/1548), [#1547](https://github.com/Gabriel030/agustina-bermejo-app/pull/1547) | — | ✅ completa |
| E34-A E34-A integridad académica #1638 | — | 88.2 % | 15/17 | [#1755](https://github.com/Gabriel030/agustina-bermejo-app/pull/1755), [#1743](https://github.com/Gabriel030/agustina-bermejo-app/pull/1743), [#1739](https://github.com/Gabriel030/agustina-bermejo-app/pull/1739) | Requisitos de aprobación (H10/H15): 5 rebanadas nuevas aprobadas el 28-nov (refactor #1739, cierre con APPROVAL_PENDING, término y egreso, exposición, vencimiento) | 🟢 activa (último PR hace 0 d) |
| E34-B E34-B planes versionados #1643 | — | 100 % | 10/10 | — | Cerrar el Issue #1643 (P0 a P8 y aviso D7 en develop) | ✅ completa |
| E34-C E34-C preceptor y checklist #1650 | — | 88.9 % | 8/9 (est.) | — | F2 completo; update_baselines disparado el 28-nov (rama chore/visual-baselines-2026-11-28); después cerrar el Issue #1650 | ❔ sin PRs etiquetados |
| E19-A E19-A cohortes sin facturación #1606 | — | 100 % | 5/5 | [#1732](https://github.com/Gabriel030/agustina-bermejo-app/pull/1732) | Cerrar el Issue #1606 (S5 mergeada en #1732) | ✅ completa |
| E28-F E28-F cierre de la épica 28 #1607 | — | 100 % | 9/9 (est.) | [#1744](https://github.com/Gabriel030/agustina-bermejo-app/pull/1744) | S0 verificada (P28-24 ya estaba hecho; S7 descartada por Gabriel el 28-nov). Falta S6, botón del acta (#1744); después cerrar el Issue #1607 | ✅ completa |
| E18-S6 E18-S6 módulos academicstructure→evaluation #1696 | — | 100 % | 2/2 | — | Cerrar el Issue #1696 (S6-1 y S6-2 en develop) | ✅ completa |
| E24-4b E24-4b cobertura /me/** #1697 | — | 100 % | 2/2 | — | Cerrar el Issue #1697 (S3 solo si hubiera hallazgo) | ✅ completa |
| E35 E35 Manual de usuario dentro de la app #1721 | — | 63.6 % | 7/11 (est.) | [#1735](https://github.com/Gabriel030/agustina-bermejo-app/pull/1735), [#1733](https://github.com/Gabriel030/agustina-bermejo-app/pull/1733), [#1738](https://github.com/Gabriel030/agustina-bermejo-app/pull/1738) | Página /ayuda #1737 y contenido E, F, G y J en PR; faltan H e I (después de #1638), D (test de cobertura) y K (capturas) | 🟢 activa (último PR hace 0 d) |
| E36 E36 Re-styling de toda la app #1724 | — | 10 % | 1/10 (est.) | [#1731](https://github.com/Gabriel030/agustina-bermejo-app/pull/1731) | Auditoría A en #1731; decisiones de Gabriel pendientes (tipografía, duraciones, hover, radios, GlassCard a Card) | 🟢 activa (último PR hace 0 d) |
| P1108 Roles y permisos #1108 | — | 73.8 % | 31/42 | — | — | ❔ sin PRs etiquetados |

### Release

- Último release: #1760 (2026-11-28). PRs a develop desde entonces: 1 de 15; faltan 14 para la cadencia (o cerrar la jornada con al menos 5).
- Migraciones en develop que no están en master: ninguna.
<!-- avance-github:end -->

## Épicas

**Estados de actividad** (se recalculan en cada merge con `on-merge.py`): 🟢 activa = tuvo un PR mergeado en los últimos 3 días · ⏸ pausada = avance parcial y último PR hace más de 3 días · ❔ sin fecha = la épica no tiene PRs asociados para medirlo · ⏳ en cola = sin avance. **No significa que un agente la esté trabajando ahora mismo**: mide actividad reciente, no trabajo en curso. ✅ cumplida · 📝 anotada · ⛔ descartada.

| Épica | Estado | % | Avance | Spec | Últimos PRs | Próximo paso | Bloqueos |
|---|:---:|:---:|:---:|---|---|---|---|
| [[Épica 29 - Salida a producción y operación real|Épica 29 - Salida a producción y operación real]] | 🟢 activa (último PR hace 1 d) | 44 % | `▓▓▓▓░░░░░░` | [[Épica 29 - Salida a producción y operación real]] | #895, #896, #897, #898, #899 | Staging (A3), D8 volumen, E3 facturación apagada, G3/G5 | A2 proveedor y dominio, C4 abogado, I1 correo real, J5 y D12: decisiones de Gabriel |
| [[Épica 2 - Autoservicio del alumno|Épica 2 - Autoservicio del alumno]] | 🟢 activa (último PR hace 2 d) | 40 % | `▓▓▓▓░░░░░░` | [[Spec 7 - Modificación de comisión aprobada y Opciones del alumno]] | #901, #902, #903 (fuera de las 5 fases) | Spec 7B (Opciones) y spec del progreso curricular | Mockup aprobado de Opciones |
| [[Épica 17 - Observabilidad|Épica 17 - Observabilidad]] | 🟢 activa (último PR hace 3 d) | 50 % | `▓▓▓▓▓░░░░░` | [[Épica 17 - Observabilidad]] | #872 | Fases 2, 3 y 6 (B3/B4 de la Épica 29 las retoman) | Proveedor/hosting sin definir |
| [[Épica 23 - Certificado de alumno regular|Épica 23 - Certificado de alumno regular]] | 🟢 activa (último PR hace 3 d) | 100 % (código) | `▓▓▓▓▓▓▓▓▓▓` | [[Plan de implementación - Certificado de alumno regular]] | #857, #858, #859, #862, #863, #1523/#1567 | Confirmar R1/N1 con el diseño publicado y el PDF de constancia (#1081, #1102) | Confirmación de Gabriel
| [[Épica 7 - Autoservicio de alta (registro independiente)|Épica 7 - Autoservicio de alta (registro independiente)]] | ✅ cumplida (27-nov) | 100 % | `▓▓▓▓▓▓▓▓▓▓` | [[Épica 7 - Autoservicio de alta (registro independiente)]] | #841, #1578, #1583, #1593, #1595 | Ninguno (7.4: S1 #1578 V480, S2 #1583 V481, front #1593 y #1595) | —
| [[Épica 24 - Resiliencia, errores y seguridad|Épica 24 - Resiliencia, errores y seguridad]] | ⏸ pausada (último PR hace 4 d) | 62 % | `▓▓▓▓▓▓░░░░` | [[24-A Seguridad y pentest]] | #588, #589, #739, #803, #846 | Cierra con H13 y H19 diferidos al pentest externo (decisión 6; Gabriel 26-nov). 24.4 lotes 1 a 3c mergeados | Pentest externo antes de la primera venta |
| [[Épica 25 - Mejoras (rendimiento, robustez, experiencia, producto y PWA)|Épica 25 - Mejoras (rendimiento, robustez, experiencia, producto y PWA)]] | ✅ cumplida con diferidos (27-nov) | 100 % (con diferidos) | `▓▓▓▓▓▓▓▓▓▓` | [[25-A Rendimiento y robustez]] | #743, #745, #817, #821, #833, #1620, #1622, #1624 | Diferidos en #1603: B4, B3 Idempotency-Key, push de la PWA, pruebas con usuarios, A2 y A5 real; ADR 0008: sin vistas materializadas | —
| [[Épica 26 - Revisión visual y sistema de diseño|Épica 26 - Revisión visual y sistema de diseño]] | ⏸ pausada (último PR hace 4 d) | 32 % | `▓▓▓░░░░░░░` | [[26-B Migración de pantallas]] | #768, #772, #774, #775, #818 | 26-B P2 en adelante (migración por rol) | Spec 26-B sin aprobar |
| [[Épica 10 - Gestión académica|Épica 10 - Gestión académica]] | ✅ cumplida (26-nov) | 100 % | `▓▓▓▓▓▓▓▓▓▓` | [[Fase 10.0 - Frontend, dashboard de gestión académica]] | #794, #800, #1576 | Ninguno (10.0 = #1576, mergeado el 26-nov) | —
| [[Épica 19 - Venta multi-instituto|Épica 19 - Venta multi-instituto]] | ⏸ pausada (último PR hace 10 d) | 55 % | `▓▓▓▓▓▓░░░░` | [[19 Multi-instituto y consola]] | #645, #651, #674, #687, #690 | E19-04/05/06 (billing OFF en catálogo, cohortes y enrollment) | E19-10 y E19-11 esperan decisiones |
| [[Épica 21 - Certificados de egreso|Épica 21 - Certificados de egreso]] | ✅ cumplida con diferidos (27-nov) | 100 % (con diferidos) | `▓▓▓▓▓▓▓▓▓▓` | [[Plan de implementación - Certificados de egreso]] | #546, #561, #682, #1616, #1619, #1623 | Sin overrides de plantilla ni editor F5 (decisión de Gabriel); falta que Gabriel mire un PDF demo y cierre #1081 y #1102 | Palabra de Gabriel (#1081, #1102)
| [[Épica 28 - Mejoras de flujos (implementación de hallazgos)|Épica 28 - Mejoras de flujos (implementación de hallazgos)]] | ⏸ pausada (último PR hace 10 d) | 73 % (sin verificar) | `▓▓▓▓▓▓▓░░░` | [[Cola de paquetes (5-nov)]] | #652, #660, #699, #707, #709 | P28-04, 09, 11, 12 y los paquetes de 28-B/28-C | Decisiones D-L4 abiertas |
| [[Épica 22 - Transacciones en especialistas|Épica 22 - Transacciones en especialistas]] | ✅ cerrada por decisión (26-nov) | 47 % (sin código pendiente) | `▓▓▓▓▓▓▓▓▓▓` | [[Plan de implementación - Transacciones en especialistas]] | #580, #582, #586, #591, #602 | Ninguno: #1147 cerrado por Gabriel el 26-nov; 22.8 a 22.14 sin código pendiente | —
| [[Épica 27 - Auditoría de pantallas (descubrimiento)|Épica 27 - Auditoría de pantallas (descubrimiento)]] | ✅ cumplida con diferidos (26-nov) | 100 % (con diferidos) | `▓▓▓▓▓▓▓▓▓▓` | [[Épica 27 - Auditoría de pantallas (descubrimiento)]] | #560, #570, #573, #574, #579 | L8 y L9 diferidas hasta que vuelva billing (decisión de Gabriel, 26-nov) | Facturación apagada
| [[Épica 3 - Paneles operativos de staff|Épica 3 - Paneles operativos de staff]] | ✅ cumplida con diferidos (26-nov) | 100 % (con diferidos) | `▓▓▓▓▓▓▓▓▓▓` | [[Fase 6 - Correcciones UI de facturación]] | — | Fase 6 diferida hasta que se encienda la facturación (decisión de Gabriel, 26-nov) | Facturación apagada
| [[Épica 5 - Integraciones institucionales nuevas|Épica 5 - Integraciones institucionales nuevas]] | 🟢 activa (27-nov) | 88 % (solo WhatsApp) | `▓▓▓▓▓▓▓▓▓▓` | [[Spec - Notificaciones por WhatsApp]] | —, #1617 | 5.6 cerrada con #1617; WhatsApp depende del primer envío real con Brevo (#933 R3) | Brevo (Gabriel)
| [[Épica 18 - Arquitectura backend|Épica 18 - Arquitectura backend (incluye Motor de facturación v2)]] | ✅ cumplida con diferidos (27-nov) | 100 % (con diferidos) | `▓▓▓▓▓▓▓▓▓▓` | [[Tablero de ejecución]] | —, #1594, #1596, #1599, #1600, #1604 | E5 (escrituras de billing, 75+32) diferida al post-deploy del 15-dic; paso 2 de S6 (4) en backlog (requiere worker con Docker) | —
| [[Épica 20 - Factura electrónica AFIP|Épica 20 - Factura electrónica AFIP]] | ⏳ en cola | 0 % | `░░░░░░░░░░` | [[Plan de implementación - Factura electrónica AFIP]] | — | Retomar si se decide emitir facturas fiscales | Facturación apagada |
| [[Épica 12 - Campañas de cobranza|Épica 12 - Campañas de cobranza]] | 📝 anotada o especificada | 0 % | `░░░░░░░░░░` | [[Épica 12 - Campañas de cobranza]] | — | Escribir spec con spec-writing; revisar si V2-18 la absorbe | Módulo de facturación apagado |
| [[Épica 13 - Segmentación y campañas|Épica 13 - Segmentación y campañas]] | 📝 anotada o especificada | 0 % | `░░░░░░░░░░` | [[Comunicación masiva - Plan de implementación]] | — | Responder las preguntas abiertas de Comunicación masiva | Decisiones de Gabriel |
| [[Épica 14 - Equivalencias y reconocimiento de créditos|Épica 14 - Equivalencias y reconocimiento de créditos]] | 📝 anotada o especificada | 0 % | `░░░░░░░░░░` | [[Épica 14 - Equivalencias y reconocimiento de créditos]] | — | Spec | — |
| [[Épica 15 - Analytics académico|Épica 15 - Analytics académico]] | 📝 anotada o especificada | 0 % | `░░░░░░░░░░` | [[Spec - Analítica académica y de deserción]] | — | Definir regularidad/deserción | Definición de la spec |
| [[Épica 16 - Features avanzadas diferidas|Épica 16 - Features avanzadas diferidas]] | 📝 anotada o especificada | 0 % | `░░░░░░░░░░` | [[Épica 16 - Features avanzadas diferidas]] | — | — | Diferida |
| [[Épica 30 - CSP estricta de estilos|Épica 30 - CSP estricta de estilos]] | 📝 anotada o especificada | 0 % | `░░░░░░░░░░` | [[Épica 30 - CSP estricta de estilos]] | — | Después del primer despliegue | Riesgo residual aceptado |
| [[Épica 31 - Segunda revisión de llamadas HTTP y tiempos por pantalla|Épica 31 - Segunda revisión de llamadas HTTP y tiempos por pantalla]] | 📝 anotada o especificada | 0 % | `░░░░░░░░░░` | [[Épica 31 - Segunda revisión de llamadas HTTP y tiempos por pantalla]] | — | Después del MVP | — |
| [[Épica 32 - Complejidad algorítmica por pantalla (Big O)|Épica 32 - Complejidad algorítmica por pantalla (Big O)]] | 📝 anotada o especificada | 0 % | `░░░░░░░░░░` | [[Épica 32 - Complejidad algorítmica por pantalla (Big O)]] | — | Después del MVP | — |
| [[Épica 33 - Base de datos: índices, consultas y paralelización|Épica 33 - Base de datos: índices, consultas y paralelización]] | 📝 anotada o especificada | 0 % | `░░░░░░░░░░` | [[Épica 33 - Base de datos: índices, consultas y paralelización]] | — | Después del MVP | — |
| [[Épica 1 - Login y autenticación|Épica 1 - Login y autenticación]] | ✅ cumplida | 100 % | `▓▓▓▓▓▓▓▓▓▓` | [[Épica 1 - Login y autenticación]] | — | Ninguno | — |
| [[Épica 4 - Oferta académica (aulas, horarios y ciclos)|Épica 4 - Oferta académica (aulas, horarios y ciclos)]] | ✅ cumplida | 100 % | `▓▓▓▓▓▓▓▓▓▓` | [[Épica 4 - Oferta académica (aulas, horarios y ciclos)]] | #524, #525, #526, #527 | Spec 5 (franjas horarias) y ABM de aulas, ambas en borrador | — |
| [[Épica 6 - Infraestructura, Docker y CI|Épica 6 - Infraestructura, Docker y CI]] | ✅ cumplida | 100 % | `▓▓▓▓▓▓▓▓▓▓` | [[Épica 6 - Infraestructura, Docker y CI]] | #830, #834, #860, #873 | Ninguno (ver Épica 29) | — |
| [[Épica 9 - Gestión de personas|Épica 9 - Gestión de personas]] | ✅ cumplida | 100 % | `▓▓▓▓▓▓▓▓▓▓` | [[Épica 9 - Gestión de personas]] | #845, #879 | Ninguno | — |
| [[Épica 8 - Gestión financiera avanzada (precios, mora y dashboard del Director)|Épica 8 - Gestión financiera avanzada (precios, mora y dashboard del Director)]] | ⛔ descartada u obsoleta | — | `—` | [[Épica 8 - Gestión financiera avanzada (precios, mora y dashboard del Director)]] | — | — | — |

### Evidencia por épica

- **E1**: 4/4 fases (1 a 4) marcadas ✅ en Indice.md; login, Google OAuth, registro y recuperar contraseña existen en develop (el estado: diseñada de la nota está viejo)
- **E2**: 2/5: Fase 1 y Fase 2 (asistencia, notas, mesas) ✅ en Indice.md; faltan Opciones del alumno (placeholder, spec 7B del 14-nov), Fase 3 backend progreso curricular y Fase 4 mapa curricular (sin spec; no hay pantalla en develop)
- **E3**: 5/6: Fases 1 a 5 ✅ en Indice.md; falta la Fase 6 (correcciones UI de facturación, estado: propuesta sin aprobar). Sin verificar la Fase 3 contra PRs viejos; billing existe en el front
- **E4**: 4/4 fases ✅ en Indice.md (PR #85); además turnos y disponibilidad de aula #524 a #527
- **E5**: sin verificar: 6/8 sub-fases según Indice.md (5.0 a 5.5 implementadas; faltan 5.6 novedades del alumno y la Fase 2 WhatsApp); no se contrastó con PRs
- **E6**: 2/2 fases: backend/Dockerfile, frontend/Dockerfile, docker-compose*.yml y .github/workflows/{ci,nightly-tests,security-nightly}.yml existen en origin/develop; el despliegue de producción lo cubre la Épica 29
- **E7**: sin verificar la Fase 7.4: 3/4 (Fases 1 a 3 ✅ en Indice.md y estado: implementada en la nota); 7.4 catálogo mejorado y reuniones informativas no está en el Indice
- **E8**: Obsoleta: la propia nota dice reemplazada por la Fase 6 del roadmap backend; su alcance vive en el Motor de facturación v2 (Épica 18)
- **E9**: 5/5 fases ✅ en Indice.md; además reactivar alumno #845 y bajas del personal #879
- **E10**: 7/8: Fases 10.1 a 10.7 ✅ en Indice.md; falta 10.0 dashboard de gestión académica (estado: listo para implementar, sin PR). Cierre de comisión y mesas salieron en releases 12 y 13 (#794, #800)
- **E12**: Sin lista de paquetes ni spec; solo nota de alcance (10-sep). Los avisos de cobranza V2-18 (Épica 18) cubren parte del alcance y se cuentan allá
- **E13**: Sin paquetes; estado a definir. La spec 14-nov Comunicación masiva (5 fases, borrador) cubre este alcance
- **E14**: Sin spec; 3 fases del Indice.md en 📋; sin código
- **E15**: Sin spec en la épica; spec 14-nov Analítica académica y de deserción en borrador; sin código
- **E16**: Diferida a propósito (sin spec, sin fecha)
- **E17**: 3/6: Fases 1 (Micrometer), 4 (Prometheus y Grafana local) y 5 (logs JSON) con estado implementado/cerrado en sus notas; faltan 2 Grafana Cloud, 3 dashboards y alertas, 6 Sentry (sin dependencia en pom.xml ni package.json). Alertas de caída ya salieron en E29 #872
- **E18**: Sin verificar contra el código: 139/172 según el Tablero de ejecución (31-oct): Fase 1 12/12, Motor v2 104/111 (absorbe las fases V2-00 a V2-20; hay 168 PRs con V2-xx), Modularización 18/26, Calidad 5/18, Dominio rico 0/3, Programa y Curso 0/2. La Épica 22 se cuenta aparte (aquí excluida). Motor pausado por decisión del 8-nov
- **E19**: 6/11 paquetes del spec 19: E19-01 #567, E19-02 #674, E19-03 #687, E19-07 #590, E19-08 #629 #638 #645, E19-09 #690; no hallados en código E19-04, E19-05, E19-06; E19-10 (corte) diferido; E19-11 (operación por instituto) bloqueado por Q-H
- **E20**: 0/4 fases: no hay código fiscal/AFIP en develop; la Épica 29 §4 la deja afuera del primer despliegue (facturación apagada)
- **E21**: 3/11 fases (21.1 emisión y PDF con QR #561; 21.2 verificación pública #682; 21.F1 página pública de verificación en el front); no hay en develop lote, revocación de egreso, Mis certificados, plantillas ni editor (21.3 a 21.6, F2 a F5). Spec 3 del 14-nov cubre el front pendiente
- **E22**: 7/15 fases: 22.0 #428, 22.1 #431, 22.2 #569, 22.3 #580+#602, 22.4 #586, 22.5 #582, 22.6 #591; faltan 22.7 a 22.14 (varias escrituras, eventos, locks, cierre y descongelar R10); sin PR desde el 5-nov
- **E23**: 5/7 fases: 23.1 regla #546/#851, 23.2 emisión y vigencia #659/#672/#839, 23.4 autoservicio y verificación #682/#850/#855, F1 staff #857, F2 alumno #855/#862; faltan 23.3 excepción por organismo (sin código) y 23.5 configuración y plantilla (la vigencia es solo una propiedad de aplicación)
- **E24**: 5/8 fases (24.0 #477, 24.1 #479, 24.2 #481, 24.3 #484, 24.5 #588/#572 y circuit breakers #501/#502/#503/#564); 24.4 auditoría hecha y remediación parcial (SEC-1..4, SEC-P1 #739, SEC-P2 #803, SEC-P4 #846) sin cerrar; faltan 24.6 pentest y 24.7 regresión (G7 de la Épica 29)
- **E25**: Sin verificar (mapeo por títulos de PR): 4/19 subpaquetes (A0 #568, B1 inventario, B3 idempotencia parcial #632/#640, E PWA/caché cifrado #817/#883); el resto de las mejoras de rendimiento sale por la Épica 29 F
- **E26**: 6/19: 26-A P1 a P6 mergeados (#753 #756 #759 #761 #768 #772); 26-B P0 a P12 (migración de pantallas) sin PR propio; MeshBackground.jsx sigue en develop; solo REUSE-B/C (#774 #775 #818)
- **E27**: 7/9 lotes auditados (L1 a L7; 55 archivos en Auditorías/); pendientes L8 y L9 (billing, pausado); fixes derivados ya mergeados (#550 #560 #570 #573 #574 #579)
- **E28**: Sin verificar: 8/11 de la Cola de paquetes P28 (P28-01 #546, 02 #537, 03 #536, 05 #660, 06 #598, 07 #707/#709, 08 #642, 10 #845); el porcentaje es solo sobre esa cola, no sobre todo el backlog (28-A, 28-B, 28-C, L4, menú por rol); 28A-1/2/5/6a mergeados (#636 #598 #649 #652 #699 #548 #553)
- **E29**: 30/71 paquetes: A1,A6 | B1,B2 | C1,C2,C3 | D0,D1,D2,D3,D4,D5,D7,D9,D10 | E1,E2,E4,E6,E11 | F1,F2,F3,F7 | G1,G2,G4 | H1,H2 (PRs #873 #872 #874 #876 #881 #884 #885 #887 #890 #894 #895 #896 #877 #878 #879 #897 #871 #875 #886 #892 #891 #899 #883). Faltan D6,D8,D11-D13, E3,E5,E7-E10, A2-A5, B3-B5, C4-C5, F4-F6, G3,G5-G8, H3-H5, I1-I3, J1-J7. La tabla de la nota trae estados viejos
- **E30**: Anotada el 14-nov; sin lanzar
- **E31**: Anotada el 14-nov; para después del MVP
- **E32**: Anotada el 14-nov; para después del MVP
- **E33**: Anotada el 14-nov; para después del MVP

Épica 11 (ausentismo del docente): la carpeta no existe, solo figura en Indice.md como sin spec. Facturación V2-xx: contada dentro de la Épica 18, no se duplica en la 8 (descartada) ni en la 12.

## Specs

| Spec | Carpeta | Estado |
|---|---|---|
| [[00 Índice]] | Specs de implementación (5-nov) | revisada (documento de contexto) |
| [[01 Decisiones (5-nov)]] | Specs de implementación (5-nov) | revisada (documento de contexto) |
| [[02 Readiness (6-nov)]] | Specs de implementación (5-nov) | revisada (documento de contexto) |
| [[04-09-10 Pendientes de oferta, personas y gestión académica]] | Specs de implementación (5-nov) | aprobada (implementación sin verificar) |
| [[18 Modularización Fase 3 restante]] | Specs de implementación (5-nov) | aprobada (parcial, sin verificar) |
| [[19 Multi-instituto y consola]] | Specs de implementación (5-nov) | aprobada (6/11 implementados) |
| [[22 Transacciones en especialistas]] | Specs de implementación (5-nov) | aprobada (7/15 implementados) |
| [[23-21 Certificados]] | Specs de implementación (5-nov) | aprobada (E23 5/7, E21 3/11 implementados) |
| [[24-A Seguridad y pentest]] | Specs de implementación (5-nov) | aprobada (parcial) |
| [[24-B Resiliencia y errores]] | Specs de implementación (5-nov) | aprobada (mayormente implementada: #547 #575 #749 #760) |
| [[25-A Rendimiento y robustez]] | Specs de implementación (5-nov) | aprobada (parcial) |
| [[25-B Experiencia, producto y PWA]] | Specs de implementación (5-nov) | borrador |
| [[26-A Dirección B tokens y primitivos]] | Specs de implementación (5-nov) | implementada (#753 a #772) |
| [[26-B Migración de pantallas]] | Specs de implementación (5-nov) | borrador (sin aprobar) |
| [[27-A Lotes L4-L6]] | Specs de implementación (5-nov) | implementada (auditorías hechas) |
| [[27-B Lotes L7-L9]] | Specs de implementación (5-nov) | revisada (L8 y L9 pendientes) |
| [[28-A D-L2 académico]] | Specs de implementación (5-nov) | aprobada (parcial: #636 #598 #649 #548) |
| [[28-B D-L3 personas y períodos]] | Specs de implementación (5-nov) | aprobada (parcial: #532 #534 #535) |
| [[28-C Calendario, modalidad, configuración y notificaciones]] | Specs de implementación (5-nov) | borrador |
| [[Importación inicial de datos del instituto - funcional]] | Specs de implementación (13-nov) | aprobada (en implementación; diseño aprobado el 14-nov) |
| [[Importación inicial de datos del instituto - técnica]] | Specs de implementación (13-nov) | aprobada (en implementación: D1 a D5, D7, D9, D10) |
| [[Importación inicial - guía de uso y formato de datos]] | Specs de implementación (13-nov) | revisada |
| [[Asistencia por token o QR - funcional]] | Specs de implementación (14-nov) | borrador |
| [[Asistencia por token o QR - técnica]] | Specs de implementación (14-nov) | borrador |
| [[Comunicación masiva - Fase 1 - Puerto de canales y consentimiento]] | Specs de implementación (14-nov) | borrador |
| [[Comunicación masiva - Fase 2 - Segmentos, plantillas y vista previa]] | Specs de implementación (14-nov) | borrador |
| [[Comunicación masiva - Fase 3 - Envío por correo y registro]] | Specs de implementación (14-nov) | borrador |
| [[Comunicación masiva - Fase 4 - WhatsApp manual por enlaces]] | Specs de implementación (14-nov) | borrador |
| [[Comunicación masiva - Fase 5 - WhatsApp por API (futuro)]] | Specs de implementación (14-nov) | borrador (diferida) |
| [[Comunicación masiva - Plan de implementación]] | Specs de implementación (14-nov) | borrador |
| [[Comunicación masiva - spec funcional]] | Specs de implementación (14-nov) | borrador |
| [[Gestión de lista de espera de vacantes - funcional]] | Specs de implementación (14-nov) | borrador (parcialmente implementada #880, sin verificar) |
| [[Gestión de lista de espera de vacantes - técnica]] | Specs de implementación (14-nov) | borrador (parcialmente implementada #880, sin verificar) |
| [[Spec - ABM de aulas con pantalla propia]] | Specs de implementación (14-nov) | borrador |
| [[Spec - Analítica académica y de deserción]] | Specs de implementación (14-nov) | borrador |
| [[Spec - Analítico oficial imprimible]] | Specs de implementación (14-nov) | borrador |
| [[Spec - Calendario académico unificado del alumno]] | Specs de implementación (14-nov) | borrador |
| [[Spec - Doble factor de autenticación (TOTP)]] | Specs de implementación (14-nov) | borrador |
| [[Spec - Inicio del Director y del personal]] | Specs de implementación (14-nov) | borrador |
| [[Spec - Mensajería docente-alumno]] | Specs de implementación (14-nov) | borrador |
| [[Spec - Notificaciones push de la PWA]] | Specs de implementación (14-nov) | borrador |
| [[Spec - Selector de idioma e internacionalización]] | Specs de implementación (14-nov) | borrador |
| [[Spec 1 - Recuperatorios del docente]] | Specs de implementación (14-nov) | borrador |
| [[Spec 2 - Cambio de comisión por el propio alumno]] | Specs de implementación (14-nov) | borrador |
| [[Spec 3 - Certificado de egreso con QR]] | Specs de implementación (14-nov) | borrador |
| [[Spec 4 - Pantallas de facturación pendientes (módulo apagado)]] | Specs de implementación (14-nov) | borrador |
| [[Spec 5 - Franjas horarias (turnos)]] | Specs de implementación (14-nov) | borrador |
| [[Spec 6 - Auditoría general (Director y plataforma)]] | Specs de implementación (14-nov) | borrador |
| [[Spec 7 - Modificación de comisión aprobada y Opciones del alumno]] | Specs de implementación (14-nov) | borrador |
| [[Specs de implementación (14-nov) - Resumen]] | Specs de implementación (14-nov) | borrador (índice) |

La nota de cada spec de la carpeta 13-nov dice «borrador» en su frontmatter; el estado de arriba sale de la Épica 29 (diseño aprobado 14-nov) y de los PRs.

## En vivo

<!-- EN-VIVO:INICIO -->
_Actualizado 14-11 22:55 por watch.py_

### Máquina
| Recurso | Valor |
|---|---|
| CPU (carga 1 / 5 min) | 22.44 / 28.86 sobre 8 núcleos (280%) |
| Memoria disponible | 3.3 GB de 16.0 GB · presión normal · swap 5.5 GB |
| maven | 0 procesos · 0.0% CPU · 0.0 GB |
| tests java | 0 procesos · 0.0% CPU · 0.0 GB |
| vitest | 0 procesos · 0.0% CPU · 0.0 GB |
| vite | 0 procesos · 0.0% CPU · 0.0 GB |
| java otros | 0 procesos · 0.0% CPU · 0.0 GB |
| Mayores consumos de CPU | syspolicyd 176%, diskimagesiod 149%, trustd 61% |
| Maven (slots) | 0 / 3 |
| **Capacidad** | 🔴 no lanzar nada hasta que baje (carga 22.4 sobre 8 núcleos (280%)) |

### Agentes
_Sin agentes corriendo._
<!-- EN-VIVO:FIN -->

## Release

- Último release a master: PR #962 (2026-11-17T19:42:41Z) — Release 23: develop → master (V249–V255)
- PRs mergeados a develop desde ese corte: **5** (faltan 10 para la cadencia de 15)
- Migraciones acumuladas desde el release: V256 (última en develop: V256)

## Alertas

_(vacía)_

## Log de merges

Épica `?` = el título no trae etiqueta (E29 D); revisar a mano.

| PR | Fecha | Épica | Título |
|---|---|:---:|---|
| #973 | 2026-11-17 | E33 | (E33) Avance del plan sin N+1 ni búsquedas cuadráticas |
| #967 | 2026-11-17 | E29 | (E29 D) Borrador de comunicación y congelado de destinatarios |
| #952 | 2026-11-17 | E24 | (E24) Reverificación de hallazgos y validación de entrada |
| #969 | 2026-11-17 | E31 | (E31) Línea base automatizada de llamadas HTTP por pantalla |
| #966 | 2026-11-17 | E32 | (E32) Inventario de complejidad algorítmica del backend |
| #961 | 2026-11-17 | E33 | (E33) Informe de índices usados, sin uso y faltantes |
| #958 | 2026-11-17 | E33 | (E33) Sin N+1 en los endpoints más frecuentes |
| #953 | 2026-11-17 | E33 | (E33) Línea base de consultas con seed de instituto grande |
| #947 | 2026-11-17 | E29 | (E29 D) Lista de espera: promotor único y prioridad manual |
| #948 | 2026-11-17 | E29 | (E29 D) Segmentos y vista previa de destinatarios |
| #942 | 2026-11-17 | E29 | (E29 D) Listas de espera: consulta del personal |
| #941 | 2026-11-17 | E29 | (E29 D) Cola de envíos masivos con cupo diario |
| #944 | 2026-11-17 | E29 | (E29 D) Plantillas de mensaje con variables |
| #945 | 2026-11-17 | ? | docs: DocsIndexTest no exige listar docs/cell/progress |
| #943 | 2026-11-17 | E29 | (E29 D) Precarga por lote en el commit de importación |
| #938 | 2026-11-17 | E29 | (E29 D) Gateway de correo Brevo |
| #940 | 2026-11-17 | E29 | (E29 D) Precarga por lote en la validación de importación |
| #939 | 2026-11-17 | E29 | (E29 D) Puerto de canales de envío y política de consentimiento |
| #937 | 2026-11-17 | E29 | (E29 D) Consentimiento de contacto en Mi perfil y página de baja |
| #927 | 2026-11-17 | E29 | (E29 D) Consentimiento de contacto y baja pública por enlace |
| #926 | 2026-11-17 | E29 | (E29 D) Índice de import_row para validar importaciones a volumen |
| #931 | 2026-11-17 | ? | docs(workflow): el merge lo hace el Líder Técnico |
| #929 | 2026-11-17 | ? | docs(cell): coordinador pivot, respuesta obligatoria y merges del líder |
| #924 | 2026-11-16 | ? | docs(cell): volver a usar sesiones en la nube (revierte #923) |
| #923 | 2026-11-16 | ? | docs(cell): la célula corre solo en local |
| #910 | 2026-11-16 | E29 | docs(legal): procedimiento de derechos de las personas (E29 C5) |
| #917 | 2026-11-16 | ? | ci: los PRs de solo documentos reportan los checks requeridos |
| #916 | 2026-11-16 | ? | docs(cell): gh sin GraphQL en sesiones de la nube |
| #911 | 2026-11-16 | E29 | fix(frontend): facturación apagada bien reflejada en el alumno (E29 E3) |
| #913 | 2026-11-16 | E29 | test(dataimport): volumen (10.000 personas / 200.000 cursadas) y red de seguridad de efectos colater |
