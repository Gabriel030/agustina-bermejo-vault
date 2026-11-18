---
proyecto: agustina-bermejo-app
tipo: fase (spec técnica+funcional)
estado: borrador 7-nov-2026
tamaño: ~70k tokens, recurso Vitest
---

# Fase C1 - Núcleo criptográfico del cache

Plan: [[Plan de implementación - Cifrado del cache offline]] (amenazas, esquema y ciclo de vida están ahí; esta fase los implementa).

## 1. Depende de
- #648 (en develop): `frontend/src/api/offlinePersistence.js`.
- #656 (no verificado en código): perfil mínimo guardado con `id` de usuario, para saber qué clave abrir al arrancar sin red. Si #656 no está, C1 lee el dueño desde `offline-query-cache-owner` (ya existe, `offlinePersistence.js:5,52-58`).
- Queda sin resolver al terminar: niveles N1-N4 (C3), bloqueo con frase/passkey (C4).

## 2. Flujos (funcional)
- Alumno inicia sesión con red: se genera la clave, se guarda cache cifrado; sin red, abre la PWA y ve notificaciones y avisos como antes.
- Logout: el cache deja de ser legible de inmediato.
- Otro usuario inicia sesión en el mismo dispositivo: no ve ni puede descifrar nada del anterior.
- Falla cualquier paso criptográfico: la app funciona con cache vacío, sin error visible.

Criterios de aceptación
1. Dado un cache persistido, cuando se lee el valor crudo de IndexedDB, entonces no contiene ningún texto de las notificaciones.
2. Dado logout, cuando se vuelve a abrir la app, entonces no hay clave ni blob y no se muestra nada guardado.
3. Dado el login de otro usuario, entonces el cache previo no se restaura.
4. Dado un blob alterado o clave ausente, entonces la app arranca vacía y el blob se elimina.
5. Dado un navegador sin `crypto.subtle`, entonces no se persiste nada.

## 3. Patrón de diseño
**Decorator** sobre el `storage` del `createAsyncStoragePersister` (`getItem/setItem/removeItem`): agrega cifrado sin tocar el persister ni los hooks, y se puede quitar. **Strategy** mínima para el almacén de clave (`KeyVault` con implementación IDB; en C4 una segunda implementación derivada de frase/passkey). Motivo: C4 cambia de dónde sale la clave sin reescribir el cifrado.

## 4. Diseño
Archivos (frontend/src/api/): `offlineCrypto.js` (nuevo), `offlineKeyVault.js` (nuevo), `offlinePersistence.js` (modificar).
- `createEncryptedStorage(vault, context)`: `setItem(key, plain)` -> `{v:1, kid, iv, ct}` (JSON), IV `crypto.getRandomValues(new Uint8Array(12))` por escritura, `additionalData` = `v1|<userId>|<buster>` codificado; `getItem` descifra o devuelve `null` y llama `discard()`.
- `KeyVault`: `getOrCreate(userId)`, `delete(userId)`; clave `AES-GCM` 256 `extractable:false`, usos `['encrypt','decrypt']`, guardada con `idb-keyval` bajo `offline-key:<userId>`.
- `purgeOfflineData`: orden 1) `vault.delete` 2) `del` blob y dueño 3) `queryClient.clear()` (cada paso en `safely`, un fallo no corta los siguientes).
- `claimOfflineCache`: en cambio de dueño borra también la clave del dueño anterior.
- Contexto de cifrado (`userId`) lo provee `AuthContext` tras `/me` o desde el perfil mínimo; sin userId no se persiste.
- Mensaje de log único: `offline cache discarded: <reason>` sin datos.

## 5. Servicios / repos / migración
Sin backend, sin migración, sin dependencias npm.

## 6. Tests (Vitest, `offlineCrypto.test.js`, `offlinePersistence.test.js`)
Nombres en inglés:
- `rawIndexedDbValueContainsNoPlaintext` (sabotaje: se lee el valor crudo sin la clave).
- `exportKeyRejectsForNonExtractableKey`.
- `blobDoesNotDecryptWithAnotherUsersKey` y `ownerChangeDiscardsPreviousBlobAndKey`.
- `blobDoesNotDecryptWhenAadUserOrBusterDiffers`.
- `tamperedCiphertextIsDiscardedAndStartsEmpty`; `tamperedIvIsDiscarded`.
- `missingKeyWithExistingBlobDiscardsBlob`.
- `ivIsDifferentOnEveryWrite`.
- `logoutDeletesKeyFirstEvenWhenBlobDeleteFails`.
- `legacyPlaintextBlobIsDiscardedOnFirstRestore`.
- `noWebCryptoMeansNothingIsPersisted` y `indexedDbUnavailableNeverFallsBackToLocalStorage`.
- `restoreWithoutRefreshTokenClearsKeyAndBlob` (conserva el comportamiento de `offlinePersistence.js:30-36`).
Riesgo: `fake-indexeddb` puede no clonar `CryptoKey` (no verificado); si falla, inyectar un `KeyVault` en memoria en los tests unitarios y cubrir IDB real con un test del adapter con mock de `idb-keyval`.

## 7. Verificación
`cd frontend && npm run lint && npm run test -- api && npm run build`; probar a mano en Chrome: DevTools > Application > IndexedDB muestra JSON con `ct` ilegible; logout y verificar que desaparece `offline-key:*`; modo avión + recarga.
