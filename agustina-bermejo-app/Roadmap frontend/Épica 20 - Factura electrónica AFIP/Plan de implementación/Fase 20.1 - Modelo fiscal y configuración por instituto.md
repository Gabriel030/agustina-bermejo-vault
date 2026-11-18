---
proyecto: agustina-bermejo-app
tipo: fase de implementación
estado: diseñada
---

# Fase 20.1 — Modelo fiscal y configuración por instituto

Parte de [[Plan de implementación - Factura electrónica AFIP]] (contexto verificado y decisiones en el plan).

## Depende de

- Épica 19: `module_entitlement`, `@RequiresModule` y rol `PLATFORM_ADMIN`. Si todavía no existen, esta fase crea solo la fila `fiscal-invoicing` y un guard mínimo, y se alinea cuando 19 mergee.
- Nada de las otras fases. **Queda sin resolver al terminar:** hablar con AFIP (20.2), emitir (20.3), pantallas (20.4, salvo lo mínimo para cargar datos).

## Flujos (funcional)

- **Configuración fiscal** (rol Director): carga CUIT, razón social, condición (`MONOTRIBUTO`, `RESPONSABLE_INSCRIPTO`, `EXENTO`), domicilio fiscal, punto de venta, fecha de inicio de actividades, ambiente (`HOMOLOGATION`/`PRODUCTION`), y sube certificado y clave. El módulo habilitado por `PLATFORM_ADMIN`.
- **Responsable de pago** (Administrativo/Director, en el perfil del alumno): por defecto el alumno (receptor con DNI). Se puede cargar uno distinto: `PERSON` (padre o madre, con DNI) o `COMPANY` (CUIT, razón social, condición IVA, domicilio).
- **Leyenda de oficialidad y corte** (RG 5866): el Director carga `officialIncorporationNote` (texto con el que el establecimiento indica su incorporación a la enseñanza oficial, que va en el comprobante) y `fiscalStartDate` (fecha desde la que se factura; los cobros anteriores no generan documento, pregunta 5 del plan).
- **Oferta oficial**: carreras y cursos tienen `official` (carrera por defecto `true`, curso por defecto `false`; ambos editables).

Criterios de aceptación:
- Dado el módulo apagado, cuando se llama a `/fiscal/*`, entonces 404.
- Dado CUIT inválido (dígito verificador), cuando se guarda, entonces 400 `InvalidTaxIdException`.
- Dado el certificado cargado, cuando se pide la configuración, entonces la respuesta tiene `certificateExpiresAt` y `hasCertificate=true`, y nunca la clave ni el certificado.
- Dado un alumno sin responsable cargado, cuando se resuelve el receptor, entonces es el alumno con DNI (`DocTipo 96`).
- Dado un responsable `COMPANY` sin condición IVA, cuando se guarda, entonces 400.
- Dado un curso nuevo sin indicar `official`, entonces queda `false`.
- Dada `taxCondition` `EXENTO` o `MONOTRIBUTO`, entonces la configuración no admite alícuota ni líneas gravadas (se valida en 20.3); `RESPONSABLE_INSCRIPTO` es la condición para institutos con oferta oficial y no oficial a la vez.
- Dado `fiscalStartDate` vacío, entonces 400; es obligatorio para activar el módulo.
- Dado un responsable de pago con `taxCondition`, entonces se guarda el código de condición IVA de AFIP asociado (1 RI, 4 Exento, 5 Consumidor Final, 6 Monotributo, 13 Monotributista Social, 15 No Alcanzado).

## Patrón de diseño usado

- **Value Object** `TaxId` (CUIT con dígito verificador, normalizado a 11 dígitos), igual criterio que `EmailAddress` (Fase 18.1): inmutable, valida al construirse, converter JPA.
- **Port/Adapter** para el cifrado: puerto `SecretCipher` con adaptador AES-GCM; ningún use case toca la clave maestra.
- **Null Object** para el módulo apagado: guard `RequiresModule` de la Épica 19 (se reutiliza tal cual).

## Entidades y contrato

