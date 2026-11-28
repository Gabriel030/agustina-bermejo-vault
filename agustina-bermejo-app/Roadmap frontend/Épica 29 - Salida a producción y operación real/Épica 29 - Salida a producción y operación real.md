---
proyecto: agustina-bermejo-app
tipo: épica (implementación)
estado: en ejecución (42 %, relevado el 14-nov-2026; ver Tablero de control)
fecha: 2026-11-13
origen: auditoría del backlog real del 13-nov (informe de solo lectura sobre develop) + decisiones de Gabriel del mismo día
relacionado: "[[Épica 24 - Resiliencia, errores y seguridad]], [[Épica 25 - Mejoras (rendimiento, robustez, experiencia, producto y PWA)]], [[Épica 28 - Mejoras de flujos (implementación de hallazgos)]], [[Épica 17 - Observabilidad]], [[Épica 6 - Infraestructura, Docker y CI]]"
---

# Épica 29: Salida a producción y operación real

## 1. Objetivo

Que un instituto real pueda **usar la app todos los días**: que se pueda desplegar, que no pierda datos, que cumpla lo legal, que arranque con su historia cargada y que los primeros días no tropiecen con huecos de funciones.

**Cuándo damos la épica por cumplida (definición de «operativa»):**
1. La app corre en un servidor con HTTPS, con proxy y cabeceras de seguridad, y se actualiza con un procedimiento escrito.
2. Hay copias de seguridad automáticas y una restauración probada; una caída avisa.
3. Los alumnos aceptan términos y privacidad al registrarse; hay páginas legales revisadas por un abogado.
4. Los datos históricos del primer instituto están importados y revisados en un ensayo previo.
5. Un día normal (secretaría, docentes, alumnos) se puede hacer sin planillas paralelas: bajas, cambios de comisión, roles múltiples, avisos que llevan a algún lado.
6. Los números de rendimiento medidos a volumen real cumplen el presupuesto acordado.
7. Facturación arranca **apagada** (decisión vigente) y la app lo refleja bien al alumno.

## 2. Decisiones ya tomadas (13-nov)

| Tema | Decisión |
|---|---|
| Hosting | Todavía no definido: se hace **agnóstico** (cualquier servidor con Docker Compose); un despliegue por instituto, un solo código |
| Datos históricos | El primer instituto **trae histórico**: la importación inicial es bloqueante |
| Origen de los datos | Aún no se sabe (Excel, otro sistema o papel): se diseña con plantillas y se ajusta |
| Facturación fiscal (ARCA/AFIP) | **No** desde el día uno: la facturación sale apagada y se cobra por fuera |
| Qué se importa | Solo el **pasado cerrado**; el cuatrimestre en curso arranca normal en la app el día de salida |
| Notas | Situación final por materia primero; **también cada examen y parcial** (segunda entrega) |
| Acceso de los alumnos importados | Entran **sin acceso** y se invita por mail, por tandas chicas (nunca contraseñas generadas) |
| Deudas viejas | **No se importan**: saldo inicial en cero |
| Egresados | Se importa el egreso con su número de registro histórico; el certificado con QR se emite a pedido por el circuito normal |
| Mail de los alumnos | Único en el sistema: quien no tenga queda **afuera del lote** y el reporte lo lista; no se inventan mails |
| Ensayo | **Sí**: prueba general en un entorno de ensayo con una copia de los datos antes de la carga real |
| Precio | Siempre obligatorio y mayor que cero (D-536); gratis solo por beca o descuento de alumno |
| Contrato de «regular» | Los campos viejos siguen deprecados; retirarlos requiere autorización aparte |
| Auto-merge | Activo en `develop` (checks `backend` y `frontend`); PRs de plata, de contrato y de CI se mergean mirando el CI |
| Push de la PWA | Apagado por decisión |
| Historial académico importado | **Comisión histórica por materia y ciclo** (cerrada y marcada como histórica, con cursadas y notas finales); la guía `Importación inicial - guía de uso y formato de datos` tiene el análisis |
| Alumnos que siguen cursando | **No se abre inscripción a materias** hasta la segunda entrega (el historial), para no ver correlativas rotas |
| Fecha de la nota final histórica | **Campo de fecha en la cursada** (solo historial; decisión del 14-nov, que reemplaza a la mesa de examen histórica elegida antes) |
| Diseño del asistente de importación | **Aprobado** el 14-nov; cierre manual con confirmación escrita |
| Legajo anterior | Pendiente: el número de legajo lo asigna una secuencia y no se puede importar; se propone un campo «legajo anterior» |
| Selector de rol | Diseño **aprobado**; elección solo la primera vez y se recuerda el último rol |
| Menores en el registro | Fecha de nacimiento y responsable que confirma por correo; novedades por correo con casilla aparte; aviso de términos con plazo de 30 días y sin bloquear |
| Bajas y cambio de comisión | Motivo con auditoría; aviso al alumno y al docente; superposición horaria como regla dura; el Director también puede |

