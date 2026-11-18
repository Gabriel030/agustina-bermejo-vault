---
proyecto: agustina-bermejo-app
tipo: guía de uso
estado: borrador para decisión de Gabriel (13-nov-2026)
fecha: 2026-11-13
---

# Importación inicial — guía de uso y formato de datos

Versión navegable (Artifact) con el mismo contenido. Specs: [[Importación inicial de datos del instituto - funcional]] y [[Importación inicial de datos del instituto - técnica]]. Plantillas CSV en `plantillas-importacion/`.

## 1. Cómo se usa el asistente (6 pasos)

1. **Crear la importación.** Entrás a «Importación inicial» y creás un lote con un nombre (por ejemplo «Carga inicial 2026»). Ves la lista de bloques con el estado de cada uno: sin archivo, subido, con errores o listo.
2. **Subir los archivos por bloque.** Subís un archivo por bloque (CSV o Excel de las plantillas). Podés subir solo algunos y seguir después. La app rechaza un archivo con columnas distintas a la plantilla y te dice cuáles sobran o faltan.
3. **Validar sin escribir.** Apretás «Validar». La app revisa todo sin guardar nada real. Ves por bloque cuántas filas están bien, con error, repetidas o en conflicto con lo que ya existe.
4. **Corregir errores.** Cada error dice archivo, número de fila, columna y un mensaje en castellano. Descargás el reporte, corregís tu archivo, lo volvés a subir y validás de nuevo, las veces que haga falta. «Importar» no se habilita mientras haya errores.
5. **Importar.** Ves un resumen de lo que se va a crear y que facturación está apagada y no se enviará ningún aviso. Confirmás y seguís el avance por bloque. Si una tanda falla, se deshace solo esa tanda y podés reintentar sin duplicar.
6. **Revisar y cerrar, o deshacer.** Descargás el reporte final y revisás en la app. Mientras el lote no esté cerrado podés deshacerlo completo; si algo ya tiene actividad posterior, la app se niega y te dice qué lo impide. Cuando todo está verificado, lo cerrás escribiendo una confirmación y desde ahí no se puede deshacer.

## 2. Qué se importa y qué no

**Se importa**

- Alumnos y docentes (sin acceso al sistema)
- Carreras con precio, materias, plan de estudios y correlativas
- Inscripciones de cada alumno a su carrera y su estado
- Egresados con fecha y número de registro
- Segunda entrega: ciclos pasados, comisiones cerradas y resultado final por materia; notas de parciales y exámenes si hacen falta

**No se importa**

- Solo pasado cerrado: el cuatrimestre en curso se arranca normalmente en la app
- Sin deudas, facturas, pagos ni cuotas: facturación queda apagada y la importación se niega a correr si no lo está
- Sin certificados con QR: se emiten después, a pedido, por el circuito normal
- Sin contraseñas ni accesos: los alumnos quedan sin acceso y se los invita por mail después, de a grupos
- Sin personal con permisos (Director, Administrativo, Preceptor): se crean a mano
- Sin cursos cortos, asistencia de períodos cerrados ni documentos adjuntos

## 3. Formato por bloque

Fechas `2024-12-31` o `31/12/2024`; notas 1 a 10 con hasta 2 decimales, coma o punto; DNI sin puntos. Volver a subir un archivo no duplica: cada fila se reconoce por su clave; igual se omite, distinto es conflicto y no se pisa.

### 1. Personas (alumnos y docentes) (`01_personas.csv`, Entrega 1)

Una fila por persona. Clave que identifica la fila: tipo de documento + número.