- `FiscalSettings` (singleton por instituto, `billing/fiscal/entity`): `taxId`, `legalName`, `taxCondition`, `fiscalAddress` (`Address`), `salesPoint` (int), `activityStartDate`, `fiscalStartDate`, `officialIncorporationNote`, `environment`, `certificatePem` y `privateKeyPem` (cifrados, nunca en DTO), `certificateExpiresAt`, `updatedAt`, `updatedBy`.
- `PaymentResponsible` (1:0..1 con `Student`): `kind` (`PERSON`/`COMPANY`), `taxId` (nullable para PERSON, usa DNI), `dni`, `legalName`, `taxCondition` (`RESPONSABLE_INSCRIPTO`, `MONOTRIBUTO`, `EXENTO`, `CONSUMIDOR_FINAL`; mapeo a `CondicionIVAReceptorId` en `ReceiverTaxConditionCode`), `fiscalAddress`.
- `Program.official` y `Course.official` (boolean, no nulo).
- Endpoints (todos con guard del módulo): `GET/PUT /fiscal/settings` (Director), `PUT /fiscal/settings/certificate` (multipart: certificado y clave), `GET/PUT/DELETE /students/{id}/payment-responsible` (Administrativo, Director), `PATCH` de `official` dentro de los DTO existentes de carrera y curso (el campo `official` va en `Create/Update...Request` y en la respuesta).

## Servicios (firmas)

- `ResolveReceiverUseCase.resolve(Student) → FiscalReceiver(docType, docNumber, name, taxCondition, address)`: responsable si existe; si no, el alumno con DNI como `CONSUMIDOR_FINAL`.
- `UpdateFiscalSettingsUseCase`, `UploadFiscalCertificateUseCase` (valida que el par certificado y clave coincidan y lee `notAfter`), `SetPaymentResponsibleUseCase`.

## Repositorios y excepciones

`FiscalSettingsRepository`, `PaymentResponsibleRepository`. `InvalidTaxIdException` (BadRequest), `InvalidCertificateException` (BadRequest), `FiscalSettingsNotFoundException` (NotFound).

## Migración (siguiente V libre)

```sql
CREATE TABLE fiscal_settings (
  id BIGSERIAL PRIMARY KEY, tax_id VARCHAR(11) NOT NULL, legal_name VARCHAR(200) NOT NULL,
  tax_condition VARCHAR(30) NOT NULL, fiscal_address_id BIGINT REFERENCES address(id),
  sales_point INT NOT NULL, activity_start_date DATE NOT NULL, fiscal_start_date DATE NOT NULL, official_incorporation_note VARCHAR(300), environment VARCHAR(20) NOT NULL,
  certificate_pem TEXT, private_key_pem TEXT, certificate_expires_at TIMESTAMP,
  updated_at TIMESTAMP NOT NULL, updated_by_id BIGINT REFERENCES person(id));
CREATE TABLE payment_responsible (
  id BIGSERIAL PRIMARY KEY, student_id BIGINT NOT NULL UNIQUE REFERENCES student(id),
  kind VARCHAR(10) NOT NULL, tax_id VARCHAR(11), dni VARCHAR(20), legal_name VARCHAR(200) NOT NULL,
  tax_condition VARCHAR(30) NOT NULL, fiscal_address_id BIGINT REFERENCES address(id));
ALTER TABLE program ADD COLUMN official BOOLEAN NOT NULL DEFAULT TRUE;
ALTER TABLE course ADD COLUMN official BOOLEAN NOT NULL DEFAULT FALSE;
INSERT INTO module_entitlement ... -- solo si 19 ya creó la tabla; si no, queda para su fase
```

## Tests

Unitarios: `TaxIdTest` (válidos, inválidos, normaliza guiones), `SecretCipherTest` (ida y vuelta, IV distinto por cifrado, falla con clave errónea). Integración: guard apagado devuelve 404; `PUT certificate` con par inválido da 400; `ResolveReceiver` con y sin responsable (`ReceiverTaxConditionCode` correcto para cada condición); `fiscalStartDate` obligatorio; persistencia de `official`; la respuesta nunca contiene la clave (aserción sobre el JSON).

## Verificación

`./mvnw verify`; cargar configuración y certificado de homologación a mano; revisar en base que `private_key_pem` no es legible; Flyway aplica desde cero.
