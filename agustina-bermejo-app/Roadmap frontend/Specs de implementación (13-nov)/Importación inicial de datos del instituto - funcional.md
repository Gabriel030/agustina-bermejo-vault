---
proyecto: agustina-bermejo-app
tipo: spec funcional
estado: borrador para revisión de Gabriel (13-nov-2026); preguntas abiertas sin responder, no implementar todavía
fecha: 2026-11-13
---

# Importación inicial de datos del instituto — spec funcional

Spec técnica: [[Importación inicial de datos del instituto - técnica]].

> Nota de proceso: no se inventó ningún dato del instituto. Todo lo que depende de cómo vienen hoy sus datos (Excel, otro sistema, papel, cantidades) está en "Preguntas abiertas" y la spec asume la **forma más probable** solo donde se dice explícitamente, siempre marcada como supuesto a confirmar.

## 1. Qué resuelve y para quién

El primer instituto llega con **historia académica ya hecha**: alumnos, plan de estudios, quién cursó qué, con qué nota, quién egresó. Hoy la aplicación no tiene carga masiva: todo se carga a mano pantalla por pantalla o con el seed demo (que habla por HTTP con la propia app, simula el paso del tiempo con un reloj de demo y está pensado para datos ficticios, no para producción). Sin importación, salir a producción obliga a tipear miles de filas o a arrancar sin historia, lo cual rompe correlativas, regularidad y egresos.

Quién la usa: el **Director** del instituto o el **administrador de la plataforma** (el dueño del producto). Nadie más. El resultado lo ve todo el staff, pero cargarlo es una operación puntual, de una o pocas veces en la vida del instituto, hecha con acompañamiento.

## 2. Principio rector: «historial cerrado»

Lo importado del pasado se carga como **historial cerrado de solo lectura**: son hechos que ya ocurrieron, no operaciones que la app tenga que (re)ejecutar. Por eso la importación:

- **No dispara reglas de negocio** del flujo vivo: no valida cupos, ventanas de inscripción, correlativas al inscribir, límites de intentos de final, ni recalcula regularidad.
- **No dispara avisos**: ni notificaciones en la app, ni mails, ni eventos que otros módulos escuchen (por ejemplo, el aviso «podés solicitar tu egreso» al aprobar la última materia).
- **No toca facturación**: no emite facturas, no genera cuotas, no calcula mora, no crea movimientos de cuenta corriente. Facturación queda **apagada (OFF)** y la importación se niega a correr si no lo está.
- **No crea accesos**: los alumnos importados aparecen en el sistema pero **no pueden iniciar sesión** hasta que se los invite (ver 4.6).
- Mantiene las **fechas reales** del pasado (inscripción, nota, egreso), no la fecha en que se hizo la importación.

Lo que sí exige antes de aceptar un dato es **consistencia**: una nota requiere un alumno, una cursada y una materia que existan; una correlativa no puede formar un ciclo; un precio de carrera no puede ser vacío ni cero (regla de precios vigente); dos personas no pueden compartir documento.

## 3. Qué se importa, en qué orden y qué no

Orden de dependencias (cada bloque necesita que los anteriores existan o vengan en el mismo lote):

| # | Bloque | Contenido | Se carga como |
|---|---|---|---|
| 1 | Personas | Alumnos (con datos de tutor/contacto de emergencia si los hay) y docentes | Registros reales, sin acceso al sistema |
| 2 | Estructura académica | Carreras (con precio de lista y de matrícula), materias, plan de estudios (qué materia va en qué año/cuatrimestre), correlativas | Datos reales y vigentes: los usa el sistema hacia adelante |
| 3 | Ciclos y comisiones históricas | Períodos lectivos pasados y las comisiones que funcionaron en ellos, con docente y datos del acta (libro, folio, número) | Cerrados, no editables, sin recordatorios de cierre |
| 4 | Inscripciones a carrera | Qué alumno está o estuvo en qué carrera, desde cuándo, estado | Reales |
| 5 | Cursadas con resultado final | Por alumno y materia: comisión, condición final (regular, aprobada, desaprobada, libre/abandono), nota final, tipo (final/promoción), fecha | Historial cerrado |
| 6 | Notas detalladas (opcional) | Parciales/TP/final con fecha y nota, si el instituto las tiene | Historial cerrado, solo si la respuesta de Gabriel es que hacen falta |
| 7 | Asistencia (ver pregunta) | Resumen por cursada o detalle por clase | Solo lo que se decida |
| 8 | Egresados | Alumnos que ya egresaron, fecha y número de título/registro | Egreso histórico; el certificado con QR no se regenera salvo pedido |
| 9 | Saldos de cuenta corriente | **Fuera de la primera entrega por defecto** (ver 3.2 y pregunta de deudas) | — |

