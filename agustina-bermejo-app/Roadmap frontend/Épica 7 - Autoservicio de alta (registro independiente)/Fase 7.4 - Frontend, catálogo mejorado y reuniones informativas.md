---
proyecto: agustina-bermejo-app
tipo: spec técnica + UI
épica: 7
fase: 7.4
estado: a definir (ideas recopiladas de universidades)
---

# Fase 7.4 — Frontend: Catálogo público mejorado y reuniones informativas

## Depende de

[[Spec técnica - Frontend, registro y catálogo de autoservicio]] (Épica 7 Fases 1-3, ya implementadas) — esta fase mejora visualmente el catálogo existente.  
[[Fase 10.1 - Backend, dominio y gaps]] — necesita `visibleInCatalog` para filtrar el catálogo.  
[[Fase 10.6 - Frontend, cohortes de ingreso]] — las fechas de cohorte son los datos que alimentan el calendario.

---

## Contexto y motivación

El catálogo actual (Épica 7 Fase 2) es funcional pero utilitario: lista de cards básicas. Las universidades de referencia (UTDT, UADE) ofrecen una experiencia mucho más visual y orientada a conversión. Esta fase eleva el catálogo público al nivel de un producto de punta.

---

## Pantalla 1: Hero del catálogo — Banner rotativo

La pantalla de catálogo (`/catalogo`) tiene un **hero con banner rotativo** (slider/carrusel) en la parte superior, antes del listado de carreras.

```
[Hero — altura ~320px en desktop, ~240px en mobile]
  Carrusel con 1-4 slides, navegación automática (5s) con pausa al hover:

  Tipos de slides:
    A. Nueva carrera publicada:
       Fondo: color del área de la carrera (ver Áreas abajo)
       Texto: "NUEVA CARRERA" (badge) + Nombre de la carrera en tipografía grande
       Sub-texto: duración + precio
       CTA: Botón "Ver carrera →"

    B. Cohorte con inscripciones próximas a cerrar:
       Fondo: gradiente urgente (naranja / rojo suave según la urgencia)
       Texto: "INSCRIPCIONES CIERRAN EL [DD/MM]" + Nombre de la carrera
       CTA: Botón "Inscribirme ahora →"

    C. Reunión informativa próxima:
       Fondo: color institucional neutro
       Texto: "CHARLA INFORMATIVA — [Nombre de la carrera o área]"
       Sub-texto: "[Día DD/MM a las HH:hs] · [Modalidad: Online / Presencial]"
       CTA: Botón "Reservar mi lugar →"

  Bullets de navegación (dots) debajo del slide
  Flechas izquierda/derecha visibles en desktop
```

---

## Pantalla 2: Catálogo por áreas

Debajo del hero, las carreras y cursos se organizan por **área temática** en lugar de una lista plana.

```
[Sección "Nuestras carreras"]
  Pestañas: "Todas" | "Carreras de grado" | "Cursos"

  [Grid de áreas — cuando está "Todas"]
    Cada área es una card de fondo con color sólido del área:
      Nombre del área (ej: "Administración y Negocios")
      Número de carreras y cursos: "3 carreras · 2 cursos"
      Al hacer clic → scroll a la sección del área o filtra el listado

  [Listado de carreras por área]
    Para cada área:
      Encabezado de área: barra de color + nombre
      Grid de 3 columnas (desktop) / 1 columna (mobile) de cards de carrera:
        Card:
          Badge de área (color del área)
          Nombre de la carrera (Sora, bold, 18px)
          Duración + precio
          Si tiene cohorte con admisión abierta: badge verde "Inscripciones abiertas"
          Si la cohorte cierra pronto (≤14 días): badge naranja "Cierra [DD/MM]"
          Botón "Ver carrera →"
```

**Áreas propuestas** (a confirmar con el usuario según las carreras reales del sistema):
- Administración y Negocios
- Tecnología
- Diseño
- Salud
- Ciencias Sociales
- Idiomas y Comunicación

