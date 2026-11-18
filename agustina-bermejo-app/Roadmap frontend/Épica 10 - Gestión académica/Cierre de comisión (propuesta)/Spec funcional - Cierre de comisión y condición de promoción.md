---
proyecto: agustina-bermejo-app
tipo: spec funcional
épica: 10
estado: borrador con decisiones de Gabriel del 10-nov incorporadas; la spec completa NO está aprobada (hay preguntas abiertas en §11)
mockup: https://claude.ai/artifact/DkeFn6n6GD8RqKqBcBB2m1 (v3)
---

# Spec funcional — Cierre de comisión: alumnos en condición de promoción

Técnica: [[Spec técnica - Cierre de comisión y condición de promoción]]

## 1. Qué resuelve y para quién
Pedido de Gabriel: "cuando se termina la comisión, el docente debería ver una página de alumnos en condición de promoción, con notas de los parciales, apta administrativa (pagos OK), legajo completo, y si promociona o va a final".
Hoy el docente solo tiene la grilla de notas (`TeacherGradeGrid`), que muestra una condición (en curso / regular / libre / aprobado / desaprobado) pero no junta pagos ni legajo, no tiene un momento de "cierre" y no hay un acta imprimible. Esta feature agrega la **planilla de cierre** (docente), un **proceso de aprobación del cierre** (Director) y el **acta impresa**.

## 2. Lo que YA existe (verificado en `origin/develop`, ver spec técnica §1)
- Condición de cursada calculada por `GradeItemRecorder.calculateResult` al cargar cada nota: `REGULAR`, `FAILED`, o `APPROVED` + `FinalGradeType.PROMOTION` (promoción sin final) si todos los parciales (EXAM) llegaron a `EvaluationScheme.promotionMinGrade` (GradeItemRecorder:347-357). No hay estado "PROMOTED": promocionado = `APPROVED` + `PROMOTION`.
- "Va a final" = `REGULAR` (cursó, no promociona, rinde final). "Libre" por inasistencias = `GradeGridCondition.FREE` (derivado, no persistido).
- **No existe** ningún chequeo de pagos ni de legajo en la condición. **No existe** "cierre de comisión". `billingStanding` no existe en el código.
- La decisión D-2 (condición solo con notas publicadas) **todavía no está implementada**: hoy se calcula con todo lo cargado y `APPROVED` dispara el pedido de egreso (GradeItemRecorder:148-150). Esta feature la necesita (ES-5).

## 0.0 Referencia: la planilla de promociones en papel (10-nov)
Gabriel compartió la planilla que se usa hoy ("no tienen que ser tal cual, es un ejemplo"). Tiene: encabezado institucional (Provincia de Buenos Aires, Dirección de Educación de Gestión Privada, DIEGEP 4512), libro y folio manuscritos, carrera, módulo, profesor, turno, cursada, correlativa, curso y año; por alumno N.°, apellido y nombre, DNI, "espacio del docente" (1.° nota, recuperatorio, 2.° nota, recuperatorio) y "espacio del preceptor" (requisitos CORREL., ASIST, NOTA, LEG, ADM con tilde o cruz, Promociona/Final, nota de promoción en número y letras); bajas tachadas sin notas; recuadro de requisitos (asistencia, calificación >= 7, apto administrativo, legajo completo, correlativas); pie con fecha de entrega, firma del docente, total de promociones en letras y sello "Apto administrativo" con firma de la Secretaría Académica. Es referencia de lo que se hace hoy, no un formato a copiar. En el sistema los requisitos del preceptor pasan a ser automáticos.

## 0.1 Decisiones de Gabriel (10-nov, planilla en papel), definitivas
1. **La Secretaría Académica es el rol ADMINISTRATIVO**: el Administrativo aprueba y cierra el acta (reemplaza al Director en ese paso). La reapertura queda como estaba (solo Director, con motivo); queda como pregunta abierta porque cambió el cierre.
2. **El Preceptor queda en solo lectura.**
3. **Los 5 requisitos se muestran por alumno como tilde/cruz**, también en la planilla impresa y en el acta (sin montos ni detalle de documentos). En Correlativas hay un tilde y, por alumno, un detalle (drawer) con código y nombre de cada correlativa, estado del alumno en ella (aprobada, regular, no cursada, exceptuada) y link a su historial académico.
4. **Numeración del acta doble**: número del sistema `ACTA-AAAA-NNNN` más libro y folio, que carga el Administrativo al cerrar.