| Columna | Obligatoria | Formato y valores | Ejemplo | Error típico |
|---|---|---|---|---|
| `documentType` | No | DNI, PASSPORT u OTHER. Vacío se toma como DNI. | DNI | Escribir «D.N.I.» o «LE». |
| `dni` | Sí | Solo dígitos, sin puntos ni espacios. DNI de 7 u 8 dígitos; pasaporte u otro de 4 a 20 letras o números. | 30123456 | «30.123.456» se limpia solo; un DNI de 10 dígitos falla. |
| `lastName` | Sí | Texto. | Fernández | Celda vacía. |
| `firstName` | Sí | Texto. | Lucía | Celda vacía. |
| `role` | Sí | STUDENT (Alumno) o INSTRUCTOR (Docente). Nada más: el personal con permisos se crea a mano. | STUDENT | Escribir «Director»: se rechaza. |
| `sex` | No | Texto libre (el sistema no restringe valores). | F | — |
| `birthDate` | Sí para alumnos | 2024-12-31 o 31/12/2024. Hace falta para saber si es menor de 18. | 1992-04-18 | Fecha 18/04/92 con año de dos cifras. |
| `email` | Sí | Mail válido y único en todo el sistema. Quien no tiene mail queda fuera del lote. | lucia.fernandez@ejemplo.com | Mail repetido entre dos filas o ya registrado. |
| `phone` | No | Texto, hasta 30 caracteres. | 3512345678 | — |
| `nationality` | No | Texto. | Argentina | — |
| `street, city, province, postalCode` | No | Texto. Si se dejan vacíos igual se crea un domicilio vacío (el sistema lo exige internamente). | Av. Colón 1250 / Córdoba / Córdoba / 5000 | — |
| `legajo` | No | El sistema numera el legajo solo y no permite escribirlo (verificado: la columna es de solo lectura). Esta columna hoy no se guardaría. | — | Ver pregunta 5. |
| `registeredAt` | No | Fecha de ingreso al instituto, solo alumnos. | 2021-03-01 | Fecha futura. |
| `status` | No | ACTIVE (Activo) o INACTIVE (Inactivo). | ACTIVE | «WITHDRAWN»: no existe en este campo; la baja va en withdrawalDate. |
| `withdrawalDate` | No | Fecha de baja del alumno, si se fue. | — | Fecha anterior al ingreso. |
| `guardianFirstName (Nombre del tutor), guardianLastName (Apellido del tutor)` | Menores de 18 | Dos columnas. El sistema guarda hoy un solo campo de nombre completo del tutor: el importador los une como «Nombre Apellido» al guardar. | Claudia / Gómez | Nombre y apellido en una sola columna. |
| `guardianDocumentType (Tipo de documento del tutor), guardianDni (Número de documento del tutor)` | Menores de 18 | Dos columnas. Hoy el sistema guarda solo el número y lo valida siempre como DNI (7 u 8 dígitos): el tipo se acepta en el archivo pero el modelo no lo guarda. Admitir pasaporte u otro documento del tutor exige un cambio de modelo (ver decisiones). | DNI / 18765432 | Tutor con pasaporte: hoy se rechaza. |
| `guardianRelationship, guardianPhone, guardianEmail` | Menores de 18 | Parentesco y teléfono obligatorios para menores; el mail del tutor es opcional. | Madre / 3514445566 / claudia.gomez@ejemplo.com | Menor sin parentesco o teléfono del tutor. |
| `emergencyContactFirstName (Nombre), emergencyContactLastName (Apellido)` | Menores de 18 | Dos columnas. El sistema guarda un solo campo de nombre: el importador los une al guardar. | Marcos / Fernández | Nombre y apellido juntos. |
| `emergencyContactRelationship, emergencyContactPhone` | Menores de 18 | También obligatorios para menores; opcionales para adultos. | Hermano / 3519876543 | Menor sin contacto de emergencia. |

### 2. Carreras (`02_programas.csv`, Entrega 1)

Una fila por carrera. Clave: nombre de la carrera.

| Columna | Obligatoria | Formato y valores | Ejemplo | Error típico |
|---|---|---|---|---|
| `programName` | Sí | Texto, único. | Tecnicatura Superior en Administración | Nombre con diferencias de tildes: crea una carrera distinta. |
| `level` | No | UNDERGRADUATE (Grado), GRADUATE (Posgrado), EXTENSION (Extensión), DIPLOMA (Diplomatura). | UNDERGRADUATE | Valor inventado. |
| `totalYears` | No | Entero. | 3 | — |
| `totalCreditsRequired` | Sí | Entero mayor que 0. Con 0 el sistema nunca considera que el alumno cumplió el plan. | 120 | Dejarlo en 0. |
| `totalHours` | No | Entero. | 1800 | — |
| `teachingMode` | No | IN_PERSON (Presencial), ONLINE (Virtual), HYBRID (Híbrida). | IN_PERSON | — |
| `status` | Sí | ACTIVE (Vigente) o INACTIVE (Sin vigencia). | ACTIVE | — |
| `listPrice` | Sí | Número mayor que 0, sin símbolo ni separador de miles. | 85000 | Vacío o 0 en una carrera antigua: falla igual (ver pregunta 11 de la spec). |
| `listEnrollmentFee` | Sí | Número mayor que 0 (matrícula). | 40000 | Vacío o 0. |
| `currency` | No | ARS (por defecto). | ARS | — |
| `graduationProfile` | No | Texto largo. | Técnico/a superior con… | — |

