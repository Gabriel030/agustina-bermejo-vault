---
proyecto: agustina-bermejo-app
tipo: spec funcional
estado: decidida por Gabriel el 16-nov-2026; lista para implementar
fecha: 2026-11-14
---

# Asistencia por token / QR — spec funcional

Spec técnica: [[Asistencia por token o QR - técnica]].

## 1. Qué resuelve y para quién

Hoy el docente toma asistencia **lista por lista**: abre su comisión, ve el roster y marca Presente / Tarde / Ausente a cada alumno. Con comisiones numerosas eso consume minutos de clase y es propenso a error.

Con esta feature el docente **abre la toma de asistencia** y la app muestra en pantalla (proyector o celular) un **código QR que cambia cada pocos segundos**, más un **código numérico de 6 dígitos** de respaldo. Cada alumno, desde su celular y ya logueado en la app, **escanea el QR o escribe el código** y queda registrado como presente (o tarde, si llegó pasado el límite). El docente ve en vivo quiénes ya se registraron, corrige lo que haga falta y cierra la toma; los que no se registraron quedan ausentes, como hoy.

Para quién: **Docente** (abre, supervisa, corrige, cierra) y **Alumno** (se registra). El Preceptor/Administrativo/Director no cambian su trabajo: ven el mismo historial, los mismos reportes y el mismo circuito de justificaciones y de pedidos de modificación.

Es una **forma alternativa de cargar la misma asistencia**, no un sistema aparte. La toma manual sigue existiendo y es siempre el plan B.

## 2. Qué existe hoy (verificado en `origin/develop` @ 536254ea0; detalle en la técnica)

- Pantalla `DocenteTomarAsistencia` (roster, estados Presente/Tarde/Ausente, cancelar clase, historial, pedidos de modificación).
- Estados de asistencia: `PRESENT`, `ABSENT`, `LATE`, `JUSTIFICATION_PENDING`, `JUSTIFIED`. **`JUSTIFIED` y `LATE`/`PRESENT` cuentan como presencia; `ABSENT` y `JUSTIFICATION_PENDING` como falta.**
- `ClassSession` por comisión y fecha con estados `SCHEDULED`, `HELD`, `CANCELED`. Cargar asistencia la pasa a `HELD`; si está `CANCELED`, no se puede cargar asistencia; en feriado tampoco.
- Una asistencia no se puede pisar con otro estado, salvo **corrección el mismo día por el mismo docente que la registró** (queda en `attendance_correction`); después, por pedido de modificación que decide Preceptor/Administrativo.
- No hay cámara, QR, geolocalización ni identificación de dispositivo en el producto, y el header de seguridad del backend hoy **prohíbe** cámara y geolocalización (ver técnica).

## 3. Experiencia

### 3.1 Docente
1. En "Tomar asistencia" elige la comisión y toca **"Abrir toma por QR"**. Elige opciones simples (con valores por defecto): hasta cuántos minutos se considera "presente" y desde cuándo "tarde" (por defecto: presente los primeros 15 minutos, tarde hasta los 30, y cierra solo a los 30) y si quiere **verificar ubicación** (apagado / aviso / obligatorio; Q4).
2. Aparece la **vista de proyección**: QR grande, código numérico grande debajo, anillo con cuenta regresiva hasta el próximo cambio, contador "23 de 30 presentes" y la lista que se llena en vivo (nombre, hora, etiqueta "tarde" o "revisar").
3. Puede **marcar a mano** a cualquiera (abre el roster actual), **corregir** un registro por QR (por ejemplo "esa persona no está") y **cerrar la toma**. Al cerrar elige si los no registrados quedan ausentes (por defecto sí). La clase pasa a `HELD`.
4. Si se corta internet en su dispositivo, la pantalla avisa "Sin conexión: el código dejó de ser válido" y ofrece pasar a toma manual.

### 3.2 Alumno
1. Desde el inicio toca **"Registrar asistencia"** (o abre el QR con la cámara del celular, que lo lleva a la app).
2. La app explica en una línea para qué usa la cámara y la ubicación (si el docente la pidió) y pide el permiso.
3. Escanea el QR. Ve **"Presente en Álgebra I — 19:07"** o **"Tarde"**. Si algo falla, ve un mensaje claro (código vencido, clase cerrada, no estás inscripto en esta comisión, ya figurabas registrado).
4. Si la cámara no funciona o no hay permiso: **"Ingresar código"** de 6 dígitos.
5. Sin conexión: la app dice que necesita internet para registrar la asistencia y que, si no tiene, el docente puede marcarlo a mano. **No se guarda el registro para enviarlo después**: sería un registro fuera de la ventana de tiempo.

