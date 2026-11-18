---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Común (registro, páginas públicas, aviso tras el ingreso)
rol: —
archivo original: Aceptación legal.html
artifact: https://claude.ai/artifact/Mux6aiDzxTEGfbzeEEwYHB
diseño: Dirección B
estado: mockup en revisión
---

# Aceptación legal (términos y política de privacidad)

Resuelve: registro de aceptación de términos y privacidad (Ley 25.326). Backend en el PR de la rama `feat/legal-acceptance` (endpoints `GET /legal/documents/current`, `GET /me/legal-acceptances/pending`, `POST /me/legal-acceptances`, y `acceptedTerms`/`acceptedPrivacy` en `/auth/register`). NO aprobado.

## Qué muestra
- Registro: casilla obligatoria (términos + privacidad) con enlaces a pestaña nueva, casilla opcional de novedades, fecha de nacimiento y responsable si es menor.
- Páginas públicas `/legal/terminos` y `/legal/privacidad`: BORRADOR (debe revisarlo un abogado), variables a completar resaltadas, índice, versión.
- Aviso «Aceptá los términos actualizados»: banner arriba del shell, no bloquea, con plazo y acceso permanente en Mi perfil.

## Componentes a usar
`GlassCard`, `ui/table` (terceros), `StatusPill` (versión), `Button`, `Input`, checkbox. Componente nuevo: índice de documento (`DocumentToc`) y banner `LegalNoticeBanner`.

## Revisión ux-advisor
Incorporado: enlaces fuera del label; abrir documentos en pestaña nueva; segunda casilla opcional para novedades (consentimiento específico); aviso como banner con plazo; error accesible (`aria-invalid`); "Email", repetir contraseña, "¿Ya tenés cuenta?"; fecha de nacimiento y responsable para menores. Pendiente en el código real: usar componentes reales (`ui/table`, `StatusPill`); índice colapsable en móvil.

## Preguntas abiertas para Gabriel
Ver el reporte del agente (plazo del aviso, menores, bloqueo, casilla de novedades, dónde viven los documentos).
