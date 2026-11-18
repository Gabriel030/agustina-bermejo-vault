---
proyecto: agustina-bermejo-app
tipo: fase de implementación
estado: diseñada
---

# Fase 20.2 — Puerto y adaptador AFIP (WSAA + WSFEv1)

Parte de [[Plan de implementación - Factura electrónica AFIP]] (investigación AFIP, decisiones y convenciones en el plan).

## Depende de

[[Fase 20.1 - Modelo fiscal y configuración por instituto]] (`FiscalSettings` con certificado y ambiente). **Sin resolver al terminar:** nada llama todavía al puerto desde billing (20.3). Moneda extranjera quedó resuelta en el plan (pregunta 1): esta fase la soporta en el contrato; queda abierto con Gabriel cómo se cobra el USD, que define `settledInSameCurrency`.

## Flujos (funcional)

Esta fase no tiene flujo de usuario propio; entrega la capacidad de **pedir un CAE** y de **probar la conexión** (botón "Probar conexión con AFIP" de 20.4, que llama a `POST /fiscal/settings/test`, Director).

Criterios de aceptación:
- Dado un certificado válido en homologación, cuando se prueba la conexión, entonces responde `{ ok: true, lastAuthorizedNumber }` (usa `FECompUltimoAutorizado`).
- Dado un ticket WSAA vigente, cuando se piden dos CAE seguidos, entonces se hace **un solo** `LoginCms`.
- Dado que AFIP no responde (timeout) tras enviar `FECAESolicitar`, cuando se reintenta, entonces primero consulta `FECompConsultar` y, si el comprobante ya existe con los mismos datos, devuelve su CAE sin reenviar.
- Dado que AFIP rechaza (resultado `R`), entonces devuelve `Rejected(observations)` sin lanzar excepción de infraestructura.
- Dado un `VoucherRequest` en USD con `settledInSameCurrency=true`, entonces envía `MonId=DOL`, `CanMisMonExt=S` y **no** envía `MonCotiz`; con `false`, envía `CanMisMonExt=N` y `MonCotiz` obtenido de `FEParamGetCotizacion`.
- Dado un comprobante con `issueDate` fuera de N-10..N+10 del envío o anterior al último comprobante autorizado del tipo, entonces se envía `CbteFch` nulo (hoy) y `FchVtoPago` no es anterior a la fecha efectiva.
- Dada una NC, entonces envía `CbtesAsoc` (tipo, punto de venta, número, CUIT, fecha del original) y nunca `PeriodoAsoc` a la vez.
- Dado el certificado vencido, entonces `FiscalConfigurationException` sin llamar a AFIP.

## Patrón de diseño usado

- **Port/Adapter** (hexagonal solo para lo externo), mismo criterio que Q1 (`PaymentGatewayClient`): el puerto `FiscalAuthorityClient` vive en `billing/fiscal`, los adaptadores en `billing/fiscal/infrastructure/`. Ningún use case conoce SOAP.
- **Adapter** (GoF) sobre el SOAP de AFIP. Tres implementaciones: `AfipFiscalAuthorityClient` (real, homologación y producción según `FiscalSettings.environment`), `FakeFiscalAuthorityClient` (tests y perfil local: numeración en memoria, CAE ficticio).
- **Proxy con caché** para el ticket WSAA (`WsaaTicketProvider`): guarda token y sign hasta unos minutos antes de vencer; un lock evita pedir dos tickets a la vez.
- **Idempotencia por consulta previa**, no por clave: AFIP no tiene idempotency key; la clave es (punto de venta, tipo, número).

## Contrato