### 3.1 Qué se importa, aunque no sea obvio

- Cada comisión histórica se crea **ya cerrada** y con su acta (libro/folio/número) tal como figura en papel o en el sistema viejo. Esto reproduce el libro de actas.
- Las materias que ya no se dictan se importan igual, marcadas como inactivas, para que el historial de los alumnos tenga a qué referirse.

### 3.2 Qué NO se importa (y por qué)

- **Contraseñas** (nadie las trae de otro sistema y no se deben copiar).
- **Facturas, pagos, cuotas, mora, recargos**: motor de facturación apagado; fabricar facturas pasadas dispara reglas de mora y avisos de cobranza.
- **Deuda vieja**: por decisión vigente (Épica 19, saldo de apertura = 0 en la primera entrega) no se carga. Si Gabriel decide lo contrario, es una fase aparte que exige una decisión nueva en el registro de facturación (ver pregunta 6).
- **Staff con poder** (Director, Administrativo, Preceptor, administrador de plataforma): se crean a mano. La importación solo admite crear alumnos y docentes, para que un archivo equivocado nunca otorgue permisos.
- **Documentos adjuntos** (fotocopias de DNI, títulos): fuera de alcance.
- **Cursos cortos** (no carreras): ver pregunta 7; por defecto solo carreras en esta entrega.

## 3.3 Columnas separadas (decisión 14-nov)

En todas las plantillas, nombre y apellido van en columnas distintas, y tipo de documento y número de documento también. Lo mismo para tutor y contacto de emergencia. En los archivos de inscripciones, cursadas, notas y egresos el alumno se identifica con tipo + número de documento (dos columnas). El sistema guarda hoy el nombre del tutor y del contacto en un solo campo y el documento del tutor sin tipo: el importador une los campos al guardar. Ver guía de uso.

## 4. Flujos de usuario

### 4.1 Preparación (fuera de la app)

1. El Director descarga las **plantillas** (una por bloque, en CSV y en Excel), con ejemplo y una hoja de instrucciones por columna.
2. El instituto (o quien lo asista) completa las plantillas desde sus datos. La app **no interpreta Excels propios del instituto**: pide las plantillas. Si el origen es muy distinto, se arma aparte un paso de conversión (ver pregunta 1).

### 4.2 Crear el lote y subir archivos

1. El Director abre **Importación inicial** y crea un lote (nombre libre, ej. «Carga inicial 2026»).
2. Sube los archivos de cada bloque. Puede subir solo algunos y completar el resto después; la app muestra qué bloques faltan.
3. Cada archivo se registra con su huella (hash) para detectar que se subió dos veces el mismo.

### 4.3 Validar (ensayo sin escribir)

1. El Director pulsa **Validar**. La app procesa todo el lote **sin escribir ni un dato real** (solo guarda las filas en una zona de ensayo propia de la importación).
2. Resultado por bloque: filas válidas, con error, repetidas respecto de lo que ya existe, en conflicto. Cada error dice **archivo, número de fila, columna, código de error y mensaje en castellano** (ej. «Fila 214 — dni: 2 filas con el mismo documento»).
3. El Director descarga el **reporte de errores** (CSV), corrige los archivos y vuelve a subir. Validar se repite las veces que haga falta; cada validación reemplaza a la anterior.
4. Mientras haya errores, **Importar** no se habilita. Hay un modo opcional «importar solo las filas válidas» que se ofrece únicamente para bloques sin dependientes (ver reglas).

### 4.4 Importar (commit)

1. Con el lote validado y sin errores, el Director pulsa **Importar** y confirma en una pantalla de resumen (cuántas personas, carreras, comisiones, cursadas, egresos se van a crear; que facturación está apagada; que no se enviarán avisos).
2. La app carga por bloques en el orden de dependencias, en tandas pequeñas. Se ve el avance por bloque (barra y contadores).
3. Si una tanda falla (por ejemplo, un dato que cambió mientras tanto), se **revierte esa tanda completa**, el lote queda **parcial** y se puede **reintentar** desde donde quedó, sin duplicar lo ya cargado.
4. Al terminar se genera el **reporte final** descargable: qué se creó, qué se salteó por existir igual, qué entró en conflicto, y el detalle por fila.

### 4.5 Rollback y cierre del lote

