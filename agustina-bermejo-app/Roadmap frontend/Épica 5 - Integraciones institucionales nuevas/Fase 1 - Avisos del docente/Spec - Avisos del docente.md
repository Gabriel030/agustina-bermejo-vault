---
proyecto: agustina-bermejo-app
tipo: spec técnica
estado: para implementar
rama base: la que integre la Épica 2 (Autoservicio del alumno)
---

# Spec — Avisos del docente

> [!warning] Documento obsoleto — reemplazado
> Esta spec describe un aviso plano a toda la comisión, sin caducidad, sin categorías,
> sin segmentación de destinatarios y sin envío programado. **Nada de eso sobrevivió al
> diseño.** Se conserva como referencia histórica del punto de partida.
>
> Para implementar: [[Plan de implementación - Avisos del docente]].
> Para el diseño visual y las 12 decisiones de producto: [[Docente · Avisos]].

**Este documento es solo diseño.** Habilita la mitad del feed "Novedades" de [[Alumno · Inicio]] que hoy queda vacía en la Épica 2 — la otra mitad (recordatorios automáticos) no necesita esta spec, sale de datos que ya existen (vencimientos, fechas de examen). Activa RF-DO-08 ("el Docente puede enviar avisos a los alumnos de su comisión"), que había quedado pospuesto en fases anteriores del backend.

## Contexto verificado antes de diseñar

- No existe ninguna entidad `Aviso`/`Announcement` en el modelo — verificado, no hay tabla ni clase relacionada.
- `SubjectSectionInstructor` ya existe y ya asocia un `Instructor` a una comisión con rol (`LEAD`/`ASSISTANT`) — es la fuente de verdad de "qué comisiones puede avisar este Docente", no hace falta un campo nuevo de permiso.
- `SubjectSectionEnrollment` ya existe y ya asocia un `Student` a una comisión — es el filtro de "a qué alumnos les llega este aviso".

## Decisiones a tomar con el dueño del producto antes de implementar

1. **¿Un aviso es por comisión (todos los alumnos de esa comisión puntual) o puede dirigirse a una carrera/curso completo?** El mockup de Inicio muestra "Aviso del docente" como si fuera de una materia puntual — se recomienda **alcance de comisión únicamente** para la v1 (más simple, y coincide con quién tiene permiso de crear el aviso: un Docente de esa comisión específica).
2. **¿El aviso tiene fecha de vencimiento/expira del feed, o queda para siempre?** No definido en el mockup.

## Diseño técnico (asumiendo la recomendación de la decisión 1)

### Entidad nueva

```java
@Entity
@Table(name = "announcement")
public class Announcement {
    @Id @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "subject_section_id", nullable = false)
    private SubjectSection subjectSection; // alcance: una comisión puntual

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "created_by", nullable = false)
    private Person createdBy; // el Docente

    @Column(name = "title", nullable = false)
    private String title;

    @Column(name = "body", nullable = false)
    private String body;

    @Column(name = "created_at", nullable = false)
    private LocalDateTime createdAt;
}
```
Migración nueva `create table announcement (...)` con FK a `program_section`/`person`, sin necesidad de una tabla de "destinatarios" separada — el destinatario se resuelve en consulta, iterando `SubjectSectionEnrollment` de esa comisión, no se materializa una copia por alumno.

### Endpoints

```
POST /program-sections/{id}/announcements   CreateAnnouncementRequest   -> 201  DOCENTE (solo si es instructor de esa comisión — validar vía SubjectSectionInstructor)
GET  /me/announcements                                                   -> 200  cualquier rol autenticado (Alumno) — trae los avisos de todas las comisiones en las que está inscripto, ordenados por fecha desc
```

`POST` valida que el `Person` autenticado tenga una fila `SubjectSectionInstructor` para esa `subjectSectionId` — si no, 403 (reusa el mismo criterio de "propia comisión" que otras validaciones del proyecto, no se inventa un mecanismo nuevo).

## Alcance

- Entidad, migración, endpoint de alta (Docente) y de lectura agregada (`GET /me/announcements`, Alumno).
- Sección del feed "Novedades" en [[Alumno · Inicio]] (Épica 2) que hoy está vacía se completa con estos datos.

**Explícitamente fuera de esta fase:**
- UI para que el Docente cree el aviso — no hay mockup de esa pantalla todavía, se documenta como pendiente de diseño visual antes de poder especificar el frontend de esa mitad.
- Notificación push/email/WhatsApp cuando se crea un aviso — el feed es "pull" (el alumno lo ve al entrar a Inicio), no "push" en esta v1.

## Verificación (cuando se implemente)

- Un Docente que NO es instructor de una comisión intenta crear un aviso ahí → 403.
- Un Alumno inscripto en 2 comisiones ve avisos de ambas en `GET /me/announcements`, ordenados por fecha.
- Un Alumno sin inscripciones activas → lista vacía, no error.
