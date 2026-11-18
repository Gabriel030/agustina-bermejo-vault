# Mini-spec - D-510 tope del comprobante pendiente

Decisión: D-510 (precisa D-490). Respuestas de Gabriel del 31-oct-2026.

## Reglas
- Un comprobante de transferencia en PENDING_REVIEW deja de proteger a los 10 días hábiles de la subida. Se cuentan los días hábiles posteriores a la fecha de subida (subido en fin de semana o feriado cuenta desde el próximo día hábil). Con 10 o menos protege; con 11 o más no protege.
- Fecha de referencia en el corte: la fecha de corte (último día del mes), no el día 1 ni el día de ejecución. Es reproducible (D-490). En recordatorios, la fecha de negocio; en contactos de mora, la fecha consultada.
- Al vencer el tope no cambia ningún estado: el comprobante sigue PENDING_REVIEW y la factura PAYMENT_UNDER_REVIEW; no hay evento nuevo ni cambio de máquina de estados. Solo deja de proteger.
- Efectos: (1) el corte cuenta la cuota como vencida e impaga; (2) deja de suprimir recordatorios (la factura se informa como PENDING y receipt_under_review en falso); (3) vuelve a contar en la lista de contactos de mora y en el resumen post-baja.
- Configuración: campo pendingReceiptProtectionBusinessDays dentro de LatePaymentTerms, por vigencia, default 10, mínimo 1, sin pantalla (la pantalla queda para una fase de front con mockup). Las versiones existentes se migran con 10 (V164).

## Paquetes
- (a) Implementado: BusinessDayCalendar.nthBusinessDayOnOrBefore, campo y migración, ajuste del corte, recordatorios, contactos de mora y resumen post-baja.
- (b) Pendiente: aviso nocturno a ADMINISTRATIVO (topic nuevo solo ADMINISTRATIVO, una vez por comprobante, idempotente) el día hábil 11, enchufado al paso nocturno existente (D-449). Tocará NotificationTopic y el job nocturno.

## Tests (todos con @Tag("D-510"))
Bordes 10 y 11 días hábiles, subida en sábado, feriado, tope configurado en 3, recordatorios, contactos y resumen post-baja con MutableClock.