### 3. Materias (`03_materias.csv`, Entrega 1)

Una fila por materia. Clave: código de materia.

| Columna | Obligatoria | Formato y valores | Ejemplo | Error típico |
|---|---|---|---|---|
| `subjectCode` | Sí | Hasta 4 caracteres, único (verificado en la entidad). | ADM1 | Código de 6 letras. |
| `name` | Sí | Texto, único en el sistema. | Introducción a la Administración | Dos materias con el mismo nombre. |
| `weeklyHours` | No | Entero. | 4 | — |
| `gradeMode` | No | NUMERIC (nota numérica) o PASS_FAIL (aprobado/desaprobado). | NUMERIC | — |
| `maxFinalExamAttempts` | No | Entero; si falta el sistema usa su valor por defecto. | 3 | — |
| `status` | Sí | ACTIVE (se dicta) o INACTIVE (ya no se dicta, queda para el historial). | ACTIVE | — |

### 4. Plan de estudios (`04_plan_estudios.csv`, Entrega 1)

Qué materia va en qué año de qué carrera. Clave: carrera + materia.

| Columna | Obligatoria | Formato y valores | Ejemplo | Error típico |
|---|---|---|---|---|
| `programName` | Sí | Igual que en carreras. | Tecnicatura Superior en Administración | Carrera que no está en el archivo 02. |
| `subjectCode` | Sí | Igual que en materias. | ADM1 | Materia inexistente. |
| `curricularYear` | No | Año del plan: 1, 2, 3… | 1 | — |
| `curricularTerm` | No | FIRST (1.º cuatrimestre), SECOND (2.º), ANNUAL (anual). | FIRST | — |
| `credits` | Sí | Entero. Es lo que suma para egresar. | 6 | Vacío: cuenta como 0 créditos. |
| `category` | No | MANDATORY (obligatoria), ADDITIONAL_MANDATORY (obligatoria adicional), ELECTIVE (electiva). | MANDATORY | Electiva sin grupo: el grupo de electivas no está en la plantilla. |
| `recurrence` | No | PROMOTIONAL (promocional) o ANNUAL (anual). | PROMOTIONAL | — |
| `sortOrder` | No | Entero, orden en pantalla. | 1 | — |

### 5. Correlativas (`05_correlativas.csv`, Entrega 1)

Qué materia hay que tener antes de cursar otra. Clave: carrera + materia + correlativa.

| Columna | Obligatoria | Formato y valores | Ejemplo | Error típico |
|---|---|---|---|---|
| `programName` | Sí | Carrera del plan. | Tecnicatura Superior en Administración | — |
| `subjectCode` | Sí | Materia que exige. | CON2 | — |
| `prerequisiteCode` | Sí | Materia que se exige. | CON1 | Que A exija B y B exija A (ciclo): se rechaza. |
| `requirementType` | Sí | APPROVED (aprobada) o PASSED_COURSEWORK (cursada regularizada). | APPROVED | — |
| `minGrade` | No | Nota mínima, 1 a 10. | 4 | — |

### 6. Ciclos (períodos lectivos pasados) (`06_ciclos.csv`, Entrega 2)

Un cuatrimestre o año lectivo de una carrera. Clave: año + tipo + carrera.

| Columna | Obligatoria | Formato y valores | Ejemplo | Error típico |
|---|---|---|---|---|
| `year` | Sí | Año, 4 cifras. | 2021 | — |
| `termType` | Sí | ANNUAL (anual), FIRST_SEMESTER (1.er cuatrimestre), SECOND_SEMESTER (2.º), INTENSIVE (intensivo de verano). | FIRST_SEMESTER | «1C». |
| `description` | No | Texto. | Primer cuatrimestre 2021 | — |
| `startDate, endDate` | Sí | Fechas de inicio y fin. | 2021-03-15 / 2021-07-02 | Fin anterior al inicio. |
| `programName` | Sí | Carrera a la que se asocia el ciclo. | Tecnicatura Superior en Administración | — |