## 0.3 Decisiones de Gabriel tras revisar v6 (10-nov), definitivas
1. **Tarjetas de KPI clickeables**: son atajos de filtro de la columna Condición final (mismo estado, sincronizadas): una tarjeta activa equivale al filtro de un solo valor, se quita volviendo a tocarla, se combina con los filtros de columna Pagos y Legajo, y "Limpiar filtros" limpia todo. Se muestra un chip con el filtro activo y el contador "(n de N)". Accesibles: `aria-pressed`, foco visible, 44 px. (Cambia la recomendación previa de `ux-advisor` de tarjetas solo lectura.)
2. **Ordenamiento** por alumno, DNI, condición final, notas de parcial, promedio, asistencia y nota de promoción, con botón en el encabezado, indicador y `aria-sort`. Orden por defecto: alfabético por apellido, como el papel (las bajas quedan en su lugar; con otro orden, al final).
3. **Recuperatorios, confirmado**: cuota por defecto 1 por materia, compartida entre los parciales y configurable; se puede recuperar un parcial aprobado y vale el recuperatorio aunque sea menor; lo carga el docente; la nota original se conserva. **Regla nueva: los TP deben estar aprobados para poder rendir un parcial** (y por lo tanto su recuperatorio).
4. **Nota de promoción sin letras.** Pregunta 29 cerrada.
5. **Correlativa incumplida**: no puede aprobar. Con notas y asistencia correctas pero una correlativa sin aprobar, el alumno **no promociona**: condición final "Va a final" (queda REGULAR, nunca APPROVED), con alerta. Gabriel aclara que este caso no debería ocurrir (sin correlativas no debería poder anotarse): la validación del cierre es una **segunda barrera**.

## 0.2 Decisiones de Gabriel tras revisar v5 (10-nov), definitivas
1. **Estado final visible**: columna "Condición final" junto al nombre (Promociona, Va a final, Libre, Desaprobado; "Promoción condicionada" es un estado provisorio hasta que se regularice o el Director exceptúe). Los KPIs y los totales reflejan "Total de promociones" y "Total que van a final".
2. **Sin vista previa del acta en pantalla.** En su lugar, botón **Exportar** con dos opciones: planilla de cálculo (.xlsx) y PDF. El diseño del acta A4 queda como especificación del PDF (§8), no se muestra. Respeto de tildes y ñ obligatorio (ver spec técnica).
3. **Recuperatorios**: existen en la operación. Cada parcial tiene recuperatorio; la **cantidad de recuperatorios por materia es configurable**; hay una **cuota por materia compartida entre los parciales** (si usé el recuperatorio del primero no puedo usar el del segundo, salvo que la materia tenga cuota mayor, como las anuales con más parciales); la nota del recuperatorio **reemplaza a la del parcial original, pero la original no se borra** (queda en historial y auditoría); para promedio y promoción se usa la del recuperatorio.
4. **Asistencia**: **no hay umbral propio de promoción**; es el mismo de regularidad (`maxAbsenceRate`, configurado por comisión). Regla: asistencia por debajo del umbral de regularidad, el alumno no promociona (queda libre según la regla vigente). Se sacaron los 75% y 60% inventados.
5. **Nota de promoción con decimales**: el promedio tal como lo guarda el sistema (2 decimales, `Grade.average`, HALF_UP), sin redondear a entero. Se mantiene lo que ya hace `evaluatePromotion`.

