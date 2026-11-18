---
proyecto: agustina-bermejo-app
tipo: fase
estado: diseñada (espera mockup M1)
---

# Fase 21.F1 — Front: página pública de verificación

Parte de [[Plan de implementación - Certificados de egreso]]. ~60k tokens. **No se codifica sin el mockup M1 aprobado** (`vidrio-liquido-mockup` + `ux-advisor`).

## 1. Depende de

[[Fase 21.2 - Verificación pública]]. Sin resolver: nada propio; el estado `REVOKED` real se produce recién con 21.4, pero la pantalla ya lo dibuja.

**Valor:** quien escanea el QR ve en el celular, en una pantalla clara, si el certificado es auténtico y vigente.

## 2. Flujo

1. Ruta pública `/verificar/:code` (fuera de la autenticación; layout público `PublicLayout`).
2. Carga con `Skeleton`; llama `GET /public/graduation-certificates/{code}`.
3. Estados: **Vigente** (tono `success`), **Revocado** (tono `danger`, con fecha), **No encontrado** (mensaje neutro: "No encontramos un certificado con ese código. Revisá que esté bien escrito."), **Demasiados intentos** (429: "Probá de nuevo en unos minutos"), **Error de red** (reintentar).
4. Debajo, un campo para ingresar otro código a mano (formato libre, se normaliza).

Criterios de aceptación:

- Dado un código vigente, entonces se ve el sello "Vigente", nombre, "Documento ••• 234", título (carrera o curso), fecha de egreso, fecha de emisión e instituto; **no** se ve ningún otro dato.
- Dado un revocado, se ve "Revocado el dd/mm/aaaa" y los datos del titular atenuados; nunca el motivo.
- Dado 404 y 429, mensajes distintos solo para 429; el 404 no distingue entre inexistente y mal escrito.
- La página funciona sin login, en móvil primero (ancho 360 px), claro/oscuro, y no tiene scroll horizontal.
- No se indexa (el backend manda `X-Robots-Tag`; además `<meta name="robots" content="noindex">`).
- Todo texto en castellano; las etiquetas de `titleKind` se traducen en el front ("Carrera" / "Curso").

## 3. Patrón de diseño

Componente de página + hook `usePublicCertificate(code)` (TanStack Query, sin reintentos automáticos en 404/429). Máquina de estados de presentación mapeada desde `status` y el código HTTP con un objeto de configuración (tono, ícono, título) en vez de ramas `if` repartidas. No aplica un patrón GoF adicional.

## 4. Componentes a usar (contra `docs/context/components.md`)

| Bloque | Componente |
|---|---|
| Fondo y marca | `MeshBackground`, `InstitutionBrand`, `PublicLayout` |
| Contenedor | `PageContainer`, `GlassCard` |
| Sello de estado | `StatusPill` (`success` / `danger` / `neutral`) |
| Carga | `Skeleton` |
| Error | `EmptyState` + `Button` (reintentar) |
| Campo de código | `Input`, `Label`, `Button` (`gradient` como único CTA) |
| Avisos | `toast` solo para acciones; los errores de la consulta van en el `EmptyState` |

Componente nuevo: `CertificateVerificationCard` (datos del titular en pares etiqueta/valor), justificado porque ningún componente existente agrupa pares con el sello de estado. Declararlo en `components.md` al mergear.

## 5. Tests (Vitest + Testing Library)

`PublicCertificatePage.test.jsx`: `showsValidSealAndMaskedDocument`, `showsRevokedDateWithoutReason`, `showsNeutralMessageOnNotFound`, `showsRetryOnRateLimit`, `normalizesManuallyEnteredCode`, `doesNotRenderUnknownFields` (el mock trae un campo extra y no se pinta).

## 6. Verificación

- [ ] Abrir la URL del QR de un certificado real en el celular, claro y oscuro.
- [ ] `npm run lint` y tests locales; CI local completo.
- [ ] Ruta agregada al ruteo público y fuera del guard de autenticación.