- Mientras el lote **no esté sellado**, el Director o el administrador de plataforma puede **deshacer el lote completo**: se borran solo las filas que ese lote creó, en orden inverso. Si algo creado por el lote ya tiene actividad posterior (alguien inició sesión, se inscribió a algo nuevo, se cargó una nota nueva sobre esa persona), el rollback **se niega y lista qué lo impide**; no borra a medias.
- Cuando todo está verificado, el Director **sella** el lote («Confirmar carga inicial»): desde ahí no se puede deshacer y el lote queda como constancia de auditoría.

### 4.6 Activación de cuentas (separada de la importación)

Los alumnos y docentes importados quedan **sin acceso**. Para que entren, un paso aparte, **Invitar**, envía a quien se elija (todos, por carrera, por tanda de prueba) un mail con un enlace para elegir su contraseña (mismo mecanismo que «olvidé mi contraseña»). Se recomienda invitar **por oleadas** y empezando por un grupo chico. La importación en sí **no envía ningún mail**.

### 4.7 Caminos de error que le importan al negocio

- Archivo con columnas que no coinciden con la plantilla: se rechaza entero con la lista de columnas faltantes/sobrantes.
- Archivo con codificación o separador incorrecto: mensaje claro, sin procesar.
- Dos personas con el mismo documento, o un mismo mail para dos personas: error por fila.
- Persona que ya existe en el sistema (por documento): se **omite si los datos son iguales**; si difieren, se reporta **conflicto** y **no se pisa** (la app nunca sobrescribe datos académicos en silencio).
- Referencias rotas (nota de una materia que no está en el plan, comisión de un ciclo inexistente): error con la fila de origen.
- Facturación no apagada, o importación ya en curso para el instituto: la importación no arranca.

## 5. Reglas de negocio

1. **Solo Director o administrador de plataforma** pueden crear, validar, importar, deshacer o sellar. Cualquier otro rol recibe acceso denegado.
2. **Una sola importación activa por instituto** a la vez.
3. **Facturación debe estar OFF** para importar. Si pasó a otro modo, la importación se niega (protege contra cobros automáticos sobre datos históricos).
4. **Idempotencia por clave natural**: volver a subir/importar el mismo archivo no duplica nada. Claves: persona = tipo + número de documento; materia = código; carrera = nombre; ciclo = año + tipo; comisión = código; cursada = documento del alumno + carrera + código de comisión; etc. (columnas exactas en la spec técnica).
5. **Nunca se sobrescribe** un dato existente con diferencias: se reporta conflicto.
6. **Precios de carreras**: precio de lista y de matrícula obligatorios y mayores que cero (regla D-536); una carrera sin precio falla en la validación. «Gratis» no se importa: es un descuento.
7. **Egresado ≠ activo**: un alumno marcado egresado no puede tener cursadas pendientes posteriores a su egreso (error de consistencia).
8. **Estados coherentes**: una cursada «aprobada» exige nota final y fecha; «desaprobada» exige nota; la nota respeta el rango y los decimales de la escala vigente de la materia; la fecha de nota no puede ser anterior a la inscripción ni futura.
9. **Correlativas sin ciclos**: si el archivo de correlativas forma un ciclo, se rechaza indicando la cadena.
10. **Historial cerrado es de solo lectura**: una comisión histórica no admite cargar notas, tomar asistencia ni cambiar docente. Las correcciones se hacen con el procedimiento normal de corrección de notas publicadas (que ya existe y es solo del Director).
11. **Cada lote es auditable**: quién lo creó, quién lo validó, quién importó, quién lo selló, cuándo, desde qué archivos (huella), con qué resultado.
12. **Límites**: tamaño máximo por archivo y cantidad máxima de filas por archivo y por lote (valores en la spec técnica); superarlos se rechaza antes de procesar.

## 6. Criterios de aceptación

- Dado un lote con 3.000 alumnos válidos, cuando el Director valida, entonces ninguna tabla de negocio (personas, inscripciones, notas, facturas) cambia de contenido y el reporte muestra 3.000 filas válidas.
- Dado un archivo con 5 filas con DNI repetido, cuando se valida, entonces hay 5 errores con número de fila y columna `dni`, y **Importar** está deshabilitado.
- Dado un lote validado sin errores, cuando se importa, entonces aparecen todas las personas/carreras/comisiones/cursadas con sus **fechas históricas** y **cero** notificaciones, **cero** mails encolados o enviados, **cero** facturas y **cero** movimientos de cuenta corriente.
- Dado el mismo lote importado dos veces, entonces la segunda vez no crea filas nuevas y el reporte marca todo como «ya existía igual».
- Dado un fallo a mitad de una tanda, entonces esa tanda no deja filas a medias, el lote queda «parcial» y «Reintentar» completa el resto sin duplicar.
- Dado que facturación está en `MIRROR` o `FULL`, cuando se intenta importar, entonces se rechaza con un mensaje que lo explica.
- Dado un alumno importado, entonces no puede iniciar sesión, no recibe mails, y sí aparece en listados, historial académico y verificación de correlativas.
- Dado un alumno importado con la materia A aprobada, cuando se inscribe en la materia B que tiene a A como correlativa, entonces el sistema la reconoce como cumplida.
- Dado un alumno importado como egresado, entonces figura egresado con su fecha histórica y no se le genera un trámite de egreso nuevo ni aviso.
- Dado un lote sin sellar, cuando el Director pide rollback y nada creado tiene actividad posterior, entonces se borra todo lo del lote y el sistema queda como antes; si hay actividad posterior, se niega listando qué lo impide.
- Dado un lote sellado, entonces no se puede deshacer.
- Dado un usuario Preceptor, Docente o Alumno, cuando entra a cualquier endpoint de importación, entonces recibe acceso denegado.
- Dado que se importa un docente y se lo asigna a una comisión histórica, entonces no recibe ningún aviso de asignación.