## 0. Decisiones de Gabriel (10-nov), definitivas
1. **Proceso B**: el sistema calcula un borrador, el docente confirma y puede observar, el **Administrativo** (antes Director, ver 0.1) cierra el acta numerada `ACTA-AAAA-NNNN`, inmutable. Recordatorios automáticos al docente a los 3 y 7 días; el Director puede cerrar dejando constancia de que el docente no confirmó.
2. **Promoción condicionada**: alumno que cumple las notas de promoción pero con pago pendiente o legajo incompleto. Promociona solo si regulariza; si no, va a final. El Director puede exceptuar con motivo. Con facturación apagada, pagos figura como **No verificado** y no bloquea.
3. **Privacidad hacia el docente**: ve Sí/No de pagos y Sí/No de legajo, sin detalle. Nunca montos ni qué documento falta (ese detalle es solo del Director).
4. **Corrección post-cierre**: solo el Director, reabriendo con motivo, con auditoría, aviso al docente y a los alumnos, y nueva versión del acta.

## 3. Reglas de negocio (Resultado sugerido por alumno)
Todo se calcula solo con notas **publicadas** (D-2) y clases no canceladas.

| Resultado sugerido | Regla |
|---|---|
| **Promociona** | Materia con `promotionMinGrade`; todos los parciales (EXAM) publicados y >= nota de promoción; TPs aprobados si hay; no libre por inasistencias. Nota final = promedio de parciales. |
| **Va a final** | No promociona pero queda regular: promedio >= `minRegularGrade`, TPs aprobados, no libre. |
| **Desaprobado (recursa)** | Promedio < `minRegularGrade` o TP desaprobado (FAILED). |
| **Libre por inasistencias** | Supera `maxAbsenceRate` (ya existe, `SectionFreeByAbsencesFinder`). |
| **Pendiente** | Falta publicar algún parcial/TP esperado: no hay resultado, se muestra qué falta. |

Dimensión administrativa (aparte del resultado académico):
- **Pagos**: `OK` / `NO OK` / `NO VERIFICADO` (motor de facturación apagado o sin datos). El docente ve **solo ese estado**, nunca montos, conceptos ni fechas.
- **Legajo**: Sí/No para el docente (completo o no). El **Director** además ve qué documento falta (hoy los 3 de `DocumentType`: DNI frente, DNI dorso, analítico).
- **Apta administrativa** = pagos OK y legajo completo.

Combinación (decidida): un alumno que cumple notas para promocionar pero **no es apto administrativo** queda **"Promoción condicionada"** (único nombre en toda la UI). Si al aprobar el cierre sigue sin regularizar, va a final; el Director puede exceptuarlo con motivo (queda auditado y es reversible hasta el cierre). El acta formal nunca imprime "condicionada": proyecta el resultado final (va a final o promociona por excepción).

## 4. Proceso de aprobación (decidido: B)

A y C quedan como contexto de la decisión.

Estados del **cierre** (por comisión): `NO_DISPONIBLE` -> `BORRADOR` (calculado por el sistema) -> `CONFIRMADO_DOCENTE` -> `CERRADO` (acta emitida, inmutable) -> (`REABIERTO` por Director, con motivo) -> `CERRADO`.

**A) Sistema calcula, docente solo mira, Director cierra.** Docente solo lectura; Director cierra el acta. Pro: mínimo trabajo, sin nueva responsabilidad docente. Contra: nadie "firma" lo que el docente vio; el docente no puede marcar observaciones; el reclamo llega tarde.

**B) Borrador -> docente confirma -> Director aprueba y cierra (DECIDIDA por Gabriel, 10-nov).** El docente revisa y confirma ("estoy de acuerdo con las notas, asistencia y resultado") y puede dejar una observación por alumno. El Director aprueba, se emite el acta numerada (inmutable) y recién ahí los alumnos pasan a `APPROVED/PROMOTION` (los que promocionan) o quedan `REGULAR` (final) / `FAILED`. Correcciones posteriores: solo el Director, con motivo y aviso, como la corrección de notas hoy (`PublishedGradeCorrector`). Pro: doble control, coherente con la corrección de notas y con el "alumno solo ve estados respaldados por notas publicadas". Contra: un paso más por comisión. Si el docente no confirma: recordatorios a los 3 y 7 días y el Director puede cerrar con la constancia "no confirmado por el docente" (decidido).