### 7. Comisiones históricas (`07_comisiones.csv`, Entrega 2)

Una comisión que funcionó en un ciclo. Clave: código de comisión. Todas nacen cerradas.

| Columna | Obligatoria | Formato y valores | Ejemplo | Error típico |
|---|---|---|---|---|
| `sectionCode` | Sí | Código único. | ADM1-2021-1C-A | Repetido. |
| `subjectCode` | Sí | Materia. | ADM1 | — |
| `year, termType` | Sí | Deben coincidir con un ciclo del archivo 06. | 2021 / FIRST_SEMESTER | Ciclo inexistente. |
| `name` | Sí | Nombre de la comisión (el sistema lo exige). | Introducción a la Administración - Comisión A | Vacío. |
| `shift` | No | MORNING (mañana), AFTERNOON (tarde), EVENING (noche). | MORNING | — |
| `instructorDni` | No | DNI de un docente cargado en el archivo 01. | 25890123 | Docente inexistente. |
| `closedOn` | Sí | Fecha de cierre del acta. | 2021-07-09 | — |
| `actaNumber, actaBook, actaFolio` | No | Número, libro y folio del acta en papel. Si faltan, el sistema asigna número de acta y deja libro y folio en «S/D». | 0123 / Libro 7 / Folio 45 | Números demasiado largos (límite 20 y 50 caracteres). |
| `programName` | No | Carrera del ciclo. Dejala vacía si hay un solo ciclo con ese año y tipo; si dos carreras comparten año y tipo, es obligatoria. La columna debe estar en el archivo aunque quede vacía. | Tecnicatura Superior en Administración | Ciclo ambiguo. |

### 8. Inscripciones a carrera (`08_inscripciones_carrera.csv`, Entrega 1)

Qué alumno está o estuvo en qué carrera. Clave: documento + carrera.

| Columna | Obligatoria | Formato y valores | Ejemplo | Error típico |
|---|---|---|---|---|
| `documentType (Tipo de documento), dni (Número de documento)` | Sí | Dos columnas separadas, igual que en personas. Identifican al alumno. | DNI / 30123456 | Alumno que no está en el archivo 01. |
| `programName` | Sí | Carrera. | Tecnicatura Superior en Administración | — |
| `enrollmentDate` | Sí | Fecha de inscripción. | 2021-03-01 | — |
| `status` | Sí | ENROLLED (cursando), PAUSED (pausada), COMPLETED (egresó), WITHDRAWN (baja). | ENROLLED | «Activo». |
| `completionDate` | Si egresó o baja | Fecha de egreso o de baja. | 2024-12-10 | COMPLETED sin fecha. |
| `withdrawalDate` | No | Fecha efectiva de baja. | — | — |
| `cohortYear` | No | Año de ingreso (no puede ser posterior al año actual). Se guarda en la inscripción (`entry_year`) y, junto con `intake`, asigna la cohorte de ingreso. Exige que el archivo de ciclos (02) traiga el ciclo `ANNUAL` de esa carrera para ese año. | 2021 | — |
| `intake` | Sí si hay `cohortYear` (si no, vacío) | Cohorte de ingreso: `FIRST` (marzo) o `SECOND` (agosto). El sistema crea (o reutiliza) la plantilla anual y la cohorte de esa carrera, año e ingreso, **inactivas**: sin precios, descuentos ni cargos; la facturación sigue apagada. Si se deshace el lote, la cohorte queda retenida (como la estructura académica). | FIRST | — |

### 9. Cursadas con resultado final (`09_cursadas.csv`, Entrega 2)

Una fila por materia cursada. Clave: documento + carrera + comisión + número de intento.

