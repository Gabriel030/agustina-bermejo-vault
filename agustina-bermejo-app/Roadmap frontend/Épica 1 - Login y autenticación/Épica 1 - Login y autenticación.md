---
proyecto: agustina-bermejo-app
tipo: índice de épica
estado: completada (100 %, relevado el 14-nov-2026; ver Tablero de control)
---

# Épica 1 — Login y autenticación

Todo lo que hace falta para que una persona entre al sistema: el proyecto frontend en sí (tema, layout, cliente HTTP, contexto de sesión), el login local, y el login con Google. Es la única épica que bloquea a **todas** las demás — ninguna pantalla de negocio se puede construir sin sesión ni sin el tema base.

## Fases de esta épica

1. ✅ **[[Spec - Fundación técnica y login local]]** — proyecto Vite + Tailwind + shadcn/ui + Motion, tema Vidrio Líquido, `AuthContext`, `apiFetch`, layouts por rol, y la pantalla de Login con usuario/contraseña (Google queda deshabilitado con tooltip). **Implementada y mergeada a `develop`** ([Gabriel030/agustina-bermejo-app#11](https://github.com/Gabriel030/agustina-bermejo-app/pull/11)).
2. ✅ **[[Spec - Login con Google (OAuth)]]** — habilita el botón "Continuar con Google" del mockup, con el flujo OAuth completo de punta a punta (frontend + backend). **Implementada y verificada manualmente por el usuario con su cuenta real de Google**, incluyendo el flujo de auto-vinculación y el de confirmar-para-registrarse cuando el email no tenía cuenta.
3. ✅ **[[Notas - Registro y mejoras de UX del login]]** — el ojito de mostrar/ocultar contraseña se implementó. El item de "Registrarse" **creció a su propia épica** ([[Épica 7 - Autoservicio de alta (registro independiente)]]) — el hallazgo del DNI/email sigue abierto, sin fecha asignada todavía.
4. 🔲 **[[Fase 4 - Recuperar contraseña/Spec funcional - Recuperar contraseña|Spec funcional - Recuperar contraseña]]** / **[[Fase 4 - Recuperar contraseña/Spec técnica - Recuperar contraseña|Spec técnica - Recuperar contraseña]]** — cierra el link roto de "¿Olvidaste tu contraseña?" con un flujo de código OTP por email (envío real vía Brevo), y de paso resuelve que una cuenta dada de alta por Google también pueda ponerse una contraseña propia. **Diseñada, todavía no implementada.**

## Por qué separadas en dos fases

La Fase 1 es estructural y urgente — nada más se puede construir sin ella. La Fase 2 es una integración externa opcional (login con usuario/contraseña ya alcanza para operar el sistema) que además requiere trabajo de backend nuevo (hoy `AuthProvider.GOOGLE` es un valor de enum reservado sin ninguna lógica detrás — verificado, cero controllers/servicios que lo usen). Separarlas evita que una integración externa, más lenta de aprobar (requiere credenciales de Google Cloud Console), bloquee el arranque de todo el resto del roadmap.

## Próximos pasos

Fase 1 primero, sin excepción. Fase 2 puede ejecutarse en paralelo con cualquier otra épica una vez que la Fase 1 esté mergeada.