**C) Cierre automático al vencer un plazo.** Pasado N días del fin del término se cierra solo. Pro: nada queda abierto. Contra: cierra con datos que nadie revisó, y cierra mal si hubo un parcial sin publicar. Se descarta como regla principal; sirve como **recordatorio** (`SectionEvaluationConfigReminderJob` ya es el mismo patrón).

Efectos del cierre `CERRADO`: promocionados quedan **aprobados sin final** (cuentan para correlatividades `APPROVED` y para egreso); "va a final" quedan `REGULAR` (cuentan para correlatividades de tipo regular, y habilitan inscripción a mesa); desaprobados/libres no cuentan.

## 5. Cuándo se habilita la pantalla
Propuesta: **visible desde que todas las columnas esperadas (parciales/TP) están publicadas** o desde la fecha de fin del término, lo que ocurra primero (el docente puede ir viendo el borrador antes). **Confirmar** (docente) se habilita desde que todo está publicado. **Aprobar/cerrar** (Director) se habilita a partir del fin del término (porque hasta esa fecha el Director puede corregir notas). Se pregunta a Gabriel.

## 6. Quién ve y quién actúa (matriz)
| Acción | Docente de la comisión | Otro docente | Administrativo | Director | Preceptor | Alumno |
|---|---|---|---|---|---|---|
| Ver planilla de cierre | si (Sí/No de pagos y legajo) | no | si (con qué documento falta) | si (con qué documento falta) | solo lectura (Sí/No) | no |
| Ver detalle de correlativas por alumno | si | no | si | si | si | no |
| Confirmar | si | no | no | no | no | no |
| Dejar observación por alumno | si | no | no | no | no | no |
| Aprobar y cerrar (carga libro y folio) | no | no | si | no | no | no |
| Cerrar sin confirmación del docente (con constancia) | no | no | si | no | no | no |
| Exceptuar promoción condicionada (con motivo) | no | no | no | si (rec., pregunta 24) | no | no |
| Reabrir con motivo | no | no | no | si (pregunta 25) | no | no |
| Imprimir planilla de trabajo | si | no | si | si | si | no |
| Descargar acta PDF (cerrada) | si | no | si | si | si | no |

## 7. Privacidad
- Docente: pagos Sí/No/No verificado y legajo Sí/No, sin detalle. Nunca montos, cuotas, deuda, medio de pago ni motivo financiero detallado. Para regularizar, el alumno consulta en Administración. Solo el Director ve qué documento falta.
- **Acta formal impresa (cambia por la decisión 0.1.3)**: como el papel, lleva los 5 requisitos con tilde o cruz, sin montos ni detalle de qué documento falta. Antes se había propuesto sin pagos ni legajo; **pregunta abierta 23** (rec.: tilde/cruz, que es lo que hoy circula). La planilla de trabajo lleva la leyenda "Uso interno".

## 8. Exportación (reemplaza a "Impresión")
Botón **Exportar** con dos opciones:
- **Planilla de cálculo (.xlsx)**: se puede exportar siempre. Mientras el cierre no esté cerrado lleva la leyenda "BORRADOR, sin valor de acta" en la hoja y en el nombre del archivo. Contiene todas las columnas de la pantalla (alumno, DNI, condición final, notas con recuperatorio y nota original, cuota usada, promedio, los 5 requisitos como Sí/No, nota de promoción) y las bajas marcadas. Pagos y legajo solo Sí/No (más detalle de documento para Administrativo y Director).
- **PDF del acta**: **solo existe tras el cierre**. Antes de cerrar la opción figura deshabilitada con el motivo ("se genera al cerrar").
**Diseño del acta en PDF (especificación, no se muestra en pantalla)**: encabezado institucional (instituto, Provincia de Buenos Aires, Dirección de Educación de Gestión Privada, DIEGEP 4512, tomado de la configuración del instituto), número `ACTA-AAAA-NNNN` y versión, libro y folio, carrera, módulo, profesor, turno, cursada, curso y año; tabla N.°, apellido y nombre, DNI, 1.° y 2.° parcial (efectiva, con la original aclarada si hubo recuperatorio), correlativas, asistencia, nota, legajo y administrativo con tilde o cruz, condición (Promociona o Va a final) y nota de promoción con decimales; bajas tachadas; recuadro de requisitos; fecha de entrega, firma del docente, total de promociones y total que van a final, sello "Apto administrativo" y firma de Secretaría Académica. Sin montos ni detalle de documentos. **Letras en la nota** (pregunta 29): se propone omitirlas, porque con decimales ("8,50 (ocho con cincuenta)") el papel pierde claridad.