| Columna | Obligatoria | Formato y valores | Ejemplo | Error típico |
|---|---|---|---|---|
| `documentType (Tipo de documento), dni (Número de documento)` | Sí | Dos columnas separadas que identifican al alumno. | DNI / 30123456 | — |
| `programName` | Sí | Carrera. | Tecnicatura Superior en Administración | — |
| `sectionCode` | Sí | Comisión del archivo 07. | ADM1-2021-1C-A | Comisión inexistente. |
| `attemptNumber` | Sí | 1 la primera vez, 2 si recursó. | 1 | — |
| `status` | Sí | APPROVED (aprobada), REGULAR (regularizada, falta el final), FAILED (desaprobada), WITHDRAWN (abandonó). Los estados «cursando» no se aceptan. | APPROVED | «Libre»: no es un estado de cursada, ver pregunta 4. |
| `finalScore` | Si aprobó o desaprobó | Nota de 1 a 10, hasta 2 decimales, con coma o punto. | 8,50 | Nota 0 o 11; tres decimales. |
| `finalGradeType` | Si hay nota | FINAL_EXAM (examen final) o PROMOTION (promoción). | PROMOTION | — |
| `finalDate` | Sí si hay nota | Fecha de la nota. No puede ser anterior a la inscripción ni futura. Ver nota sobre dónde se guarda. | 2021-07-09 | Fecha anterior a la inscripción a la carrera. |

### 10. Notas por examen y parcial (`10_notas_detalle.csv`, Entrega 2 (opcional))

Segunda entrega, opcional. Clave: documento + comisión + tipo + número.

| Columna | Obligatoria | Formato y valores | Ejemplo | Error típico |
|---|---|---|---|---|
| `documentType (Tipo de documento), dni (Número de documento)` | Sí | Dos columnas separadas que identifican al alumno. | DNI / 30123456 | — |
| `sectionCode` | Sí | Comisión. | ADM1-2021-1C-A | — |
| `type` | Sí | EXAM (parcial), TP (trabajo práctico), FINAL (final). | EXAM | — |
| `sequenceNumber` | Sí | 1, 2, 3… dentro del tipo. | 1 | Dos filas con el mismo número. |
| `date` | Sí | Fecha. | 2021-05-12 | — |
| `score` | Sí | Nota 1 a 10. | 8 | — |

### 12. Egresados (`12_egresos.csv`, Entrega 1)

Una fila por egreso. Clave: documento + carrera.

| Columna | Obligatoria | Formato y valores | Ejemplo | Error típico |
|---|---|---|---|---|
| `documentType (Tipo de documento), dni (Número de documento)` | Sí | Dos columnas separadas que identifican al alumno. | DNI / 30123456 | — |
| `programName` | Sí | Carrera. | Tecnicatura Superior en Administración | — |
| `graduationDate` | Sí | Fecha de egreso. | 2024-12-10 | — |
| `registryNumber` | No | Número de registro del título. | REG-2024-0317 | — |
| `legacyTitleNumber` | No | Número de título del sistema anterior. | T-5521 | — |

### Diferencias entre la spec y el código

| Tema | Diferencia |
|---|---|
| DNI | La spec técnica dice 7 a 9 dígitos; el código acepta 7 u 8. |
| Tutor y contacto de emergencia | La spec los traía juntos. Se separan en nombre y apellido; el sistema guarda un solo campo de nombre y un solo número de documento del tutor sin tipo (se valida siempre como DNI). |
| Estado de la persona | La spec propone WITHDRAWN; el campo solo admite ACTIVE, INACTIVE y DELETED. La baja del alumno se guarda aparte. |
| Legajo | La spec lo lista como columna; el campo es de solo lectura en el código. |
| Ciclos | La spec no incluye las fechas de inscripción del período; el sistema las exige. Propuesta: copiar inicio y fin. |
| Fecha de la nota | La spec incluye finalDate en cursadas; la cursada no tiene un campo de fecha. |
| Domicilio | El sistema también guarda número, piso y país; la plantilla no los tiene. |

## 4. Todos los datos por alumno

**Identidad**

- Nombre (firstName): Obligatorio
- Apellido (lastName): Obligatorio; columna separada del nombre
- Tipo de documento (documentType): DNI, PASSPORT (pasaporte) u OTHER (otro); vacío = DNI
- Número de documento (dni): Obligatorio; sin puntos. DNI: 7 u 8 dígitos; pasaporte y otro: 4 a 20 letras o números
- Fecha de nacimiento: Obligatorio para alumnos (define si es menor de 18)
- Sexo y nacionalidad: Opcional

**Contacto**

- Mail: Obligatorio y único (decidido el 13-nov; en el sistema es opcional pero no repetible)
- Teléfono: Opcional
- Domicilio (calle, ciudad, provincia, código postal): Opcional; el sistema guarda un domicilio vacío si no hay