## 4. Reglas de negocio

1. **Quién puede abrir**: solo el docente asignado a la comisión (mismo control que hoy para cargar asistencia). **Quién puede registrarse**: solo un alumno con inscripción activa en esa comisión (ENROLLED / IN_PROGRESS / REGULAR, mismo criterio que el roster), logueado.
2. **Cuándo**: solo el día de la clase (fecha de hoy), nunca en feriado ni con la clase cancelada. Al cancelar una clase, una toma abierta se cierra.
3. **Ventana**: la toma tiene una duración máxima (por defecto 30 min). Antes del límite "presente", se registra `PRESENT`; después, `LATE`. Pasada la duración, cierra sola y no admite más registros.
4. **Un registro por alumno por clase**. Repetir el escaneo no duplica ni cambia nada ("ya estabas registrado").
5. **Respeto de lo ya cargado**: si el docente ya marcó a ese alumno (cualquier estado), el escaneo no lo pisa y le dice "tu asistencia ya figura cargada". Si figura `JUSTIFIED` o `JUSTIFICATION_PENDING`, tampoco se toca.
6. **El código no sirve reenviado**: cambia cada 15 segundos y vale solo el actual y el anterior (≤ 30 s). Una foto del QR enviada por chat llega vencida.
7. **Antifraude por capas** (ninguna es perfecta; ver 7): (a) hay que estar logueado, inscripto y con la toma abierta; (b) límite de intentos por alumno; (c) **un mismo dispositivo no puede registrar a dos alumnos distintos en la misma clase**; (d) **verificación de ubicación opcional** según lo que elija el docente; (e) todo lo marcado como dudoso queda **visible para el docente** (etiqueta "revisar") y, si corresponde, para quien audite.
8. **El docente manda**: puede corregir cualquier registro por QR con las mismas reglas de hoy (el mismo día, él mismo, queda auditado en `attendance_correction`); pasado el día, pedido de modificación a Preceptor/Administrativo, igual que hoy.
9. **Compatibilidad con regularidad y reportes**: el QR genera exactamente los mismos estados (`PRESENT`/`LATE`) que la carga manual, por lo que historial, reporte de faltas, riesgo de libre por inasistencias y condición de alumno regular no cambian de lógica.
10. **Privacidad**: no se guarda la ubicación exacta del alumno, solo el resultado (dentro / fuera / sin datos) y la distancia aproximada; no se guardan fotos ni video (la cámara solo lee el QR en el dispositivo). El "identificador de dispositivo" es un valor aleatorio generado por la app, no el IMEI ni nada del teléfono.
11. **Inclusión**: ningún alumno queda sin poder registrarse por no tener smartphone, cámara o permiso de ubicación: el docente puede marcar a mano. Negar la ubicación en modo "aviso" nunca impide el registro.
12. **No reemplaza el circuito de justificaciones** ni cambia quién decide.

## 5. Flujos

**F1 — Clase normal.** Docente abre la toma → proyecta → 28 de 30 alumnos escanean en 3 min → el docente marca a mano a los 2 restantes que no tenían celular → cierra → clase `HELD`, asistencia cargada.

**F2 — Alumno tarde.** Un alumno llega a los 20 min (límite presente 15) → escanea → queda `LATE`.

**F3 — Foto reenviada.** Un alumno ausente recibe la foto del QR por chat 2 minutos después → la intenta usar → "código vencido" → no se registra.

**F4 — Mismo teléfono, dos alumnos.** Un alumno intenta registrar a un compañero con su propio teléfono entrando a la otra cuenta → el sistema rechaza al segundo ("este dispositivo ya registró a otro alumno en esta clase") y avisa al docente con la etiqueta "revisar" en el primero.

**F5 — Compañero en el pasillo.** Alumno fuera del aula recibe una foto en vivo (dentro de los 15 s) → con ubicación en modo "aviso" queda registrado con etiqueta "fuera de zona" → el docente lo ve y lo corrige.

**F6 — Docente corrige.** El docente cambia de `PRESENT` a `ABSENT` a quien nunca estuvo → queda en `attendance_correction`.