## 9. Criterios de aceptación
- Dado un docente titular de la comisión, cuando abre "Cierre de comisión", entonces ve una fila por alumno con notas de cada parcial, promedio, asistencia %, pagos (sí/no), legajo (Sí/No), resultado sugerido.
- Dado un parcial sin publicar, entonces el alumno figura "Pendiente" y la pantalla indica qué columna falta; no se puede confirmar el cierre.
- Dado un alumno con todos los parciales >= nota de promoción y pagos OK y legajo completo, entonces figura "Promociona".
- Dado el mismo alumno con pago pendiente, entonces figura "Promoción condicionada" y no "Promociona".
- Dado un docente que no dicta esa comisión, entonces recibe 403/404 sin datos.
- Dada una respuesta de la API para el docente, entonces no contiene ningún importe ni detalle de deuda.
- Dado el cierre confirmado por el docente, entonces el Director recibe notificación y puede aprobar solo desde el fin del término.
- Dado un cierre `CERRADO`, entonces ningún docente puede modificar notas ni resultado; el Director solo reabre con motivo (>= 10 caracteres) y todo queda auditado.
- Dado el cierre aprobado, entonces cada promocionado queda `APPROVED/PROMOTION`, el resto `REGULAR`/`FAILED`, y el alumno recibe aviso de su resultado.
- Responsive: usable a 390 px sin texto encimado.

## 10. Fuera de alcance
Cálculo de mora/billingStanding; final libre; generación de mesa de examen desde el cierre; firma digital criptográfica del acta; edición de pagos o legajo desde esta pantalla.

## 11. Preguntas: estado tras las decisiones del 10-nov
**Decididas por Gabriel (10-nov):** 1 (el sistema propone, el docente confirma/observa, el Director cierra), 2 (alternativa B con recordatorios), 4 (corrección post-cierre solo Director, reabriendo), 5 (recordatorios a los 3 y 7 días; el Director cierra con constancia), 6 y 7 (promoción condicionada por pago o legajo; excepción del Director con motivo), 8 (facturación apagada: No verificado, no bloquea).

**Decisión provisoria (recomendación del agente anterior, sin confirmar; ABIERTAS para Gabriel):**
3. Habilitación: ver la planilla desde que todo está publicado; confirmar desde que todo está publicado; aprobar/cerrar desde el fin del término.
9. "Legajo completo" = los 3 tipos actuales de `DocumentType`; ampliar cuando exista catálogo por carrera.
10. Materia sin `promotionMinGrade`: la pantalla sirve igual, resultado Va a final/Desaprobado y sin columna de promoción.
11. El preceptor ve la planilla en solo lectura; el listado de comisiones por cerrar del Director queda para una segunda etapa.
12. "Fin de comisión" = fin del término (`SectionTermEndFinder`).
13. El acta no lleva pagos ni legajo; numeración `ACTA-AAAA-NNNN` correlativa por institución.
14. El pedido de egreso de los promocionados se genera recién al cierre (corrige E-2).

**Nuevas, surgidas del mockup v3 (abiertas, con recomendación):**
15. Plazo para que un alumno condicionado regularice antes de que el Director apruebe. Rec.: sin plazo propio; rige hasta que el Director aprueba.
16. Largo mínimo del motivo (excepción, reapertura, cierre sin confirmación). Rec.: 10 caracteres, como en la reapertura.
17. Reabrir: ¿se vuelven a pedir confirmación del docente y aprobación del Director? Rec.: sí, ambas, y el acta pasa a la versión siguiente.
18. Aviso a los alumnos al cierre: ¿incluye el motivo cuando hay excepción o va a final por no regularizar? Rec.: solo el resultado, sin datos administrativos.