## 3. Bloques y paquetes

Convenciones: **Tamaño** = agentes de hasta 100k tokens. **Riesgo**: P plata, S seguridad, C contrato, D datos académicos. **Estado**: ✅ mergeado · 🔄 en curso · 👀 en revisión o CI · ⏳ en cola · 🛑 espera decisión.

### Bloque A: Despliegue y entorno

| Paquete | Qué entrega, en llano | Tamaño | Riesgo | Estado |
|---|---|---|---|---|
| A1 Imágenes, compose y proxy | Dockerfiles del backend y del front, `docker-compose.prod.yml` con Caddy de mismo origen, cabeceras de seguridad, inventario de variables y secretos, runbook | 3 | S | ✅ PR #873 |
| A2 Proveedor, dominio y HTTPS real | Elegir dónde vive; apuntar el dominio; probar HTTPS automático, Google Sign-In y webhook de Mercado Pago con URL real | 1 | S | 🛑 decisión: proveedor y dominio |
| A3 Entorno de ensayo (staging) | Un segundo despliegue igual al de producción, con datos de prueba, para ensayar importación y actualizaciones | 1 | – | ⏳ |
| A4 Despliegue automatizado | Publicar imágenes en un registro y un job de deploy con aprobación manual; rollback guiado | 1-2 | S | ⏳ (decidir registro: construir en el servidor o publicar) |
| A5 Prueba posterior a cada despliegue | Chequeo automático de que la app responde y de que las migraciones corrieron | 1 | – | ⏳ |
| A6 Recarga ante versión nueva | Si un archivo viejo ya no existe tras un despliegue, la pantalla avisa y se recarga sola en vez de romperse | 1 | – | ⏳ |

### Bloque B: Datos y continuidad

| Paquete | Qué entrega, en llano | Tamaño | Riesgo | Estado |
|---|---|---|---|---|
| B1 Backups y restauración | Copia programada con rotación, cifrado y S3 opcionales, prueba automática de restauración, avisos | 2 | D | 👀 PR #872 (corrige el índice de docs y los conflictos con A1) |
| B2 Alerta de caída y monitoreo | Chequeo de salud, alerta de caída y recuperación, perfil con Prometheus, Alertmanager y Grafana | incluido en B1 | – | 👀 PR #872 |
| B3 Probar el monitoreo en vivo | Levantar el perfil en el primer despliegue real y ajustar alertas con datos de verdad | 1 | – | ⏳ tras A2 |
| B4 Logs ordenados | Logs estructurados con destino definido y retención | 1 | – | ⏳ |
| B5 Simulacro de restauración | Restaurar un backup real en staging y cronometrar; escribir el RTO medido | 1 | D | ⏳ tras A3 |

### Bloque C: Legales

| Paquete | Qué entrega, en llano | Tamaño | Riesgo | Estado |
|---|---|---|---|---|
| C1 Registro de aceptación (backend) | Tabla de aceptaciones por persona y versión; el registro exige aceptar; consulta para staff | 1-2 | S | 🔄 |
| C2 Diseño de las pantallas legales | Mockup del registro con casilla y de las páginas de términos y privacidad, en borrador | 1 | – | 🔄 (aprobación de Gabriel pendiente) |
| C3 Pantallas legales (front) | Implementar lo aprobado: casilla en el registro, páginas públicas, aviso de «aceptá los términos actualizados» | 1-2 | – | ⏳ tras aprobar C2 |
| C4 Textos revisados por un abogado | Términos y política de privacidad definitivos de la Ley 25.326; datos del responsable; menores | externo | S | 🛑 tarea de Gabriel con un profesional |
| C5 Derechos de las personas | Procedimiento para pedidos de acceso, rectificación y supresión (qué se puede borrar y qué no por ser historial académico) | 1 | S | ⏳ |

