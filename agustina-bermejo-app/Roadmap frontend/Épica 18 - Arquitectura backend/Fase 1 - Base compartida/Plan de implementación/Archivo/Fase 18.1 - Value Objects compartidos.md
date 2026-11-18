---
proyecto: agustina-bermejo-app
tipo: spec de fase
estado: diseñada, no implementada
---

> [!warning] Archivada (7-oct-2026): fase mergeada, es historia; las reglas de negocio viven en el Registro. Vigente: [[Plan de implementación - Base compartida]], [[Registro de decisiones de facturación]]

# Fase 18.1 — Value Objects compartidos

Parte de [[Plan de implementación - Base compartida]]. Leer también sus "Convenciones
compartidas".

## Depende de

- Nada. Es la primera fase y no toca ningún campo existente: solo agrega tipos nuevos en
  `shared/domain` con su persistencia y su JSON, y tests.
- **Queda sin resolver al terminar:** ningún campo del sistema usa todavía estos tipos. La
  migración ocurre en 18.4 (billing), 18.5 (precios, asistencia, períodos), 18.6 (notas) y
  18.7 (email). `Grade` **no** entra acá: depende de las preguntas abiertas del plan.

## Qué resuelve (funcional)

Hoy un número suelto no dice qué es. `BigDecimal amount` no dice en qué moneda está. Un
`Double` de porcentaje puede venir como 25 o como 0,25 según quién lo calculó, y el front
adivina (`SeccionAsistencia.jsx:105` hace `rawMax > 1 ? rawMax / 100 : rawMax`). Una
política de mora acepta 10 pensando en 10% y explota recién en el job nocturno. Esta fase
crea los tipos que hacen imposible esa confusión: si un valor existe, es válido, y dice
cómo usarlo.

Criterios de aceptación:

- Dado un monto sin moneda, cuando se intenta construir un `Money`, entonces falla.
- Dados dos `Money` en monedas distintas, cuando se suman o restan, entonces falla con
  `CurrencyMismatchException`.
- Dado `Money` de 100,005 ARS, cuando se construye, entonces queda en 100,01 (`HALF_UP`).
- Dado el porcentaje 25 en puntos, cuando se construye con `Percentage.ofPoints`, entonces
  es igual a `Percentage.ofFraction(0.25)`.
- Dado un valor fuera de 0 a 100 en puntos (o de 0 a 1 en fracción), cuando se construye
  un `Percentage`, entonces falla con `InvalidPercentageException`.
- Dado un ajuste nominal de 5.000 ARS sobre una base de 48.000 ARS, cuando se aplica,
  entonces da 5.000 ARS. Dado uno proporcional de 10%, da 4.800 ARS.
- Dado un ajuste nominal en una moneda distinta de la base, cuando se aplica, entonces
  falla.
- Dado un rango de fechas con fin anterior al inicio, cuando se construye un `DateRange`,
  entonces falla.
- Dado `" Ana.Perez@Mail.com "`, cuando se construye un `EmailAddress`, entonces su valor
  es `ana.perez@mail.com`. Dado un texto sin `@`, falla.
- Dado un `Money` serializado a JSON, entonces es `{ "amount": "48000.00", "currency": "ARS" }`.
  Dado ese JSON, se deserializa al mismo `Money`.

## Patrón de diseño usado

- **Value Object (DDD táctico).** Inmutables (`record`), igualdad por valor, validación en
  el constructor compacto. Resuelve la "obsesión por primitivos": el tipo lleva la regla,
  no el código que lo usa.
- **Sealed interface como tipo suma** para `MonetaryAdjustment` (`Nominal | Proportional`).
  Reemplaza a `billing/entity/MonetaryAdjustmentValue`, que ya usa este patrón pero con
  `BigDecimal` adentro. Quien lo consume hace un `switch` exhaustivo y el compilador avisa
  si falta un caso. Hoy `ScholarshipResponse:16` y `PromotionBenefitResponse:12` lo desarman
  con `instanceof` y casteo.
- **Factory methods con nombre** (`ofPoints`, `ofFraction`, `ratio`) en vez de un
  constructor ambiguo: la escala de entrada queda escrita en la llamada.

## Tipos y contrato

Paquete `com.red_escuela.backend.shared.domain`.

```java
public enum Currency { ARS }

public record Money(BigDecimal amount, Currency currency) {
    private static final int SCALE = 2;
    public Money {
        Objects.requireNonNull(amount);
        Objects.requireNonNull(currency);
        amount = amount.setScale(SCALE, RoundingMode.HALF_UP);
    }
    public static Money of(BigDecimal amount, Currency currency) { return new Money(amount, currency); }
    public static Money zero(Currency currency) { return new Money(BigDecimal.ZERO, currency); }
    public Money plus(Money other) { requireSameCurrency(other); return new Money(amount.add(other.amount), currency); }
    public Money minus(Money other) { requireSameCurrency(other); return new Money(amount.subtract(other.amount), currency); }
    public Money times(Percentage rate) { return new Money(amount.multiply(rate.fraction()), currency); }
    public boolean isNegative() { return amount.signum() < 0; }
    public boolean isZero() { return amount.signum() == 0; }
    public boolean isGreaterThan(Money other) { requireSameCurrency(other); return amount.compareTo(other.amount) > 0; }
}

public record Percentage(BigDecimal fraction) {
    private static final int SCALE = 6;
    public Percentage {
        Objects.requireNonNull(fraction);
        if (fraction.signum() < 0 || fraction.compareTo(BigDecimal.ONE) > 0) {
            throw new InvalidPercentageException(fraction);
        }
        fraction = fraction.setScale(SCALE, RoundingMode.HALF_UP);
    }
    public static Percentage ofFraction(BigDecimal fraction) { return new Percentage(fraction); }
    public static Percentage ofPoints(BigDecimal points) { return new Percentage(points.movePointLeft(2)); }
    public static Percentage ratio(long part, long total) { ... }
    public BigDecimal points() { return fraction.movePointRight(2).setScale(2, RoundingMode.HALF_UP); }
    public boolean exceeds(Percentage other) { return fraction.compareTo(other.fraction) > 0; }
}

public sealed interface MonetaryAdjustment {
    Money applyTo(Money base);
    record Nominal(Money amount) implements MonetaryAdjustment { ... }
    record Proportional(Percentage rate) implements MonetaryAdjustment { ... }
}

public record DateRange(LocalDate start, LocalDate end) {
    public DateRange { ... }
    public boolean contains(LocalDate date) { ... }
    public boolean overlaps(DateRange other) { ... }
}

public record EmailAddress(String value) {
    public EmailAddress { ... }
}
```