## 11.1 Preguntas nuevas tras la planilla en papel (ABIERTAS, con recomendación)
19. **DECIDIDA por Gabriel:** nota de promoción con decimales (promedio como lo guarda el sistema). Cerrada.
20. **Recuperatorios (decidido en parte, ver 0.2.3).** Ambigüedades abiertas, con recomendación: (a) la cuota por materia se define en el esquema de evaluación (rec.: por defecto 1; las anuales la suben); (b) ¿se puede recuperar un parcial ya aprobado? (rec.: sí, mientras haya cuota, y siempre vale la del recuperatorio aunque sea menor); (c) ¿quién carga el recuperatorio? (rec.: el docente, en la grilla de notas, y se publica igual que un parcial); (d) ¿el recuperatorio de un parcial desaprobado afecta la condición de TP? (rec.: no aplica a TP, solo a parciales EXAM).
21. **DECIDIDA por Gabriel:** asistencia con el mismo umbral que regularidad (ver 0.2.4). Cerrada.
22. **DECIDIDA por Gabriel (0.3.5):** va a Final con alerta. Falta definir: (a) qué ve el docente (rec.: solo "Correlativa pendiente: ver Administración", sin detalle; el detalle lo ven Administrativo, Director y Preceptor); (b) si un regular que debe una correlativa puede rendir el final (rec.: no hasta aprobarla, es lo habitual en los reglamentos); (c) si desaparece la alerta cuando la correlativa se aprueba antes del cierre (rec.: sí, se recalcula al aprobar).
23. **Acta con tilde/cruz de legajo y pagos** (ver §7). Rec.: sí, sin detalle.
24. **Quién exceptúa una promoción condicionada** ahora que el Administrativo cierra: Rec.: solo el Director, con motivo (el mockup lo muestra así).
25. **Quién reabre** ahora que cierra el Administrativo: Rec.: solo el Director, con motivo (sin cambios).
26. **Detalle de qué documento falta**: Rec.: lo ven el Administrativo y el Director (hoy el mockup lo muestra a ambos); el docente y el Preceptor solo Sí/No.
27. **Confirmación del cierre en dos pasos**: Rec. de `ux-advisor`: pantalla de confirmación con tabla de impacto (promocionan, van a final, libres) y carga de libro y folio, en lugar de un diálogo.
28. **Móvil con 15 columnas**: Rec. de `ux-advisor`: agrupar notas y requisitos en columnas compuestas; Gabriel pidió planilla completa, a decidir en la implementación.

