---
proyecto: agustina-bermejo-app
tipo: fase
estado: diseñada (espera mockups M5 y M7)
---

# Fase 21.F3 — Front: "Mis certificados" del alumno

Parte de [[Plan de implementación - Certificados de egreso]]. ~50k tokens. **No se codifica sin los mockups M5 y M7 aprobados.**

## 1. Depende de

[[Fase 21.4 - Revocación, reemisión, aviso y Mis certificados]] (`/me/graduation-certificates`, notificación). Sin resolver: nada.

**Valor:** el alumno egresado encuentra sus certificados, los descarga y comparte el link de verificación.

## 2. Flujos

1. La notificación de la campana ("Ya está disponible tu certificado de egreso") lleva a "Mis certificados".
2. "Mis certificados" (menú del alumno): una tarjeta por certificado con título, fecha de egreso, `StatusPill` (Vigente / Revocado), botón **Descargar PDF** y botón **Copiar link**.
3. Copiar link copia `https://<dominio>/verificar/<código>` y muestra `toast` "Link copiado". Si el navegador soporta Web Share, un botón "Compartir".
4. Un certificado revocado se muestra atenuado con "Revocado el dd/mm/aaaa"; sin descarga.
5. Sin certificados: `EmptyState` "Todavía no tenés certificados de egreso".

Criterios de aceptación:

- Dado un certificado vigente, cuando el alumno toca Descargar, entonces baja `certificado-egreso-<código>.pdf`.
- Dado un revocado, el botón de descarga no existe y se explica con tooltip.
- Dado Copiar link, el portapapeles contiene exactamente `verificationUrl` de la respuesta; si el portapapeles falla, el link se muestra seleccionable.
- La tarjeta no muestra el motivo de revocación.
- Ítem de notificación con ícono y texto en castellano; navega a la pantalla.
- Responsive y claro/oscuro.

## 3. Patrón de diseño

Hook `useMyGraduationCertificates` (TanStack Query) y utilidad `copyToClipboard` con fallback. Sin patrón GoF adicional.

## 4. Componentes a usar

`PageContainer`, `GlassCard` (`interactive` no), `StatusPill`, `Button` (`gradient` solo si hay un CTA primario; acá es `outline`), `EmptyState`, `Skeleton`, `toast`, `Tooltip`, `NotificationBell` (ya existente; solo se agrega el mapeo del tipo `GRADUATION_CERTIFICATE_ISSUED` a texto, ícono y destino). Reutilizar `CertificateVerificationCard` de 21.F1 si encaja; si no, tarjeta propia sin crear un componente compartido nuevo.

## 5. Tests

`MyCertificatesPage.test.jsx`: `listsOwnCertificates`, `revokedCertificateHasNoDownload`, `copyLinkWritesVerificationUrl`, `showsEmptyState`, `notificationLinksToCertificates`.

## 6. Verificación

- [ ] Flujo completo con un alumno de prueba (ver `docs/context/test-users.md`): recibir aviso, descargar, copiar link y abrirlo en una ventana privada.
- [ ] `npm run lint`; CI local completo.