**Menores de 18**

- Tutor: nombre (guardianFirstName) y apellido (guardianLastName): Obligatorios si es menor; el sistema los guarda unidos
- Tutor: tipo (guardianDocumentType) y número (guardianDni): Obligatorios si es menor; hoy el modelo solo guarda el número y lo valida como DNI
- Tutor: parentesco, teléfono, mail: Parentesco y teléfono obligatorios si es menor; mail opcional
- Contacto de emergencia: nombre (emergencyContactFirstName) y apellido (emergencyContactLastName): Obligatorios si es menor; el sistema los guarda unidos
- Contacto de emergencia: parentesco y teléfono: Obligatorios si es menor; opcionales si es adulto

**Carrera**

- Carrera y año de ingreso: Obligatorio
- Estado: cursando, pausada, egresó o baja: Obligatorio
- Fecha de inscripción: Obligatoria
- Fecha de egreso o baja: Obligatoria si egresó o se dio de baja
- Plan de estudios: Es de la carrera, no del alumno: el sistema tiene un plan por carrera (no se verificó si maneja versiones de plan)

**Historial (segunda entrega)**

- Materias cursadas con resultado final: Obligatorio si se quiere correlativas, promedio y créditos
- Nota final (1 a 10, hasta 2 decimales) y tipo: final o promoción: Obligatoria si aprobó o desaprobó
- Fecha del resultado y número de acta: Fecha obligatoria; acta opcional
- Egreso: fecha y número de registro: Fecha obligatoria; registro opcional

## 5. Comisiones pasadas con notas e historial

**Lo que dice el código**

- La cursada (`SubjectSectionEnrollment`) apunta a una comisión (`SubjectSection`), a la inscripción a carrera y al alumno; la comisión apunta a la materia y a un `Term`. El ciclo aprobado y el esquema de evaluación son opcionales en la base.
- Créditos, promedio, correlativas y elegibilidad de egreso leen cursadas APPROVED con nota final (`ProgramProgressReader`, `PrerequisiteRequirementPolicy`) y las cruzan con el plan por la materia de la comisión.
- El cierre con acta (`CommissionClosure`) es un registro aparte; la cursada no lo necesita para contar.
- No existe mecanismo para «aprobada con nota X en fecha Y» sin comisión. Épica 14 (equivalencias) es solo un plan, sin spec ni código.
- La cursada no tiene campo de fecha de nota; la fecha vive en `GradeItem` o en `ExamBoard.examDate`.
- `ProgramEnrollment.complete()` publica un evento de egreso: el recorder debe fijar el estado directamente.

### Caminos

**A. Comisión histórica por materia y ciclo.** Cada cursada importada cuelga de una comisión cerrada, con acta si hay.

A favor:
- Todo lo que ya existe sigue funcionando sin tocarse: correlativas, créditos, promedio y egreso leen exactamente la misma tabla que usa el flujo vivo.
- La historia se ve en las mismas pantallas del alumno y del Director.

En contra:
- Aparecen comisiones «ficticias» en los listados de ciclos pasados (hay que marcarlas como históricas y cerradas).
- El sistema no guarda fecha de la nota en la cursada: hay que decidir dónde va (ver abajo).
- Hay que verificar que ningún recordatorio ni evento reaccione a las comisiones nuevas.

Esfuerzo: Medio: dos paquetes de backend ya previstos en la spec técnica (ciclos y comisiones; inscripciones y cursadas). Riesgo: Medio. Una cursada mal importada cambia correlativas y egresos de por vida; se mitiga validando antes y deshaciendo antes de cerrar.

**B. Historial importado sin comisión.** Una tabla nueva «materia aprobada con nota X en fecha Y», sin comisión ni ciclo.

A favor:
- Conceptualmente es el modelo más limpio para un dato que no tiene comisión real.
- No ensucia los listados de comisiones.

En contra:
- Hoy no existe nada parecido: hay que crear tabla, pantalla y reglas.
- Correlativas, créditos, promedio, elegibilidad de egreso y cierre de comisión leen las cursadas: hay que modificar cada lector para que sume también esta tabla (se encontraron al menos seis: progreso de carrera, evaluador de correlativas, guarda de recursado, buscador de cursadas, consulta de ciclo de vida y estado de cursada de anuncios).
- Cada cambio futuro en esas reglas tiene que acordarse de la tabla nueva.