```java
public interface FiscalAuthorityClient {
    long lastAuthorizedNumber(FiscalSettings settings, VoucherType type);
    AuthorizationResult authorize(FiscalSettings settings, VoucherRequest request);
    Optional<AuthorizedVoucher> findAuthorized(FiscalSettings settings, VoucherType type, long number);
    ExchangeRate officialExchangeRate(FiscalSettings settings, Currency currency, LocalDate date);
    List<ReceiverTaxCondition> receiverTaxConditions(FiscalSettings settings);
}
sealed interface AuthorizationResult permits Authorized, Rejected {}
record Authorized(String cae, LocalDate caeExpiresAt, long number, LocalDate issueDate, Optional<BigDecimal> exchangeRate) {}
record Rejected(List<String> observations) {}
record VoucherRequest(VoucherType type, long number, LocalDate issueDate, FiscalReceiver receiver,
    Money netAmount, Money vatAmount, Money exemptAmount, Money total, List<VatRate> vatRates,
    LocalDate serviceFrom, LocalDate serviceTo, LocalDate paymentDue, Integer receiverTaxConditionId,
    Optional<AssociatedVoucher> associated, Currency currency, boolean settledInSameCurrency, Optional<BigDecimal> exchangeRate) {}
```

`VoucherType`: `INVOICE_A(1)`, `DEBIT_NOTE_A(2)`, `CREDIT_NOTE_A(3)`, `INVOICE_B(6)`, `DEBIT_NOTE_B(7)`, `CREDIT_NOTE_B(8)`, `INVOICE_C(11)`, `DEBIT_NOTE_C(12)`, `CREDIT_NOTE_C(13)` (las ND se declaran por completitud; ninguna fase las emite) (validar códigos contra `FEParamGetTiposCbte`).

Errores: `FiscalAuthorityUnavailableException` (timeout o 5xx: reintentable), `FiscalConfigurationException` (certificado, CUIT, punto de venta no habilitado: no reintentable hasta que se corrija).

## Servicios

- `WsaaTicketProvider.ticketFor(settings)`: arma el TRA (servicio `wsfe`, vigencia), lo firma como CMS con BouncyCastle, llama a `LoginCms` y cachea.
- Adaptador real: `FECompUltimoAutorizado`, `FECAESolicitar` (mapea `Resultado`, `Observaciones` y `Errors`), `FECompConsultar`, `FEParamGetCondicionIvaReceptor`, `FEParamGetCotizacion`. Mapeo de códigos de error a excepciones: 10246/10242/10243 y 10119/10038/10240 son `Rejected` con observación (dato mal armado, no reintentable sin cambio); 10016 (fecha o número) dispara releer `FECompUltimoAutorizado` y reintentar una vez. Endpoints por ambiente en propiedades (`afip.wsaa.url.*`, `afip.wsfe.url.*`): homologación `wsaahomo.afip.gov.ar` y `wswhomo.afip.gov.ar/wsfev1/service.asmx`; producción `wsaa.afip.gov.ar` y `servicios1.afip.gov.ar/wsfev1/service.asmx` (confirmar contra el manual). Timeouts de conexión y lectura explícitos (por ejemplo 5 s y 30 s).
- Cliente SOAP: generar stubs desde el WSDL (por ejemplo `wsimport`/JAX-WS) dentro de `infrastructure`, o llamadas HTTP con plantillas; decidir en la implementación, pero sin exponer los tipos generados.

## Repositorios / excepciones / migración

Sin tablas nuevas (el caché del ticket es en memoria; con varias instancias, cada una pide el suyo, aceptable porque AFIP permite un ticket por servicio y CUIT: **riesgo**, si se escala horizontalmente (Q10) mover el ticket a una tabla `fiscal_access_ticket`). Dependencias nuevas en el pom: BouncyCastle (`bcpkix`), cliente SOAP.

## Tests

Contrato del adaptador con respuestas SOAP grabadas (incluye USD con `CanMisMonExt=S`, NC con `CbtesAsoc`, error 10246 y fecha fuera de ventana) (homologación): autorizado, rechazado con observaciones, `Errors` por CUIT no habilitado, timeout. `WsaaTicketProviderTest`: reutiliza ticket, renueva al vencer, un solo login con dos hilos concurrentes. `FakeFiscalAuthorityClientTest`: numeración correlativa. ArchUnit: nada de SOAP ni `org.bouncycastle` fuera de `infrastructure`.

## Verificación

Con un certificado de homologación real: probar conexión, emitir una factura C de prueba y verificarla con `FECompConsultar`; correr dos emisiones y confirmar un solo `LoginCms` en el log; cortar la red a mitad y confirmar que el reintento no duplica.