Reglas que el implementador tiene que respetar:
- `Percentage.ratio(part, total)` con `total == 0` no devuelve 0 ni NaN: el que llama decide
  qué significa "sin datos". Firma sugerida: `Optional<Percentage> ratio(long, long)`.
- `Nominal` exige un monto no negativo.
- `DateRange` sin nulos. Un rango abierto ("desde tal fecha") no es un `DateRange`: si
  aparece el caso, se modela aparte, no con `end == null`.
- `DateRange` con `LocalDateTime` (la ventana de inscripción de `Term` usa `LocalDateTime`):
  decidir en la implementación si se hace genérico o un segundo tipo
  `DateTimeRange`. No forzar `LocalDate` si se pierde información.

## Persistencia (JPA)

Paquete `com.red_escuela.backend.shared.persistence`.

- `Money` como `@Embeddable` con dos columnas: el monto (`numeric(12,2)`, como las
  existentes) y la moneda (`varchar(3)`, código ISO). Cada entidad que lo usa declara el
  nombre de las columnas con `@AttributeOverrides`, para conservar los nombres actuales
  (`amount`, `base_amount`...) y agregar `<campo>_currency`.
- `Percentage` con un `AttributeConverter<Percentage, BigDecimal>` que guarda la fracción
  en `numeric(7,6)`. **Sin** `autoApply`: cada campo lo declara con `@Convert`, para que la
  migración sea explícita campo por campo.
- `EmailAddress` con un `AttributeConverter<EmailAddress, String>`.
- `DateRange` como `@Embeddable` con las dos columnas de fecha.
- `MonetaryAdjustment` se persiste en las columnas `jsonb` existentes (`V43:151`, `V50:5`,
  `V52:25`). El converter nuevo escribe `{"type":"NOMINAL","amount":"5000.00","currency":"ARS"}`
  o `{"type":"PROPORTIONAL","fraction":"0.100000"}`. La migración de los datos existentes
  es de la Fase 18.4, no de esta.

## Serialización (Jackson)

- `Money` → `{ "amount": "48000.00", "currency": "ARS" }`, con `amount` como string.
- `Percentage` → número en puntos (`87.5`). Solo se serializa dentro de campos cuyo nombre
  termina en `Percent`; eso lo controla la regla de ArchUnit de la Fase 18.9, no Jackson.
- `EmailAddress` → string.
- `MonetaryAdjustment` → `{ "type": "NOMINAL", "amount": {...} }` o
  `{ "type": "PROPORTIONAL", "ratePercent": 10 }`.
- Implementar con `@JsonValue`/`@JsonCreator` en los records cuando alcance, o con un
  `Module` registrado en un `@Configuration` de `shared`. No usar `ObjectMapper` estático
  (hoy `MonetaryAdjustmentValueConverter` tiene uno).

## Excepciones

En `shared.domain`: `InvalidPercentageException`, `CurrencyMismatchException`,
`InvalidDateRangeException`, `InvalidEmailAddressException`. Si la Fase 18.2 ya está
mergeada, extienden `BadRequestException`. Si no, se registran en
`GlobalExceptionHandler` como 400 con `ErrorCodeResponse`.

## Migración

Ninguna.

## Tests

Unitarios puros, sin Spring, en `src/test/java/.../shared/domain/`:
- `MoneyTest`: redondeo `HALF_UP` (100,005 → 100,01; 100,004 → 100,00), suma y resta en
  la misma moneda, falla con moneda distinta, `times(Percentage)` redondea por línea,
  nulos rechazados.
- `PercentageTest`: `ofPoints(25)` igual a `ofFraction(0.25)`, límites 0 y 100 válidos,
  -0,01 y 100,01 inválidos, `ratio(1, 3)` y `ratio(x, 0)` vacío, `points()` con 2
  decimales.
- `MonetaryAdjustmentTest`: nominal, proporcional, moneda distinta. Portar los casos de
  `MonetaryAdjustmentValueTest`.
- `DateRangeTest`, `EmailAddressTest`: válidos, inválidos, normalización.
- `MoneyJsonTest`, `MonetaryAdjustmentJsonTest`: ida y vuelta con el `ObjectMapper` de
  Spring (`@JsonTest`).
- Un test de integración mínimo con una entidad de test (en `src/test`) que persista y lea
  un `Money` y un `Percentage`, para validar `@Embeddable` y el converter contra Postgres.

## Verificación

- [ ] `./mvnw -f backend/pom.xml verify` en verde.
- [ ] `shared/domain` no importa nada de `com.red_escuela.backend.<feature>`
      (`grep -r "backend\.\(billing\|identity\|...\)" shared/` vacío).
- [ ] Ningún archivo fuera de `shared/` y de los tests cambió.
