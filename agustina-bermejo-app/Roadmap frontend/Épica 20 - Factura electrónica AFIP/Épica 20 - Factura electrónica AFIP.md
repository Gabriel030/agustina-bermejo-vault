---
proyecto: agustina-bermejo-app
tipo: índice de épica
estado: spec escrita (plan + 4 fases), no implementada
---

# Épica 20 — Factura electrónica AFIP

Decisión de Gabriel (3 de octubre de 2026): **se va a implementar**. Hoy no existe nada:
billing emite facturas internas (`Invoice`) que no son comprobantes fiscales.

Spec escrita el 3 de octubre de 2026: [[Plan de implementación - Factura electrónica AFIP]] (4 fases: 20.1 modelo fiscal y configuración, 20.2 puerto y adaptador AFIP, 20.3 emisión al cobrar y notas de crédito, 20.4 front y PDF). **Quedan 10 preguntas abiertas** en el plan, la principal la facturación de cobros en USD.

## Qué se definió (ver el plan)

- Tipo de comprobante según la condición fiscal del instituto y del alumno o responsable
  de pago (A, B, C), y quién figura como receptor (alumno, padre o madre, empresa).
- Momento de emisión: al generar la cuota, al cobrarla o a pedido.
- Notas de crédito fiscales vinculadas a las notas de crédito internas de billing.
- Integración con los web services de AFIP (WSAA para autenticación, WSFE para
  facturación electrónica): certificado y CAE.
- Configuración **por instituto** (CUIT, certificado, punto de venta), alineada con
  [[Épica 19 - Venta multi-instituto]].
- Que sea un módulo **apagable** por instituto, según el modelo de módulos activables de
  la Épica 19.

## Dependencias

- [[Épica 18 - Arquitectura backend]]: `Money` con moneda explícita (Fase 1) y billing
  aislado como módulo (Fase 3). La integración con AFIP va como **puerto y adaptador**,
  igual que Mercado Pago ([[Plan de implementación - Calidad transversal|Q1]]).
- [[Épica 19 - Venta multi-instituto]]: configuración por instituto.