### Bloque D: Importación inicial de datos (spec: [[Importación inicial de datos del instituto - funcional]] y [[Importación inicial de datos del instituto - técnica]])

| Paquete | Qué entrega, en llano | Tamaño | Riesgo | Estado |
|---|---|---|---|---|
| D0 Diseño del asistente de importación | Mockup de las pantallas (subir, validar, reporte de errores, importar, deshacer) con el agente de usabilidad | 1 | – | ⏳ (diseño antes de código) |
| D1 Fundaciones | Módulo nuevo, tablas de lotes y filas, reglas de seguridad (facturación OFF, un lote a la vez, sin efectos colaterales) | 1-2 | D | ⏳ |
| D2 Personas | Alumnos y docentes, sin acceso ni mails | 1-2 | D | ⏳ |
| D3 Estructura académica | Carreras, materias, plan y correlativas (con precio de referencia > 0) | 1-2 | D, P | ⏳ |
| D4 Comisiones históricas | Ciclos y comisiones cerradas con libro, folio y acta | 1-2 | D | ⏳ |
| D5 Inscripciones y cursadas | Inscripciones a carrera y cursadas con su resultado final (el más delicado) | 2 | D | ⏳ |
| D6 Egresos | Egresos con su número de registro histórico | 1 | D | ⏳ |
| D7 Aplicar, deshacer y sellar | Importar por tandas de 200 con reintento, reporte final, rollback hasta sellar | 1-2 | D | ⏳ |
| D8 Volumen y red de seguridad | Pruebas con 10.000 personas y 200.000 cursadas; el test de que no se crean notificaciones, facturas ni movimientos | 1-2 | D, P | ⏳ |
| D9 Pantalla del asistente | Implementar el mockup aprobado | 2 | – | ⏳ tras D0 |
| D10 Notas por examen y parcial | Segunda entrega: detalle de cada examen | 2 | D | ⏳ |
| D11 Invitaciones por oleadas | Mails de activación en tandas chicas, con control de ritmo | 1-2 | S | ⏳ |
| D12 Conversor del origen real | Si los datos vienen de otro sistema o de papel: conversor puntual a nuestras plantillas | 1-2 | D | 🛑 depende de saber el origen |
| D13 Ensayo general | Importar una copia en staging, revisar con el instituto, y recién entonces la carga real | 1 | D | ⏳ tras A3 y D8 |

### Bloque E: Huecos funcionales de los primeros días

| Paquete | Qué entrega, en llano | Tamaño | Riesgo | Estado |
|---|---|---|---|---|
| E1 Bajas y cambios desde el legajo | El staff da de baja una materia, curso o carrera y cambia de comisión desde el legajo del alumno (hoy solo baja total) | 1-2 | D | ⏳ |
| E2 Selector de rol | Quien tiene dos roles (p. ej. docente y preceptor) elige con cuál entra y puede cambiar | 1 | – | ⏳ |
| E3 Facturación apagada bien reflejada | Con facturación OFF o en espejo, el alumno no ve «sin saldo» falso ni un «Pagar» que no funciona | 1 | P | ⏳ |
| E4 Destino de los avisos | Hoy 44 de 58 tipos de aviso no llevan a ningún lado al tocarlos; que lleven a la pantalla correcta | 1 | – | ⏳ |
| E5 Mis cursos del alumno | Que el alumno de un curso vea asistencia, notas y detalle (verificar primero si ya está) | 1 | – | ⏳ |
| E6 Grilla de notas con muchas celdas | Que cargar notas de una comisión grande no dispare límites de pedidos (cola y reintento) | 1 | D | ⏳ |
| E7 Colisiones de edición | Si dos personas editan lo mismo, avisar y no pisar | 1-2 | D | ⏳ |
| E8 Mesas donde el docente es tribunal | Ruta y pantalla propia para el docente en las mesas donde integra el tribunal | 1 | D | ⏳ |
| E9 Pedido de modificación de comisión | Flujo del preceptor y aprobación del Director (verificar el estado real) | 1-2 | D | ⏳ |
| E10 Decisiones de reglas abiertas | Recursar una regularizada, quién decide el cupo de cursos, excepciones del Director consumibles | decisión | D | 🛑 decisiones de Gabriel |
| E11 Aviso en el cierre sin límite de inasistencias | Aviso claro, sin bloquear, cuando la comisión no tiene límite configurado | 1 | – | 👀 PR #871 |

