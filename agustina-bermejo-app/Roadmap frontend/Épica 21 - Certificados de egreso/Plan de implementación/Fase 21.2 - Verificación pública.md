---
proyecto: agustina-bermejo-app
tipo: fase
estado: diseñada
---

# Fase 21.2 — Verificación pública

Parte de [[Plan de implementación - Certificados de egreso]] (leer "Privacidad de la página pública"). ~70k tokens.

## 1. Depende de

[[Fase 21.1 - Dominio, PDF con QR y emisión individual]] (entidad, código, repositorio). Queda sin resolver: el estado `REVOKED` real (21.4; en esta fase el endpoint ya lo contempla y se prueba con una fila insertada por fixture) y la confianza en la IP detrás del proxy (pregunta 11 del plan: default aceptado, a verificar al desplegar).

**Valor:** cualquiera abre `GET /public/graduation-certificates/{code}` (lo que consume el QR) y ve si el certificado es auténtico y vigente, sin login ni DNI.

## 2. Flujos (funcional)

- Un tercero (empleador, otra institución) escanea el QR o pega el link y ve estado, nombre, DNI enmascarado, título, fechas e instituto.
- Si el código no existe, está mal escrito o tiene otro formato: **la misma respuesta** (404 con cuerpo fijo), sin diferenciar.
- Si hace demasiados pedidos: 429 con `Retry-After`.

Criterios de aceptación:

- Dado un certificado `VALID`, cuando se consulta sin token, entonces 200 con `status = VALID`, nombre completo, `maskedDocument` (solo últimos 3 caracteres visibles), título, `graduationDate`, `issuedOn`, `institutionName`; y **ningún** otro dato (ni DNI completo, ni mail, ni quién emitió, ni motivo de revocación).
- Dado un certificado `REVOKED`, entonces 200 con `status = REVOKED` y `revokedOn`, sin motivo.
- Dado un código inexistente, uno con guiones/minúsculas inválidos o uno de longitud distinta, entonces **todos** devuelven la misma respuesta 404 con el mismo cuerpo y los mismos headers.
- Dado el código con guiones y en minúsculas de un certificado real (`7k3m-q9xd-...`), entonces se normaliza y responde 200.
- Dada una IP que supera el límite, entonces 429; los fallos (404) consumen más tokens que los aciertos.
- Las respuestas llevan `Cache-Control: no-store` y `X-Robots-Tag: noindex, nofollow`.
- La ruta figura en `authorization-matrix.csv` con anónimo `ALLOW`.

## 3. Patrones de diseño usados

- **Use Case** `VerifyGraduationCertificateUseCase`: lectura pura, devuelve `Optional<PublicCertificateView>`.
- **Projection / DTO público** `PublicCertificateView` construido desde el snapshot (nunca se serializa la entidad): la lista blanca de campos públicos queda en un solo lugar y es testeable.
- **Strategy ligera** de enmascarado (`DocumentMasker`): oculta todo menos los últimos 3 caracteres, para cualquier tipo de documento.
- **Reutiliza el Token Bucket** de `LoginRateLimiter` (Bucket4j): se crea `PublicVerificationRateLimiter` con la misma estructura (buckets por IP con desalojo por inactividad) y reloj inyectable; no se toca `LoginRateLimiter`.

## 4. Contrato

`GET /public/graduation-certificates/{code}`
200: `{ status: "VALID"|"REVOKED", holderFullName, maskedDocument, titleKind: "PROGRAM"|"COURSE", titleName, graduationDate, issuedOn, revokedOn?, institutionName }`
404: `{ "code": "GraduationCertificateNotFoundException" }` idéntico en todos los casos de no encontrado.
429: `{ "code": "TooManyRequests" }` + `Retry-After`.

`SecurityConfig`: `requestMatchers(HttpMethod.GET, "/public/graduation-certificates/**").permitAll()` junto a las líneas 61-66. Propiedades: `certificate.verification.rate-limit.capacity` (default 20), `...refill-per-minute` (10), `...miss-cost` (3 tokens por fallo).

## 5. Servicios

```
verify(rawCode, ip):
  if !limiter.tryConsume(ip) -> TooManyRequests
  code = CertificateCode.tryParse(rawCode)            // vacío si formato inválido
  found = code.flatMap(repository::findByCode)
  if found.isEmpty: limiter.penalizeMiss(ip); return empty
  return PublicCertificateView.from(found.get())
```
Una sola consulta indexada en ambos caminos (sin trabajo diferencial). El controller traduce `empty` a la misma respuesta fija.

## 6. Repositorios / excepciones

Reutiliza `findByCode`. Nueva `TooManyRequestsException` si no existe una equivalente (revisar `AuthController`, que ya responde 429).

## 7. Migración

Ninguna.

## 8. Observabilidad

`INFO` agregado por minuto no hace falta; `DEBUG` por consulta. `WARN` cuando una IP queda limitada (`public_verification_rate_limited ip`). Métrica Micrometer `certificate.verification` con tag `result=valid|revoked|not_found|limited` para detectar barridos. Riesgo conocido: sin `forward-headers-strategy` todas las IPs detrás del proxy parecen una; documentarlo en el PR.

## 9. Tests

Unitarios: `DocumentMaskerTest` (`keepsOnlyLastThreeCharacters`, `shortDocumentIsFullyMasked`), `PublicCertificateViewTest` (`exposesOnlyWhitelistedFields` comparando con la lista de campos), `PublicVerificationRateLimiterTest` (`blocksAfterCapacity`, `missesConsumeMoreTokens`, `refillsOverTime` con reloj fijo).
Integración (MockMvc): `PublicVerificationControllerTest` (`validCertificateReturnsPublicView`, `revokedCertificateReturnsRevokedWithoutReason`, `unknownMalformedAndWrongLengthCodesReturnIdenticalResponses`, `lowercaseHyphenatedCodeIsAccepted`, `responseIsNotCacheable`, `rateLimitedIpGets429`, `noAuthenticationRequired`). `AuthorizationMatrixTest` con la fila nueva.

## 10. Verificación

- [ ] Con un certificado emitido en 21.1, `curl` sin token a la URL del QR devuelve el JSON esperado.
- [ ] Comparar a mano (diff) las respuestas de un código inexistente y de uno malformado: idénticas byte a byte.
- [ ] CI local completo.
- [ ] A verificar al desplegar: pregunta 11 del plan (default aceptado, `server.forward-headers-strategy` detrás del proxy).