Esfuerzo: Alto: tabla nueva, migración, cambios en varios módulos y sus tests. Riesgo: Alto. Un lector que se olvide de la tabla nueva da resultados distintos según la pantalla.

**C. Solo alumnos, carreras y plan, sin materias.** Se importa quién es el alumno, en qué carrera y si egresó. El detalle de materias queda en un PDF o archivo aparte.

A favor:
- Es lo más simple y lo que ya se puede entregar primero.
- Cero riesgo sobre correlativas y promedio: nada del pasado entra en el cálculo.

En contra:
- El alumno que sigue cursando aparece con 0 créditos y sin materias aprobadas: las correlativas fallan y no se puede inscribir a materias avanzadas.
- Para esos casos hay una excepción de correlativa por alumno y materia que carga el Director a mano (existe en el código; no se verificó el circuito de alta ni si escala a cientos de casos).
- Sin promedio ni analítico.

Esfuerzo: Bajo. Riesgo: Bajo en datos; alto en uso real si hay alumnos con materias previas.

### Consecuencias por regla

| | A | B | C |
|---|---|---|---|
| Correlativas | Se cumplen: la cursada aprobada cuenta igual que una real. | Hay que cambiar el evaluador. | No se cumplen; solo por excepción manual. |
| Créditos | Suman: se calculan desde las cursadas aprobadas. | Hay que sumar la tabla nueva. | No suman. |
| Promedio | Se calcula con las notas finales importadas. | Hay que sumar la tabla nueva. | No hay promedio. |
| Egreso | El alumno aparece elegible. Cuidado: el egreso automático no debe dispararse (la importación no lo invoca). | Hay que cambiar el chequeo de elegibilidad. | Solo se puede importar el egreso ya hecho (inscripción completada con su fecha). |
| Analítico y certificados | No verificado: el certificado de egreso toma carrera, horas y fecha; no se vio qué usa un analítico con notas. | No verificado. | Sin detalle de materias. |

### Recomendación

Camino A liviano en la segunda entrega, después de alumnos, carreras y plan: una comisión histórica por materia y ciclo (o la real, si hay número), marcada histórica y cerrada, con cursadas con condición, nota y fecha. Correlativas, créditos y promedio funcionan sin cambiar reglas. Decidir antes: dónde va la fecha de la nota final, cómo se trata el «libre» y si se conserva el legajo viejo.

### Ejemplo con dos alumnos

**Lucía Fernández.** Egresó en 2024. Cursó Introducción a la Administración (2021, promoción, 8,50) y Contabilidad I (2021, final, 7).

| Camino | Qué queda |
|---|---|
| Entrega 1 | Persona + inscripción a la carrera con estado «egresó» y fecha 10/12/2024 + egreso con registro. Aparece como egresada; sin materias. |
| A (entrega 2) | Dos comisiones cerradas (ADM1 y CON1, con acta) y dos cursadas aprobadas. Créditos 12 y promedio 7,75; correlativas de Contabilidad II cumplidas. |
| B | Dos filas en la tabla nueva de historial, sin comisión; hay que cambiar los lectores para que las sumen. |
| C | Queda egresada, sin detalle. Para un duplicado de analítico habría que ir al PDF. |

**Tomás Gómez.** Ingresó en 2022, es adulto; la tutora está cargada como dato opcional. Desaprobó Introducción a la Administración (final, 3) y sigue cursando.

| Camino | Qué queda |
|---|---|
| Entrega 1 | Persona con tutor opcional y contacto de emergencia + inscripción «cursando». Hasta la segunda entrega no se le abre inscripción a materias. |
| A (entrega 2) | Comisión histórica ADM1 2022, cursada desaprobada con nota 3 e intento 1. Puede recursar y las correlativas lo saben. |
| B | Una fila de historial desaprobada; el guard de recursado tiene que leerla. |
| C | Sin la materia desaprobada: el sistema no sabe que es su segundo intento y no hay promedio. |

## 6. Ya decidido (13-nov)

