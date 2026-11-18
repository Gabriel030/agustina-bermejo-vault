---
proyecto: agustina-bermejo-app
tipo: fase (spec técnica+funcional), fase 2, condicionada
estado: borrador 7-nov-2026; NO lanzar sin aprobación y sin pentest 24.6a
tamaño: C4a ~85k, C4b ~50k, recurso Vitest
---

# Fase C4 - Bloqueo con passkey o frase (fase 2) y notas/progreso

Plan: [[Plan de implementación - Cifrado del cache offline]].

## 1. Depende de
C1, C3, pentest interno 24.6a y decisión sobre dónde vive el refresh token (Épica 24, fila 6). Mockup completo (pantalla "Desbloquear", alta del bloqueo en Mi perfil) con `ux-advisor`.

## 2. C4a - Bloqueo opt-in
Flujo: el usuario activa "Proteger datos sin conexión" en Mi perfil; elige passkey (si hay soporte PRF) o frase de >= 10 caracteres. Al abrir la app, se pide desbloqueo antes de mostrar datos guardados; la clave de cifrado se deriva (PBKDF2-SHA256 >= 600k iteraciones o salida PRF -> HKDF) y vive solo en memoria. Olvido de la frase: se descarta el cache (re-login), nunca hay recuperación.
Criterios: sin desbloquear no hay datos persistidos legibles; tres fallos seguidos agregan espera; cerrar la pestaña vuelve a bloquear.
Aviso de honestidad en la UI y en documentación: no protege contra XSS ni contra malware mientras esté desbloqueado; para frenar uso de la API hay que envolver también el refresh token (cambio de `AuthContext`/`client.js:145-156`, impacta #656; requiere pregunta aparte).
Patrón: nueva implementación de `KeyVault` (Strategy de C1) `PassphraseKeyVault`/`PasskeyKeyVault`; **State** para `locked | unlocking | unlocked`.
Tests: `lockedStateRevealsNoPersistedData`, `wrongPassphraseDoesNotDecrypt`, `derivedKeyIsNeverWrittenToIndexedDb`, `prfUnsupportedFallsBackToPassphrase`, `forgottenPassphraseDiscardsCacheAndRequiresLogin`, `lockReappliesOnPageReload`. Dependencias npm: ninguna (WebCrypto y WebAuthn nativos); soporte PRF en iOS PWA sin verificar.

## 3. C4b - Notas y progreso (N3/N4)
Condición: aprobación explícita, C1 en producción, pentest sin hallazgos abiertos de XSS/sesión, CSP definida. Hooks `useMyGradeItems` (solo publicadas; ver 28A-5) y `useMyProgress` con recorte por whitelist; sello obligatorio; entran al guard test con nivel N3/N4. Tests: `unpublishedGradesNeverReachTheCache`, `progressDropsFieldsOutsideTheWhitelist`, `gradesAreRemovedOnLogoutAndOwnerChange`. Backend: ninguno si el DTO ya filtra por publicadas (no verificado).

## 4. Migración / verificación
Sin migración. `npm run lint && npm run test && npm run build`; prueba manual de bloqueo con modo avión y reinicio del navegador.