**F7 — Clase cancelada con toma abierta.** El docente cancela la clase → la toma se cierra y los registros ya hechos se conservan hasta que el docente decida (Q8).

## 6. Criterios de aceptación (Dado / Cuando / Entonces)

1. Dado un docente de la comisión y un día lectivo, cuando abre la toma por QR, entonces ve un QR y un código de 6 dígitos que se renuevan cada 15 s, y la clase no queda `HELD` hasta que se cierre o se registre la primera asistencia.
2. Dado un alumno inscripto, cuando escanea el QR vigente dentro del tiempo "presente", entonces se crea su asistencia `PRESENT` y el docente lo ve en la lista en menos de 10 s.
3. Dado el mismo alumno, cuando escanea pasado el límite "presente" y antes del cierre, entonces queda `LATE`.
4. Dado un QR de hace más de 30 s, cuando un alumno lo intenta, entonces recibe "código vencido" y no se crea asistencia.
5. Dado un alumno no inscripto en la comisión, cuando escanea un QR válido, entonces recibe "no estás inscripto en esta comisión" y no se crea nada.
6. Dado un alumno ya registrado, cuando vuelve a escanear, entonces recibe "ya estabas registrado" y su asistencia no cambia.
7. Dado un alumno al que el docente ya marcó `ABSENT`, cuando escanea, entonces no se pisa y ve "tu asistencia ya figura cargada; consultá con tu docente".
8. Dado un alumno con asistencia `JUSTIFIED` o `JUSTIFICATION_PENDING` ese día, cuando escanea, entonces no se modifica.
9. Dado un mismo dispositivo que ya registró al alumno A, cuando el alumno B intenta registrarse desde él en la misma clase, entonces el sistema rechaza con el mensaje correspondiente y marca "revisar" en el registro de A.
10. Dada una toma con ubicación "obligatoria", cuando el alumno está a más de 150 m del centro (o con precisión peor que el radio, o sin permiso), entonces no se registra y se le indica que pida al docente que lo marque. Con ubicación "aviso", se registra con etiqueta "revisar".
11. Dada una clase `CANCELED` o un feriado, cuando el docente intenta abrir la toma, entonces recibe el mismo error que hoy al cargar asistencia.
12. Dada una toma abierta, cuando pasan 30 min, entonces se cierra sola y no admite más registros; el docente aún puede cerrarla formalmente para marcar ausentes.
13. Dado un docente que cierra con "marcar ausentes", entonces los alumnos activos sin registro quedan `ABSENT` y se publica el mismo evento de cambio que la carga manual (el riesgo y la regularidad se recalculan).
14. Dado un registro por QR, cuando el docente lo corrige el mismo día, entonces se conserva la corrección en `attendance_correction`; al día siguiente solo puede pedir la modificación.
15. Dado un alumno que supera 10 intentos fallidos en 1 minuto, entonces recibe "demasiados intentos, esperá un momento" y el intento no se procesa.
16. Dado un Preceptor, Administrativo o Director, cuando intenta abrir o cerrar una toma, entonces recibe 403. Dado un Docente de otra comisión, 403 también.
17. Dado un docente sin conexión, cuando se cae internet, entonces ve el aviso de código vencido y puede pasar a toma manual sin perder lo ya registrado.
18. Visual: vista del docente y vista del alumno cumplen los componentes de la técnica, en claro/oscuro y ancho móvil; el QR es legible a 5 m proyectado (verificado a mano).

## 7. Límites honestos del antifraude

Un código rotativo evita el reenvío diferido (foto por chat) pero **no puede impedir** que alguien dentro del aula le reenvíe el código **en vivo, en menos de 15 segundos**, a un compañero que no está. La ubicación lo reduce pero no lo elimina (el GPS puede imitarse y en interiores es impreciso). Por eso el diseño combina capas, deja todo lo dudoso visible al docente y mantiene la corrección manual. Fuentes de otros sistemas coinciden en que la ubicación es un disuasivo y no una prueba (ver técnica, sección de investigación).

## 8. Fuera de alcance

- Reconocimiento facial, biometría, NFC, Bluetooth/beacons, WebAuthn.
- Asistencia de clases a distancia/virtuales (el QR presupone presencia física).
- Registro offline diferido (ver 3.2.5).
- Cambiar quién justifica o cómo se justifica; cambiar la regla de regularidad.
- Lista de espera, tablero de preceptor, reportes nuevos.
- Notificar al alumno por push (apagado en el proyecto).