- **Se empieza con alumnos y carreras.** Es la primera entrega.
- **Notas por examen y parcial van como segunda entrega.** No bloquean la primera.
- **El mail es único y obligatorio.** Quien no tiene mail queda afuera del lote hasta conseguirlo; no se inventan mails.
- **Columnas separadas.** Nombre y apellido van en columnas distintas, y tipo y número de documento también, en todos los archivos.
- **Ensayo en staging antes de la carga real.** Con una copia de los datos, y se comparan los conteos.
- **Cierre manual con confirmación escrita.** Nada se cierra solo.
- **Deshacer es posible hasta cerrar.** Después queda como constancia de auditoría.

## 7. Preguntas abiertas

1. **¿Los tutores pueden tener pasaporte u otro documento que no sea DNI?** Recomiendo: Recomiendo no cambiar el modelo ahora: dejar el tipo del tutor en la plantilla y validarlo como DNI. Si hay tutores extranjeros, agregar una columna de tipo de documento del tutor en la base antes de programar la importación.
2. **¿Qué entra en la segunda entrega: resultado final por materia, o también parciales y exámenes?** Recomiendo: Resultado final por materia (condición, nota, fecha, acta). Los parciales casi no se consultan y multiplican el volumen entre 5 y 10 veces.
3. **¿Aprobamos el camino A para la segunda entrega?** Recomiendo: Sí, en su versión liviana (más abajo). Es el único que da correlativas, créditos y promedio sin cambiar reglas.
4. **¿El instituto tiene número de comisión por cada cursada, o solo materia y año?** Recomiendo: Si tiene comisión y acta, se importan tal cual. Si no, una comisión histórica por materia y ciclo con el rótulo «Histórica».
5. **¿Cómo se registra el «libre»?** Recomiendo: El sistema tiene «libre» como resultado de cierre de comisión pero no como estado de cursada. Recomiendo tratarlo como desaprobada con una observación, o dejarlo fuera. Hay que confirmar.
6. **¿Hace falta conservar el legajo viejo?** Recomiendo: Hoy el sistema numera el legajo solo y no deja escribirlo. Recomiendo aceptar el legajo nuevo, y si hace falta el anterior, sumar un campo aparte. Hay que decidir.
7. **¿Dónde guardamos la fecha de cada nota final?** Recomiendo: La cursada no tiene fecha de nota. Recomiendo guardarla como nota de tipo final con su fecha. Alternativa: una mesa de examen histórica. Hay que decidirlo antes de programar.
8. **¿Los alumnos activos de la primera entrega pueden inscribirse a materias antes de la segunda?** Recomiendo: Recomiendo que no: sin historial las correlativas fallarían. Se abre la inscripción a materias cuando entre el historial.
9. **¿Importamos egresados sin sus materias?** Recomiendo: Sí, con fecha y número de registro. Quedan como egresados pero sin detalle de materias ni analítico hasta la segunda entrega.
10. **¿Hay electivas o grupos de electivas en los planes?** Recomiendo: La plantilla de plan no trae el grupo de electivas. Si existen, hay que sumar una columna.
11. **¿Cuántos años hacia atrás cargamos?** Recomiendo: Lo mínimo que se necesite para que las correlativas y los egresos vivos funcionen; el resto puede quedar en papel. Depende de cuántos alumnos siguen cursando.
12. **¿Quién acompaña la carga y cuándo es el ensayo?** Recomiendo: Hacer el ensayo en staging con una copia de los datos antes de la carga real, con el Director presente.

## No verificado

- Si el nombre de carrera es único en la base de datos: la entidad no lo declara único y la spec lo usa como clave.
- Si una comisión necesita esquema de evaluación para mostrarse bien: es opcional en la base, pero no se probó qué pantallas fallan sin él.
- Cómo guarda la nota una materia aprobado/desaprobado (PASS_FAIL): el sistema usa nota 1 a 10 en la cursada.
- Qué lee exactamente un analítico con notas, y si existe tal pantalla.
- Cómo se carga hoy una excepción de correlativa (solo se vio que el tipo existe y que el evaluador la respeta).
- Si otras reglas de base de datos posteriores a las migraciones revisadas exigen más campos obligatorios.
- Que ningún listener reaccione a persistir cursadas o comisiones directamente; la spec técnica ya lo marca como pendiente.
- La Épica 14 (equivalencias): hoy es solo un plan sin especificación ni código; no hay ningún mecanismo implementado.