## 7. Fuera de alcance

- Interpretar automáticamente Excels arbitrarios del instituto o conectarse a su sistema anterior (solo plantillas propias; si hace falta, un conversor aparte).
- Importar facturas, pagos, mora, saldos o deudas (decisión de la Épica 19: saldo de apertura 0).
- Importar usuarios de staff con permisos.
- Importar archivos adjuntos (documentos, fotos, títulos escaneados).
- Cursos cortos y su historial (salvo que se responda lo contrario).
- Reimportaciones periódicas o sincronización continua: esto es una **carga inicial**, no una integración.
- Pantalla de configuración avanzada del mapeo de columnas.

## 8. Preguntas abiertas (para Gabriel; con recomendación en lenguaje llano)

Se entregan además en el mensaje de cierre de esta tarea. Ninguna está resuelta con un supuesto silencioso.

1. **¿De dónde vienen los datos hoy?** (Excel, un sistema anterior, papel/libros de actas, mezcla). *Recomiendo* que el instituto o nosotros los volquemos a las plantillas; si vienen de otro sistema con exportación, armamos un conversor puntual aparte, no un importador «mágico».
2. **¿Cuántos alumnos y cuántos años de historia?** Define tamaños máximos y si hace falta procesarlo en segundo plano. *Recomiendo* diseñar para hasta 10.000 alumnos y 200.000 cursadas.
3. **¿Notas por examen o solo la situación final por materia?** *Recomiendo* solo la situación final por materia (condición, nota, fecha, número de acta); las notas parciales históricas casi nunca se consultan y multiplican el volumen por 5 a 10.
4. **¿Qué asistencia importamos?** Opciones: nada de períodos cerrados; solo el porcentaje final por cursada; o el detalle clase por clase. *Recomiendo* no importar asistencia de períodos cerrados (la regularidad ya viene en la condición final) y, solo si el cuatrimestre en curso se importa vivo, traer el detalle de ese cuatrimestre.
5. **¿Las contraseñas se generan o se invita por mail?** *Recomiendo* invitar por mail, por oleadas, con mails reales verificados; nunca generar y repartir contraseñas.
6. **¿Qué pasa con las deudas viejas?** *Recomiendo* no importarlas (alineado con «saldo de apertura 0»); si el instituto quiere verlas, mostrarlas como consulta informativa en el modo espejo de facturación, sin generar cobranza.
7. **¿Hay cursos cortos con historial, además de carreras?** *Recomiendo* dejarlos para una segunda entrega.
8. **¿Los egresados necesitan certificado con QR?** *Recomiendo* importar solo el egreso con su número de registro histórico y emitir el certificado con QR a pedido por el circuito normal, en vez de fabricar certificados con fecha vieja.
9. **¿Todos los alumnos tienen mail?** El mail es único en el sistema. *Recomiendo* exigirlo (columna obligatoria) y que quienes no tengan queden fuera del lote hasta conseguirlo; inventar mails falsos está descartado.
10. **¿Se importa el cuatrimestre en curso (alumnos cursando hoy) o solo el pasado cerrado?** El en-curso necesita reglas vivas (asistencia al día, notas parciales). *Recomiendo* importar solo lo cerrado y que el período en curso se arranque normalmente en la app desde el día de salida a producción.
11. **¿Qué precio tienen las carreras antiguas ya sin vigencia?** La regla de precios exige un valor mayor que cero también al importar. *Recomiendo* que el instituto informe un precio de referencia (histórico o actual) y no inventar uno.
12. **¿Quién acompaña la carga el día de la importación?** *Recomiendo* una prueba general en un entorno de ensayo con una copia de los datos antes de la carga real.
