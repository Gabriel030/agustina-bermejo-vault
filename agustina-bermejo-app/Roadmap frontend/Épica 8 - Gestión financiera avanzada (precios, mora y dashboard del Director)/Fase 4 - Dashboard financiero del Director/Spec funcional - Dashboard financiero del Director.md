---
proyecto: agustina-bermejo-app
tipo: spec funcional
estado: absorbida por Fase V2-19 (2026-10-10)
---

# Spec funcional — Dashboard financiero del Director

> [!warning] ABSORBIDA (2026-10-10) por [[Fase V2-19 - Tablero mensual de facturación]] (D-358)
> El dashboard financiero del director se une al tablero mensual de facturación, que evoluciona la página "Financiero" y la abre también al administrativo con montos (D-355). Dónde quedó cada pieza: KPIs y selector de alcance → `StatCard` y filtros por carrera/curso de V2-19d2; lista de riesgo de mora → "Para contactar" de [[Fase V2-18 - Avisos de cobranza]] (V2-18f/18g2, D-339); legajo financiero → V2-15; becas y descuentos individuales → V2-07; "Crear campaña" → [[Épica 12 - Campañas de cobranza]], con "Para contactar" como primer segmento. Esta spec queda como historia: **no implementar**.


Ver también: [[Spec técnica - Dashboard financiero del Director]]. Depende de
[[Spec funcional - Backend, modelo de precios, mora y becas]] (Fase 1) y de
[[Spec funcional - Autoservicio de pagos del Alumno y revisión de comprobantes]]
(Fase 3) — sin `FeeSchedule`/`LateFeePolicy`/`Discount` ya existentes, esta
pantalla no tiene contra qué operar, y sin el flujo de comprobantes de la Fase 3
no hay datos reales de morosidad/pagos que mostrar.

**Preguntas de negocio resueltas (2026-09-10)**:
- Desglose: selector de scope con 4 vistas (Institución / Carreras / Cursos / individual).
- Informe de morosos: no es un export — el Director crea una **Campaña** con objetivo, personas asignadas y lista de alumnos. La ejecución de la campaña y su tracking son [[Épica 12 - Campañas de cobranza]]; esta pantalla solo la dispara.
- Mockup: necesario antes de la spec técnica de frontend (decisión explícita 2026-09-10).

**Bloqueante actual**: se necesita un mockup en [[Diseño UI - Vidrio Líquido]] para el dashboard antes de poder completar la spec técnica de frontend.

---

## Qué resuelve y para quién

El Director hoy no tiene ninguna vista consolidada de la situación financiera —
para saber quién debe, cuánto o hace cuánto, tendría que pedirle a Administración
que revise alumno por alumno. Esta fase le da al Director un dashboard financiero
con **selector de scope**: puede ver los números de la institución entera, o
bajar al nivel de una carrera o curso específico para medir cada negocio por
separado. Desde ahí puede actuar: aplicar descuentos/becas individuales, o
convertir una lista de morosos en una **Campaña** que delega a Administración
la ejecución (contacto, retención, crossselling) — el seguimiento de esa campaña
es [[Épica 12 - Campañas de cobranza]].

Es la pantalla financiera nueva del Director — no reemplaza
[[Spec - Director, aprobaciones]] (egresos/excepciones, dominio distinto).

---

## Flujos de usuario

### Ver el estado financiero por scope

1. El Director entra al dashboard financiero. Ve una barra de scope con cuatro
   opciones:
   - **Institución** — suma de todas las carreras y cursos activos.
   - **Carreras** — todas las carreras juntas, desglosadas entre sí.
   - **Cursos** — todos los cursos juntos, desglosados entre sí.
   - **[Carrera o curso específico]** — una unidad de negocio individual,
     elegida desde un selector/search dentro de la barra.
2. Para el scope activo, ve tres KPIs principales:
   - Alumnos al día (cantidad).
   - Alumnos en mora (cantidad).
   - Monto total adeudado.
3. Debajo, la lista de alumnos del scope con filtro por estado (al día / en mora /
   riesgo de corte) y ordenamiento por antigüedad de mora o monto adeudado.
4. Cambiar el scope actualiza los KPIs y la lista — sin recargar la página.

### Buscar el historial de pagos de un alumno

1. El Director busca un alumno (por nombre, DNI, o legajo) dentro del scope activo.
2. Abre el legajo financiero de ese alumno: facturas emitidas, pagos registrados
   (monto, fecha, método, quién lo cargó), estado actual y antigüedad de mora si
   aplica.

### Ver la lista de riesgo de mora

Cuando una factura alcanza el umbral `diasParaRiesgoDeCorte` de `LateFeePolicy`
sin pago registrado, el sistema agrega automáticamente al alumno a la **lista de
riesgo de mora**, visible tanto para el Director como para Administración.
El mecanismo es un evento de dominio in-process (`ApplicationEventPublisher` /
`@EventListener`) — no dispara notificación push ni email todavía; la lista se
consulta al entrar, no llega como alerta activa.

### Crear una campaña desde los morosos

1. El Director filtra la lista de morosos (por scope, antigüedad, monto o
   combinación).