## 12. Mockup
v8 (10-nov, rediseño tras la crítica de Gabriel a v7): el nombre del alumno queda como texto simple; la **Condición final** es una columna propia pegada al nombre con un solo `StatusPill` por fila (color solo para el estado final); los **requisitos** (TP, Correlativas, Asistencia, Ambos parciales ≥7, Legajo, Pagos) van en un único bloque de seis íconos (✓ gris, ✗ rojo, – sin verificar) cuyos encabezados de Legajo y Pagos abren el filtro; las **alertas** (Correlativa, TP, Exceptuado, observación) son íconos con texto en una columna propia que abren el detalle o un aviso; menú **Columnas** (DNI oculto por defecto, Recuperatorios usados); las tarjetas KPI son una tira compacta sin cards (la activa lleva un anillo); se quitó "Nota promoción" (repetía el promedio) y los botones "Ver correlativas". Se mantiene todo lo decidido.
v7 (10-nov, tras la revisión de v6): tarjetas de KPI como filtros sincronizados con la columna, chip del filtro activo, ordenamiento por columna con `aria-sort`, columna "TP aprobados", alertas por alumno (correlativa sin aprobar, parcial sin TP aprobados; el pill abre el detalle de correlativas), seis tarjetas (Promociones, Condicionadas, A final, Libres, Desaprobados, Pendientes). Verificado a 390 px (filtro por tarjeta, orden, columna fija, alertas, body sin scroll horizontal); a 1440 px solo comprobé que la página no scrollea y que la tabla (2315 px de contenido) scrollea dentro de su contenedor. Revisión de `ux-advisor` aplicada: las bajas respetan el filtro, chip y contador anunciado, alertas con acción.
v6 (10-nov, tras la revisión de Gabriel): columna "Condición final" pegada al nombre (en móvil viaja con el nombre, debajo, porque es la columna fija), KPIs con "Total de promociones" y "Total que van a final", **sin vista previa del acta**, botón **Exportar** (xlsx siempre; PDF deshabilitado hasta cerrar, con el motivo visible), nota efectiva del recuperatorio con la original tachada y columna "Recup. usados 1/1" (cuota compartida), asistencia con el umbral de la configuración de la comisión y la regla de regularidad, nota de promoción con decimales. Verificado a 390 px (columna fija, body sin scroll, export, cierre con libro y folio); a 1440 px verifiqué que la página no scrollea en horizontal, pero la tabla de 14 columnas scrollea dentro de su contenedor (2011 px de contenido para 1144 visibles) y no revisé a fondo el diseño ancho.
v5 (planilla de promociones, 10-nov): agrega columnas DNI, 1.° y 2.° nota con recuperatorio, promedio, requisitos con tilde/cruz (Correl., Asist., Nota >= 7, Legajo, Pagos), nota de promoción con letras, filas de baja tachadas con etiqueta Baja y sin cómputo, total de promociones, fecha de entrega, libro y folio, detalle de correlativas por alumno (drawer con código, nombre, estado y link al historial), acta A4 con encabezado institucional con DIEGEP, firma docente y sello y firma de Secretaría Académica. Roles del mockup: Docente, Administrativo, Director, Preceptor. Mantiene la planilla móvil con columna Alumno fija de v4. Verificado a 390 px y a 1440 px (el acta en 1440 revisada con captura chica).
v4 (decisión de Gabriel, 10-nov): en móvil NO hay cards por alumno; se ve como **planilla**: tabla completa en su propio contenedor con scroll horizontal (la página nunca scrollea en horizontal), columna Alumno fija, encabezado fijo, filas de 44 px mínimo, sombra y aviso "Deslizá para ver más columnas", filtros estilo Excel en un popover fijo y estado vacío dentro de la planilla. Orden: Alumno (fija), Resultado, Parcial 1-3, Promedio, Asistencia (mín. 75%), Pagos al día, Legajo completo, Acciones; en móvil el Resultado usa etiquetas cortas ("Condicionada"). Se descartó una segunda columna fija (quedaría poco ancho para deslizar) y poner Promedio y Asistencia junto al nombre (son insumos, no la decisión). Verificado a 390 px emulado.
v3 (base): https://claude.ai/artifact/DkeFn6n6GD8RqKqBcBB2m1 (propuesta, no aprobado). Cambios de v3: legajo Sí/No (Director ve qué falta), botones con `aria-disabled` y motivo legible, filtros con Seleccionar todo / Limpiar filtro / Limpiar filtros, KPIs "sobre los N de la comisión", estado vacío en cards, acta A4 sin scroll horizontal en móvil, nombre único "Promoción condicionada", umbral de asistencia visible, diálogos de confirmación y de motivo (aprobar, cerrar sin confirmación, reabrir, exceptuar, observación), proyección del acta con la condición final.
Pendiente de la segunda revisión de ux-advisor, para la implementación (no bloquea la spec): usar `DataTable` y `ColumnFilter` reales con orden; notas individuales según el esquema de evaluación (no fijas en 3) y rótulos "Parcial n"/"TP n"; barra fija con el CTA en móvil; Breadcrumb y PageContainer; `StatCard`; el selector Docente/Director es solo del mockup.
29. **DECIDIDA por Gabriel:** sin letras en la nota. Cerrada.
30. **Valor de ejemplo del umbral de asistencia**: el mockup usa ausentismo máximo 25% como ejemplo de la configuración; el valor real sale de cada comisión.
31. **Orden de las bajas al ordenar por otra columna**: rec.: al final. Y con un filtro activo, las bajas se ocultan (el mockup las agrega al valor "Baja" del filtro si hace falta).
32. **Alerta de TP**: "Parcial sin TP aprobados" la ven todos los roles porque es académica; rec.: bloquear la carga de un parcial sin TP aprobados desde el backend (ver técnica), de modo que la alerta solo aparezca en datos viejos.