### Bloque F: Rendimiento que queda

Estado medido al 13-nov contra la línea base del 4-nov: deudores de 3,2 s a 0,13 s (2.607 consultas a 6), padrón de 0,65 s a 0,025 s, mis inscripciones de 99 ms a 12 ms.

| Paquete | Qué entrega, en llano | Tamaño | Riesgo | Estado |
|---|---|---|---|---|
| F1 Deudores paginado de verdad | Hoy la página de 25 tarda casi igual que la lista completa porque se recorta en memoria; pasarlo a SQL | 1 | P | ⏳ |
| F2 Padrón de alumnos paginado | El padrón devuelve todo (204 KB); paginar y buscar en el servidor | 1-2 | C | ⏳ |
| F3 Notificaciones livianas | Contador de no leídas y lista paginada | 1 | C | ⏳ |
| F4 Grilla de notas y reportes del docente | La grilla es lo más lento bajo concurrencia (≈400 ms con 13 consultas) | 1 | – | ⏳ |
| F5 Seed de rendimiento arreglado | El seed de `perf/` ya no funciona con el esquema actual (nombre de cuatrimestre); más un test que lo vigile | 1 | – | ⏳ |
| F6 Medición a volumen real | Volver a medir con el volumen del instituto importado y fijar presupuestos; documentar el límite de pedidos por usuario (429) | 1 | – | ⏳ tras D13 |
| F7 Precache selectivo del service worker | Hoy precachea todo (≈3,3 MiB); solo lo esencial | 1 | – | ⏳ |

### Bloque G: Seguridad de producción

| Paquete | Qué entrega, en llano | Tamaño | Riesgo | Estado |
|---|---|---|---|---|
| G1 IP real y límites con el proxy | Proxies de confianza y variable de rangos para que el bloqueo por IP use la IP del cliente | incluido | S | ✅ en A1 (verificado) |
| G2 Cookie segura para el refresh | El token de refresh sale del almacenamiento del navegador y pasa a cookie `HttpOnly` | 2 | S | ⏳ |
| G3 CSP estricta | Quitar `unsafe-inline` de estilos y revisar con el front real | 1 | S | ⏳ |
| G4 Auditoría central | Tabla de «quién hizo qué» para cambios sensibles | 2 | S | ⏳ |
| G5 Test que recorre toda la matriz | Que falle si aparece un endpoint sin regla de autorización | 1 | S | ⏳ |
| G6 Otros usuarios enumerables | `/auth/register` y la bandeja de autorizaciones dejan averiguar qué usuarios existen | 1 | S | ⏳ |
| G7 Prueba de intrusión interna | Revisión ofensiva de los flujos de login, recuperación y pagos | 2 | S | ⏳ |
| G8 Rotación de secretos | Procedimiento y prueba de rotar JWT, base y credenciales | 1 | S | ⏳ |

### Bloque H: PWA

| Paquete | Qué entrega, en llano | Tamaño | Riesgo | Estado |
|---|---|---|---|---|
| H1 Versión nueva activa | Buscar actualizaciones al volver a la app y avisar | 1 | – | ⏳ |
| H2 Manifest y orientación | Quitar `orientation: portrait` y revisar ícono, nombre y colores | 1 | – | ⏳ |
| H3 Sesión vencida estando offline | Qué pasa cuando el acceso vence sin conexión | 1 | S | ⏳ |
| H4 Pruebas offline automáticas | Matriz de casos de uso por estado (online, offline, lenta, reanudación, versión nueva, sesión vencida) | 2-3 | – | ⏳ |
| H5 Pruebas en iOS y Android reales | Verificación manual guiada con dispositivos | 1 | – | 🛑 requiere dispositivos y personas |

### Bloque I: Cobros y correo reales

