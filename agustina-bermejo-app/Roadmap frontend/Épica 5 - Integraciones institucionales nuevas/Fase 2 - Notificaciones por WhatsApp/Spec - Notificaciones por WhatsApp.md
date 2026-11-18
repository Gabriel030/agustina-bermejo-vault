---
proyecto: agustina-bermejo-app
tipo: spec técnica
estado: para implementar — bloqueada por decisiones de negocio
rama base: la que integre la Épica 2 (Autoservicio del alumno)
---

# Spec — Notificaciones por WhatsApp

**Este documento es solo diseño, y está más incompleto que el resto del roadmap a propósito** — habilita la columna WhatsApp de la matriz de notificaciones de [[Alumno · Opciones]], que requiere decisiones de negocio (proveedor, costo) que exceden lo que se puede resolver solo con diseño técnico.

## Contexto verificado antes de diseñar

- No existe ninguna integración con WhatsApp ni con ningún proveedor de mensajería externo en el proyecto — verificado, cero dependencias/config relacionadas.
- No existe ningún campo de preferencia de notificación por canal en `Person` — verificar el modelo completo antes de asumir que Email/En la app son más simples de agregar que WhatsApp (puede que ninguno de los 3 exista todavía como preferencia persistida).

## Decisiones de negocio bloqueantes (no se puede arrancar la implementación sin esto)

1. **¿Qué proveedor de WhatsApp Business API se usa?** (Twilio, MessageBird, la API oficial de Meta directamente, etc.) — cada uno tiene un contrato de integración distinto, no se puede diseñar el cliente HTTP sin saber esto.
2. **¿Quién paga el costo por mensaje y hay un presupuesto/límite?** Relevante para decidir si hay throttling/límite de envíos por alumno por período.
3. **¿Qué eventos disparan un WhatsApp?** (recordatorio de vencimiento de pago, aviso del docente, ¿todos los eventos del feed de Inicio, o un subconjunto?) — no definido, y cambia el diseño del disparador (evento genérico vs. hooks puntuales por feature).

## Diseño técnico (alcance mínimo, una vez resueltas las decisiones de arriba)

- Campo nuevo `whatsappNumber` (nullable) + `whatsappVerified` (boolean) en `Person` — el número no se usa para enviar nada hasta estar verificado.
- Flujo de verificación: `POST /me/whatsapp/verify-request` (envía un código por WhatsApp al número ingresado) + `POST /me/whatsapp/verify-confirm` (código) — patrón estándar de verificación de teléfono, sin diseño especial más allá de esto.
- Tabla de preferencia de canal por tipo de notificación (`notification_preference`: `person_id`, `channel`, `notification_type`, `enabled`) — normalizada en vez de columnas booleanas sueltas en `Person`, porque la matriz del mockup ya muestra más de un tipo de notificación por canal (no es un simple on/off global de WhatsApp).
- Servicio `WhatsAppNotificationSender` (interfaz), con una implementación concreta atada al proveedor que se decida (decisión 1) — se diseña la interfaz genérica ahora, la implementación queda bloqueada hasta esa decisión.

## Alcance

- Modelo de preferencia de notificación por canal/tipo (aplica a los 3 canales del mockup: Email, WhatsApp, En la app — no solo WhatsApp, aunque WhatsApp es el único que necesita verificación de número e integración externa).
- Flujo de verificación de número.
- Interfaz del sender, sin implementación concreta hasta resolver la decisión de proveedor.

**Explícitamente fuera de esta fase**: la implementación concreta del envío (queda bloqueada por las decisiones 1-3), y cualquier disparo automático de notificación desde otras features (Avisos del docente, vencimientos de pago) — eso se especifica cuando se resuelva la decisión 3, probablemente como un ajuste chico a cada feature existente, no como parte de esta spec.

## Verificación (cuando se implemente, tras resolver las decisiones de negocio)

- Verificar un número de WhatsApp → `whatsappVerified` pasa a `true` solo tras confirmar el código correcto.
- Un número no verificado nunca recibe notificaciones, aunque el alumno haya tildado la preferencia (la UI debería dejarlo tildar pero mostrar que falta verificar).
- Cambiar una preferencia de canal para un tipo de notificación puntual no afecta las demás.