2. Selecciona un subconjunto de alumnos (o todos los del filtro activo).
3. Hace clic en **"Crear campaña"** — se abre un formulario con:
   - Nombre de la campaña.
   - **Objetivo**: Contacto / Retención / Crossselling / Marketing — enum
     extensible, sin texto libre para que sea filtrable y analizable.
   - **Administrativos asignados** (uno o más) — son quienes ejecutarán el plan.
   - Plazo de ejecución (fecha límite).
   - Nota / instrucciones para los asignados (texto libre, opcional).
4. Al confirmar, se crea la campaña con los alumnos seleccionados como targets y
   aparece en la **bandeja de Campañas del Administrativo asignado**
   (ver [[Épica 12 - Campañas de cobranza]]).
5. El Director puede ver el estado de sus campañas creadas (pendiente, en
   ejecución, cerrada) y sus resultados una vez finalizadas — esa vista de
   resultados es también parte de [[Épica 12]].

### Aplicar un descuento o beca a un alumno individual

Desde el legajo financiero de un alumno dentro del dashboard: formulario de
descuento (tipo, valor, vigencia, motivo). El backend ya tiene el flujo definido
en [[Spec funcional - Backend, modelo de precios, mora y becas]].

### Aplicar una promoción segmentada

Desde el scope activo: definir criterio de segmentación, tipo y valor de la
promoción, vigencia. El backend ya tiene el flujo definido en la misma spec de
Fase 1.

---

## Reglas de negocio

- **El selector de scope es el eje central del dashboard** — todos los KPIs, la
  lista de alumnos y las acciones disponibles operan sobre el scope activo.
  Scope "Institución" = todas las carreras + todos los cursos. Scope "Carreras"
  = solo carreras, desglosadas. Scope "Cursos" = solo cursos, desglosados.
  Scope individual = una carrera o un curso específico.
- **Los KPIs se calculan en tiempo real sobre el scope activo**, no son valores
  pre-calculados cacheados (a evaluar caché si el volumen lo justifica — fuera
  de alcance de esta spec decidirlo).
- **El dashboard es de solo consulta salvo las acciones explícitas** (descuento/
  beca/promoción, crear campaña) — no registra pagos ni emite facturas (eso
  sigue siendo de Administración).
- **La antigüedad de mora se calcula sobre la factura vencida más antigua sin
  pagar de ese alumno** — no sobre un promedio ni sobre la última factura.
- **La campaña es una fotografía del momento en que se crea** — si un alumno paga
  después de ser incluido, sigue en la campaña como caso resuelto (registrado
  en [[Épica 12]]), no desaparece de la lista.
- **Administración solo ejecuta campañas ya creadas por el Director** — no puede
  crear campañas ni modificar sus objetivos; puede asignarse como ejecutor y
  registrar acciones sobre cada alumno target.

---

## Criterios de aceptación

- Dado que el Director entra al dashboard en scope Institución, entonces ve los
  KPIs totales (al día, en mora, monto adeudado) sin filtrar nada primero.
- Dado que el Director cambia el scope a una carrera específica, entonces todos
  los KPIs y la lista de alumnos se actualizan para reflejar solo esa carrera.
- Dado que el Director filtra por "en mora" y selecciona un subconjunto de
  alumnos, cuando hace clic en "Crear campaña" y completa el formulario,
  entonces la campaña queda registrada con ID propio y aparece en la bandeja del
  Administrativo asignado.
- Dado que un alumno tiene la factura vencida más antigua con `dueDate` de hace
  45 días, cuando el Director consulta su legajo en el dashboard, entonces ve
  "45 días en mora".
- Dado que el Director aplica un descuento a un alumno desde esta pantalla,
  cuando se genera la próxima factura de ese alumno, entonces refleja el
  descuento.

---

## Fuera de alcance

- **Ejecución y tracking de campañas** — la creación de la campaña es de esta
  pantalla; todo lo que pasa después (bandeja del Administrativo, registro de
  acciones, análisis de resultados) es [[Épica 12 - Campañas de cobranza]].
- **Canales de contacto** (email, WhatsApp, push, llamado) — definidos en
  Épica 12, no en este dashboard.
- **Análisis de resultados** (¿cuántos pagaron? ¿cuántos compraron algo
  adicional?) — también Épica 12.
- **Contacto directo desde el dashboard** — el Director crea la campaña, la
  ejecuta Administración.
- Cualquier acción de pago online — mismo alcance que Fase 1.
- Reportes institucionales más allá de lo financiero.

---

## Preguntas abiertas

~~¿El dashboard desglosa por carrera/curso o es un número institucional?~~ **Resuelto (2026-09-10)**: selector de scope con 4 vistas (Institución / Carreras / Cursos / individual).

~~¿El informe de morosos es export o vista compartida?~~ **Resuelto (2026-09-10)**: no es export, es la creación de una Campaña — entidad con ID, objetivo, asignados y lista de targets. Ejecución y tracking en [[Épica 12 - Campañas de cobranza]].

~~¿Necesita mockup antes de la spec técnica?~~ **Resuelto (2026-09-10)**: sí. La spec técnica de frontend queda bloqueada hasta que exista el mockup en [[Diseño UI - Vidrio Líquido]].

~~¿Administración recibe notificación cuando el Director genera un informe?~~ **Resuelto (2026-08-28)**: la notificación es sobre la lista de riesgo de mora automática (evento in-process), no sobre la campaña manual. La campaña aparece directamente en la bandeja del Administrativo asignado.
