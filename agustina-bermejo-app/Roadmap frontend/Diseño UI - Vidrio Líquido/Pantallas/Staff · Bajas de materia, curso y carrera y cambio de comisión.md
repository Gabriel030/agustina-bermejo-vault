---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Legajo del alumno · Académico
rol: Preceptor, Administrativo, Director
archivo original: StaffBajasYCambioDeComision.html
artifact: https://claude.ai/artifact/CfadtB8KcV8mZs5eDytJg9
diseño: Dirección B
estado: mockup aprobado (14-nov)
---

# Staff · Bajas de materia, curso y carrera y cambio de comisión

Épica 29 (hueco de los primeros días). Hoy el legajo solo da de baja al alumno completo (`useAccionesLegajo.js`). Se agregan bajas y cambio de comisión por fila, dibujadas sobre la pantalla real `AcademicoTab.jsx`. Ubicación: se queda en esta carpeta porque los demás mockups de dirección B también viven acá.

## Decisiones de Gabriel (13-nov) que entran en el alcance
- El servidor guarda motivo obligatorio con auditoría en baja de materia, de módulo, de curso, de carrera y en cambio de comisión.
- Aviso al alumno y al docente en baja de materia y cambio de comisión.
- Superposición horaria como regla dura del servidor, con el nombre de la materia que choca.
- El Director también da de baja materias y módulos y cambia comisión. El Preceptor no da de baja carreras ni cursos.

## Diseño
- Misma tabla del AcademicoTab (Materia con «Com. X», Año y Estado con filtro, Intento, Nota final, Asist., fila expandible, móvil como tabla con scroll) más UNA columna angosta de acciones con kebab, que no se dibuja si ninguna fila tiene acciones.
- Fila de materia: «Cambiar de comisión» y «Dar de baja de la materia». Encabezado de carrera: «Dar de baja de la carrera». Vista de curso: kebab de encabezado «Dar de baja del curso» y baja por módulo.
- Rol: sin permiso, la acción no se muestra. Con una regla que la bloquea (lista de espera, sin otra comisión), queda deshabilitada con el motivo escrito.
- Diálogos de baja: efectos sin números inventados, dos variantes (cursando y lista de espera), motivo obligatorio con contador y mínimo iguales en los tres. Confirmación escrita solo en la baja de carrera y de curso, comparando sin mayúsculas ni acentos.
- Cambio de comisión: panel lateral (abajo en móvil) en 2 pasos con Stepper y tabla Hoy / Nuevo / Diferencia; radiogroup accesible; las comisiones no disponibles van agrupadas en «Ver N comisiones no disponibles».
- Errores: dentro del diálogo los que se corrigen ahí (comisión llena, fecha fuera de rango, superposición con la materia X, motivo corto); toast, cierre y recarga del legajo los de estado viejo (ya dada de baja, comisión ya no abierta). El 403 no aparece.
- Después de la baja: pill «Dada de baja», foco a la celda Estado con aria-live, selector de inscripción actualizado.
- La baja del alumno completo queda en Datos personales, bloque Acciones, con el rótulo «Dar de baja al alumno del instituto».

## Componentes a usar
DataTable del AcademicoTab (con columna de acciones), DropdownMenu (patrón `PaymentActionsMenu`), ConfirmActionDialog y ModalMotivo, Sheet (patrón `GradeCorrectionSheet`), Stepper, ChangesTable / AmountDiffTable, StatusPill, StatCard, Input y Textarea. Componente nuevo: selector de comisión destino (radiogroup con cupo, horario y no disponibles). Dato nuevo del servidor: lista de módulos del curso (CourseRecord solo trae pendientes).

## Verificado en el backend
- Rango de la fecha de baja: del primer día del mes anterior a hoy, no futura, no anterior a la inscripción (`WithdrawalDateWithinAllowedRangePolicy`, decisión D-249).
- Resumen de deuda tras la baja: D-338 es mensual durante 6 meses (configurable en D-351); el «a los 3 meses» del borrador anterior era inventado y se sacó.
- El promotor de lista de espera (`SectionWaitlistPromoter`) no publica avisos: la persona promovida no se entera. Queda como pregunta abierta.

## Revisión ux-advisor
- 1.ª revisión (mockup viejo): NO LISTO con 5 bloqueantes, todos corregidos en esta versión.
- 2.ª revisión (esta versión): LISTO CON AJUSTES, sin bloqueantes. Incorporado: botón de cerrar en el panel, fila «Asistencia y notas» en Hoy/Nuevo, min y max en la fecha, columna de acciones calculada sobre filas filtradas, botón «Elegir otra comisión» en el error de cupo, docentes titular y adjunto en el diff, nota de lista de módulos nueva movida a la documentación.
- Pendiente de decidir: superposición en el paso 1 (opción A: el servidor devuelve el choque junto con cada comisión; opción B: validar al elegir), contrato de DataTable (kebab dentro de la celda del expander o columna propia), estado de carga en los botones de confirmar (se resuelve al implementar), mínimo del motivo (hoy 5 caracteres, sugerido 15).