## 9. Proceso obligatorio antes de codificar

1. `ux-advisor` revisa el flujo del docente y del alumno antes de mostrar nada.
2. Mockups como Artifact (skill `vidrio-liquido-mockup`, Dirección B) de: vista de proyección, selector de opciones, escaneo del alumno, resultados y errores; aprobación explícita de Gabriel.
3. Solo después se codifica.

## 10. Preguntas abiertas (con recomendación)

| # | Pregunta | Recomendación |
|---|---|---|
| Q1 | ¿El QR es **único para toda la clase** que el docente proyecta (modelo recomendado) o **uno por alumno** que el alumno muestra y el docente escanea (modelo de la UBA, más simple y casi sin fraude pero obliga al docente a escanear de a uno)? | QR único rotativo para toda la clase: es lo que pidió Gabriel (el docente no toma lista por lista). Un token estrictamente "de un solo uso" aplica por **alumno y por clase**, no al código en pantalla (muchos alumnos tienen que poder usar el mismo código). |
| Q2 | ¿Se acepta el límite de seguridad de la sección 7 (el reenvío en vivo no se puede impedir al 100%)? | Sí, con ubicación en modo "aviso" por defecto y corrección manual. |
| Q3 | Tiempos por defecto: presente 15 min, tarde hasta 30, cierre automático a los 30, rotación de 15 s. | Confirmar con docentes reales; son configurables por constante, no por pantalla, en esta fase. |
| Q4 | ¿La ubicación se ofrece al docente (apagado / aviso / obligatorio) o se deja fija? Pide un permiso sensible y toca datos personales. | Ofrecerla, con **apagado por defecto** en el primer despliegue y "aviso" como segundo paso tras un piloto. En "obligatorio" solo si el instituto lo pide. |
| Q5 | ¿Un dispositivo por alumno a rajatabla (bloquear cambios de teléfono) o solo "un teléfono no puede registrar a dos alumnos en la misma clase"? | La segunda: no bloquea a quien cambió de celular y detecta el fraude típico. El "dispositivo nuevo" se marca como dato, no como bloqueo. |
| Q6 | ¿La asistencia por QR aplica a **todas** las comisiones (materias y cursos) o hay comisiones con modalidad a distancia donde no corresponde? | Aplicar a ambas y mostrar el botón solo en comisiones presenciales/mixtas (confirmar cómo se modela la modalidad por comisión; no se verificó en esta spec). |
| Q7 | Al cerrar la toma, ¿los no registrados quedan `ABSENT` automáticamente o el docente los marca? | Automático con confirmación en pantalla ("2 alumnos sin registrar quedarán ausentes"). |
| Q8 | Si se cancela la clase con una toma abierta y ya hay registros, ¿se borran? | Se conservan hasta que el docente decida; no se borra nada automáticamente. |
| Q9 | ¿Se aprueba sumar dos librerías de frontend (generar QR y leer QR) por haber caso de uso real? | Sí, a verificar versión y licencia; ver técnica. |
| Q10 | Piloto: ¿arrancar con 1-2 docentes y un solo instituto antes de habilitar a todos? | Sí, detrás de un switch por instituto, igual que los módulos add-on. |

## 11. Decisiones de Gabriel (16-nov-2026)

Todas las recomendaciones de la sección 10 quedan aprobadas:
- Q1: QR único rotativo para toda la clase; el token de un solo uso aplica por alumno y por clase. Q2: se acepta el límite de seguridad del reenvío en vivo.
- Q3: presente 15 min, tarde hasta 30, cierre automático a los 30, rotación de 15 s, por constante.
- Q4: ubicación apagada por defecto, con aviso como segundo paso tras el piloto. Q5: un teléfono no puede registrar a dos alumnos en la misma clase; el dispositivo nuevo es un dato, no un bloqueo.
- Q6: aplica a materias y cursos, con el botón solo en comisiones presenciales o mixtas (falta verificar cómo se modela la modalidad). Q7: no registrados quedan ausentes con confirmación en pantalla. Q8: si se cancela la clase, los registros se conservan hasta que decida el docente.
- Q9: se suman dos librerías de front (generar y leer QR), verificando versión y licencia. Q10: piloto con 1 o 2 docentes en un instituto, detrás de un switch por instituto.