Cada área tiene un color de identidad (se decide al implementar, no usar el accent principal — colores semánticos distintos por área).

> **Pregunta abierta:** ¿el sistema tiene un campo "área" en Program/Course o lo agregamos? Si no existe, hay que añadirlo al backend (campo nuevo `area` o `category` en Program).

---

## Pantalla 3: Sección "Reuniones informativas"

Nueva sección en el catálogo, debajo del listado de carreras.

```
[Sección "Charlas informativas"]
  Título: "Conocé nuestras carreras en persona"
  Sub-texto: "Asistí a una charla informativa y resolvé todas tus dudas."

  [Cards de reuniones próximas — lista horizontal scrolleable]
    Para cada reunión:
      Card:
        Fecha: "Martes 25 de marzo, 18:30hs"
        Modalidad badge: "Online" / "Presencial"
        Carrera/área relacionada
        Lugares disponibles (si aplica)
        Botón "Reservar lugar →" (gradient)

  [Si no hay reuniones próximas]
    "Próximamente publicaremos nuevas fechas. Dejá tu email y te avisamos."
    Input email + Botón "Avisame" (pendiente: spec de notificaciones)

  [Link "Ver todas las charlas →"]
```

---

## Backend necesario — nuevo endpoint de reuniones

Para esta pantalla se necesita un nuevo recurso `InformativeSession` (reunión informativa):

```
Entidad: InformativeSession
  - id
  - title (ej: "Charla Lic. en Administración")
  - scheduledAt: LocalDateTime
  - modality: ONLINE | IN_PERSON
  - meetingUrl (si ONLINE)
  - location (si IN_PERSON)
  - capacity (nullable — sin límite si null)
  - registrationCount (calculado)
  - relatedProgramId (nullable — puede ser de una carrera específica o general)
  - status: SCHEDULED | CANCELLED | COMPLETED
  - createdBy, createdAt

Endpoints:
  GET /informative-sessions?status=SCHEDULED&from=today → para el catálogo
  POST /informative-sessions                             → crear (DIRECTOR/ADMINISTRATIVO)
  PUT /informative-sessions/{id}                         → editar
  POST /informative-sessions/{id}/cancel                 → cancelar
  POST /informative-sessions/{id}/register               → que un alumno se anote
```

> Esta entidad es nueva. Si se quiere MVP rápido: hacerla solo con datos hardcodeados en frontend hasta que el backend exista.

---

## Patrón de diseño (navegación del carrusel)

El hero con slider sigue el patrón **Strategy** para los tipos de slide (cada tipo tiene su propia estrategia de rendering y datos). Implementado con un array de slides donde cada uno tiene un `type: 'new_program' | 'deadline' | 'info_session'`.

---

## Criterios de aceptación

- Dado que hay una carrera recién publicada (última semana), aparece en el hero slider.
- Dado que hay una cohorte con `admissionEnd` en los próximos 14 días, aparece el badge "Cierra DD/MM".
- Dado que hay reuniones informativas con `scheduledAt` en el futuro, aparecen en la sección.
- En mobile: el slider funciona con swipe, las cards de carrera son de 1 columna.

---

## Archivos a crear / modificar

```
frontend/src/features/catalogo/
  components/
    HeroSlider.jsx              (carrusel del hero)
    CarreraCard.jsx             (card mejorada con badge de cohorte)
    ReunionesInformativas.jsx   (sección de charlas)
  pages/
    Catalogo.jsx                (modificar la existente para agregar el hero y las áreas)

frontend/src/hooks/
  useInformativeSessions.js
```

---

## Verificación

1. Publicar una carrera con cohorte abierta → aparece en el hero slider.
2. Carrera con cohorte que cierra en 10 días → badge naranja "Cierra [fecha]".
3. Crear una reunión informativa → aparece en la sección "Charlas informativas".
4. En mobile: slider funciona con swipe, layout de 1 columna.
