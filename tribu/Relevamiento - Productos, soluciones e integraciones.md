---
proyecto: tribu
tipo: relevamiento
estado: vigente (27-nov-2026)
---

# Relevamiento — Productos, soluciones e integraciones de la referencia

Índice: [[Indice]] · Plan: [[Plan de implementación - Tribu MVP]]

Fuentes:
- sitemap oficial es-ES, páginas públicas, changelog oficial (Canny) y centro de ayuda;
- Menti Form y Menti Pulse recorridos dentro de la app con la cuenta de Gabriel (detalle en `docs/research/mentimeter/notes.md`).

Las URLs del menú se infirieron del sitemap. Todo es **dato observado**, salvo la sección "Recomendaciones".

## 1. Los tres productos

| | Live | Form | Pulse |
|---|---|---|---|
| Momento | Sincrónico, en la sala o videollamada | Asíncrono, una vez (antes o después de una sesión) | Recurrente, en el tiempo |
| Qué es | Presentación con 13 tipos interactivos, quiz, Q&A y modo encuesta | Encuesta con páginas, **lógica condicional** ("según esta respuesta, mostrar estos bloques"), obligatorias, bloques Fields, texto, imagen y video | 1 o 2 preguntas de escala 1–5 que se repiten con **tendencia del promedio** |
| Identidad | Anónimo o identificado | Siempre anónimo | Siempre anónimo |
| Distribución | Código, QR, link, Teams, Zoom, PowerPoint, LMS | Link (`form.menti.com/s/{key}`), QR; formulario abierto o cerrado | Link, email, QR, Teams, Slack, Moodle, Canvas, CSV de emails |
| Resultados | En vivo; historial por sesión; Excel y PDF | Insights: tasa de finalización (abiertos → enviados), tiempos de finalización, por pregunta y por participante; Excel | Tendencias; PDF y Excel |
| Propio | — | "Respuestas públicas" (se revelan después de responder), varias respuestas por dispositivo, reiniciar resultados manteniendo el link | Programación: se repite semanal, quincenal o mensual; día; hora; comienza al publicar; termina nunca o en una fecha; **plazo de votación** (1 día); banco de preguntas por público (equipo, clase, proyecto) y objetivo |

**Cómo se integran:**
- Una sola cuenta, un panel y un workspace; el mismo editor y el mismo asistente de IA.
- Desde el 23-sep-2026, los tres vienen **incluidos en el plan**, sin complementos.
- **Un Form se puede insertar como slide dentro de un Live** (desde el 11-nov), para el flujo "antes → durante la reunión".
- El modo encuesta de Live sigue existiendo como versión simple de Form.
- Los resultados de los tres usan la **misma app de insights**.

## 2. Soluciones (páginas por caso de uso)

**Empresas:**
- Formación de empleados (LMS, Kirkpatrick).
- L&D (medición de impacto).
- Reuniones de equipo (agenda con IA; Zoom, Teams, Meet).
- Talleres (temporizador; en Free no se descargan resultados).
- Asambleas (pase por evento de 30 días).
- Brainstorming (nube, abiertas con voto, agrupación con IA).
- Retros (Start-Stop-Continue, Mad-Sad-Glad, Sailboat, 4Ls, 5 Whys).
- Eventos y conferencias (Q&A moderado, leaderboard, precio por conferencia).
- Trabajo híbrido.
- Comunicación de liderazgo.
- Presentaciones en escenario.
- Cohesión de equipos.
- Check-ins de salud (es Pulse).
- Aportes antes de la reunión (es Form → Live).

**Educación:**
- Clases y lecciones en el aula (filtro de groserías).
- Evaluaciones (quiz con temporizador, puntaje y leaderboard).
- Seminarios (debate, Q&A con voto).
- Aprendizaje híbrido.
- Eventos estudiantiles.

**Plantillas de página:**
- "Nueva": hero, panel de **5 pasos**, zigzag ×2, 6 funciones, carrusel de plantillas, 6 casos relacionados, FAQ, CTA.
- "Vieja": hero, 4 tarjetas, zigzag, testimonios, plantillas, FAQ, CTA.

## 3. Enterprise