| Paquete | Qué entrega, en llano | Tamaño | Riesgo | Estado |
|---|---|---|---|---|
| I1 Correo real | Cuenta de Brevo, dominio verificado (SPF y DKIM), variables cargadas, prueba de envío | <1 | – | 🛑 tarea de Gabriel con el instituto |
| I2 Mercado Pago real | Probar pago, webhook y conciliación con credenciales de prueba y luego reales | 1 | P | ⏳ tras A2 |
| I3 Transferencia y efectivo | Verificar punta a punta el circuito con comprobante y confirmación de staff | 1 | P | ⏳ |

### Bloque J: Calidad y deuda que conviene cerrar antes o poco después

| Paquete | Qué entrega, en llano | Tamaño | Riesgo | Estado |
|---|---|---|---|---|
| J1 Claves foráneas faltantes | Integridad de plata: pago anual y líneas de factura | 1 | P | ⏳ |
| J2 Precio fase 2 | Borrar las columnas viejas de precio (ya no las lee nadie) | 1-2 | P | ⏳ |
| J3 Valor sin uso | Sacar el valor `REJECTED` del tipo «no disponible» de la constancia | <1 | C | ⏳ |
| J4 Test explícito del endpoint retirado | Que el endpoint viejo de constancia devuelve 404 | <1 | – | ⏳ |
| J5 Retiro de los campos viejos de «regular» | Ruptura de contrato; solo con autorización | 1-2 | C | 🛑 autorización de Gabriel |
| J6 Test del seed completo con el dataset `full` | `seededGradesAndAttendance…` asume el dataset `ci` | <1 | – | ⏳ |
| J7 Dependabot pendiente | pitest (#808) | <1 | – | ⏳ |

## 4. Lo que NO entra (y por qué)

| Tema | Por qué no |
|---|---|
| Facturación electrónica con ARCA/AFIP ([[Épica 20 - Factura electrónica AFIP]]) | La facturación sale apagada; el instituto cobra por fuera. Se retoma si se decide emitir facturas fiscales desde la app |
| Pasarela de pagos multi-proveedor, costeo por curso | No son necesarios para operar |
| Caché en el backend, vistas materializadas, endpoints agregados por pantalla | Se descartan hasta que una medición a volumen real los justifique |
| Ordenar Spring Modulith (≈1.500 violaciones congeladas) | Sin valor visible para el usuario; no bloquea nada |
| Importar deudas viejas | Decidido: saldo inicial en cero |

## 5. Orden de ejecución

1. **Ola 1 (en curso):** A1 ✅, B1 y B2 👀, C1 y C2 🔄, spec de importación ✅.
2. **Ola 2:** A3 staging, D0 diseño del asistente, D1 a D3, E1 a E4 (huecos de los primeros días), F1 a F3 (paginaciones), A6 recarga ante versión nueva.
3. **Ola 3:** D4 a D8, C3, G2 a G6, E5 a E9, H1 a H3.
4. **Ola 4:** D9 pantalla del importador, D13 ensayo general, I1 e I2 con credenciales, B3 a B5, F6 medición a volumen real, H4.
5. **Salida:** carga real, invitaciones por oleadas (D11), vigilancia reforzada las primeras semanas.

**Releases:** se corta uno por cada 15 PRs, por cierre de jornada con al menos 5, o antes de una ventana de migraciones. El release 18 lleva el precio (V222) y el índice de la purga (V223), con el smoke de migración correspondiente.

## 6. Decisiones pendientes de Gabriel

1. Proveedor y dominio (A2).
2. Imágenes: ¿se construyen en el servidor o se publican en un registro? (A4)
3. Origen real de los datos históricos (D12).
4. Aprobar el diseño de las pantallas legales y conseguir un abogado para los textos (C2 y C4).
5. Decisiones de reglas académicas abiertas: recursar una regularizada, quién decide el cupo de cursos, excepciones del Director consumibles (E10).
6. Autorizar o no el retiro de los campos viejos del contrato de «regular» (J5).
7. Cuenta de correo del instituto con dominio propio (I1).

## 7. Riesgos principales

| Riesgo | Mitigación |
|---|---|
| Importación con efectos colaterales (mails, notificaciones, facturas) | Historial cerrado de solo lectura, facturación OFF obligatoria, test que cuenta tablas, ensayo en staging |
| Datos académicos mal cargados | Validar sin escribir, reporte por fila, rollback hasta sellar, revisión por el instituto en el ensayo |
| Pérdida de datos | Backups con prueba de restauración automática y simulacro cronometrado |
| Un deploy rompe pantallas abiertas | Recarga ante versión nueva (A6), aviso de versión en la PWA |
| Plata (precio obligatorio, cuenta corriente) | Revisión de plata en cada PR que la toca; saldo inicial en cero |
| Carga de la máquina con muchos agentes | Máximo 3 con Maven a la vez; sin suites completas locales |

- [[Selector de rol]] — mockup en revisión: pantalla «¿Con qué rol querés entrar?» y cambio de rol desde el shell.


## Checklist antes de PRENDER facturación (agregado 14-nov, paso B de cohortes #898)

- Las inscripciones importadas tienen cohorte real asignada (plantilla anual y cohorte INACTIVAS, ventana de admisión cerrada de un solo día, inicio de cursada 1-mar/1-ago), pero **sin configuración de facturación publicada**: antes de prender facturación, publicar la configuración de cada plantilla/cohorte y revisar que el planificador no genere cuotas del pasado para alumnos importados (deudas viejas no se importan: saldo cero).
- Si ya existía una cohorte real para (carrera, año, ingreso) se reutiliza: verificar que no arrastre descuentos de entrada a alumnos históricos.
- `ProgramEnrollment.effectiveBillingTemplate()` falla con NPE sin cohorte ni plantilla: hoy no tiene llamadores fuera de la entidad; revisar si se incorpora algún llamador.
- El rollback de la importación retiene plantilla y cohorte (inactivas) igual que la estructura.


## Decisiones del orquestador para D6 Egresos (15-nov-2026, a confirmar por Gabriel)

El agente de D6 frenó en Definition of Ready con seis preguntas de modelo. Se tomaron las opciones conservadoras y se retomó; Gabriel puede vetarlas al revisar el PR.

- **Dónde vive el número de registro:** columnas nuevas nullable en `graduation_request` (`registry_number` VARCHAR(20), `legacy_title_number` VARCHAR(50)), aditivo. No se crea certificado histórico.
- **Egreso sin número de registro:** queda NULL, sin numerar y sin «S/D» (el «S/D» decidido es solo para libro y folio de actas). Hoy ningún código del sistema asigna `registryNumber`: no existe esquema de numeración.
- **Inscripción:** el egreso exige una inscripción ya COMPLETED con `completionDate` = `graduationDate`; deshacer borra solo la solicitud creada por el lote. Se aparta de la spec literal («el egreso marca COMPLETED»).
- **Fechas de la solicitud histórica:** `requestedAt` = `decidedAt` = `graduationDate` al mediodía; sin `decidedBy`.
- **Regla 7 (sin cursadas posteriores al egreso):** error de fila si la consulta es barata; si no, diferida.
- **PREGUNTA ABIERTA DE PRODUCTO (diferida):** ¿el egreso importado habilita el certificado de egreso a pedido (spec P8)? Hoy ningún código emite certificados con número de registro y el certificado exige PDF y snapshot. Se decide antes de importar datos reales.

## Estado 18-nov

Todos los datos de esta sección son «según el coordinador 18-nov, sin verificar contra GitHub».

PRs mergeados desde el release 23 (según el coordinador 18-nov, sin verificar contra GitHub): #952 #957 #960 #966 #969 #970 #971 #973 #977 #983 #984 #987 #988 #990 #993 #1000 #1001.
- Comunicación masiva Fase 2: mergeada, #948 y #967 (según el coordinador 18-nov, sin verificar contra GitHub).
- Confirmar/cancelar: #979 abierto.
- Retención: #989 abierto.
- Ciclo de vida: #994 abierto.
- WhatsApp: #998 y #1002 abiertos; apagado por defecto, con interruptor del Director.
- Todos los ítems de esta lista son «según el coordinador 18-nov, sin verificar contra GitHub».
- Release 24: pendiente tras la cadena de PRs (según el coordinador 18-nov, sin verificar contra GitHub).

## Notas relacionadas

- [[Opciones de infraestructura - gratis a pago (28-nov)]]: opciones de infraestructura ordenadas de gratis a pago, con lo decidido el 28-nov y los disparadores para pagar.