- **Para empresas** (desde 10 presentadores): SSO SAML con verificación de participantes, SCIM, workspaces con permisos y coedición, plantillas con marca, retención configurable, CSM, licencias centralizadas (desde 50).
- **Para educación superior**: LMS (Canvas, Blackboard, Moodle, Brightspace) con asistencia; SSO, SCIM e ISO desde 100 licencias.
- **Casos de éxito**: unas 57 historias con métricas.
- **Centro de confianza**: ISO 27001:2022, AWS, TLS 1.2+, AES-256, pentest anual, OWASP semanal, backups.
- **Eventos** y **Centro de participación** (hub de contenidos).
- **Data Export API** (Enterprise): JSON diario hacia Power BI, Snowflake o Tableau.

## 4. Integraciones con terceros

| Integración | Qué hace | Plan |
|---|---|---|
| PowerPoint | Add-in para insertar slides interactivas dentro de PPT; importar PPT como imágenes + slides interactivas | Importar: Basic+ |
| Google Slides | Importar; embeber | Importar Basic+, embeber Pro |
| Keynote / PDF | Importar; el PDF también sirve como fuente para la IA | Pago |
| Microsoft Teams | App en la reunión (unirse sin código); canal de Pulse | — |
| Zoom | App del Marketplace (biblioteca, votación, Q&A dentro de Zoom) | — |
| LMS (Canvas, Moodle, Blackboard, Brightspace) | LTI: actividades en vivo o asíncronas, **asistencia** y **quiz sincronizado con el libro de calificaciones** | Enterprise / campus |
| Slack | Canal de Pulse | — |
| Video | YouTube, Vimeo, Google Drive y Panopto en slides | — |
| Miro / PowerPoint Web | Embebidos | Pro |
| SSO SAML / SCIM | Login e identidad de participantes, aprovisionamiento | Enterprise |
| Mentimote | El celular como control remoto | Pro |
| MCP | Claude y ChatGPT | Todos |

## 5. IA

- Funciones:
  - generar presentación o quiz desde tema, texto o **PDF**;
  - asistente en el editor de Live, Form y Pulse (también en el celular);
  - 3 sugerencias por pregunta;
  - **agrupación de respuestas abiertas** en vivo;
  - **resumen posterior a la sesión** (key insights);
  - preguntas de Pulse desde un documento;
  - agenda con IA;
  - alt text automático.
- Incluida en todos los planes desde el 12-ene-2026.
- Proveedor: **solo OpenAI** (SOC 2, procesa en EE.UU., retención de 30 días).
- No se envía la identidad del público.
- **Se apaga solo por workspace**, no por usuario.

## 6. Requisitos técnicos publicados

- **Presentador**: Chrome 138+, Firefox 147+, Safari 17.5+, Edge 144+.
- **Participantes**: además Android 15+, iOS 17.5+.
- **Red**: 443, WebSockets.
- **Ancho de banda del lugar**: 10 participantes = 0,5 Mbps · 50 = 2,5 · 100 = 5 · 500 = 15 · 1.000 = 30.
- **Accesibilidad**: WCAG sin nivel declarado, VPAT 2.5; Pin on Image no es accesible.
- **Personalización del participante** (11-nov): idioma, tema claro u oscuro, fuente para dislexia y tamaño.

## 7. Recomendaciones para Tribu (no es dato observado)

1. **MVP**:
   - Live completo, que es lo que ya está especificado.
   - Un **Form mínimo** (encuesta asíncrona con link, QR, obligatorias y lógica de revelado) **insertable como slide en Live**. Es el puente "antes → durante" que la referencia acaba de lanzar.
   - **Pulse después del MVP**, porque depende de programación, email y canales.
2. **Integraciones**, en orden de valor sobre costo:
   - importar PDF o PPTX;
   - **LMS por LTI 1.3** (Moodle y Canvas) con asistencia y calificaciones. Es el diferencial para institutos, y la referencia lo reserva a Enterprise;
   - SSO;
   - Teams, Zoom y el add-in de PPT más adelante (certificación de marketplace);
   - MCP, temprano (ya especificado).
3. **Empaquetado**: incluir LMS y exportación en el plan institucional educativo, no solo en Empresas, y un **pase por evento de 30 días**.
4. **Páginas de confianza** desde el inicio:
   - Requisitos, con la tabla de ancho de banda;
   - Accesibilidad, declarando **WCAG 2.2 AA**;
   - IA responsable (proveedor, región, sin entrenamiento, apagado por institución y también por usuario);
   - Centro de confianza;
   - galería de plantillas **con buscador y filtros**, que la referencia no tiene.

## Decisión pendiente

Qué entra al roadmap de Tribu: Form, Pulse, LMS, importar PDF/PPT, pase por evento y páginas de confianza. Ver la pregunta a Gabriel del 27-nov.
