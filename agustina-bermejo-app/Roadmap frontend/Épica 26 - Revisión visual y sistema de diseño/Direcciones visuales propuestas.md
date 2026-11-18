# Direcciones visuales propuestas

**Estado: borrador, sin aprobar.** Parte de [[Épica 26 - Revisión visual y sistema de diseño]].
Comparación visual en claro y oscuro: https://claude.ai/artifact/DgQGXyrJoxAPXSvRfWrdAw

Todas: fondo plano, superficies sólidas, sin degradé ni blur, tablas y formularios con los mismos radios que el resto.

| | A. Institucional sobrio | B. Producto moderno | C. Datos densos |
|---|---|---|---|
| Referencias | UADE, UM Mendoza | Stripe, Linear, Material 3 | Carbon, Atlassian |
| Fondo / superficie | #FFFFFF / #FFFFFF | #F5F6F8 / #FFFFFF | #F2F4F3 / #FFFFFF |
| Encabezado de tabla | #F1F4F8 | #F0F2F5 | #E8ECE9 |
| Borde | #D5DCE6 | #E2E5EB | #CFD6D1 |
| Texto / secundario | #0F1F33 / #4D5B6E | #1A1D29 / #60667A | #14201B / #53625A |
| Acento | #0B4A8F | #0F6E8C | #1D6B4D |
| Radios (control / card / dialog) | 4 / 6 / 8 px | 8 / 12 / 16 px | 2 / 4 / 6 px |
| Badge | 3px | píldora | 2px |
| Sombra | 0 1px 2px, 6% | doble suave | ninguna |
| Tipografía | Public Sans | Manrope (actual) | IBM Plex Sans + Mono en datos |
| Fila de tabla | 40px | 48px | 32px |
| Cercanía a hoy | media | alta | baja |
| Oscuro | fondo #0D1520, acento #7DB4F0 | fondo #12141B, acento #5CC4E0 | fondo #101613, acento #6FD0A0 |

## Ejemplo mínimo (dirección B, valores en variables)
```css
.card{background:#fff;border:1px solid #e2e5eb;border-radius:12px;box-shadow:0 1px 2px rgba(26,29,41,.05),0 6px 16px -8px rgba(26,29,41,.12)}
.btn{background:#0f6e8c;color:#fff;border-radius:8px;padding:9px 16px;font-weight:600}
.in{border:1px solid #e2e5eb;border-radius:8px;padding:9px 12px}
th{background:#f0f2f5;font-size:12px;text-transform:uppercase;padding:13px 12px}
```
Las otras dos direcciones usan el mismo marcado con los valores de la tabla; el HTML completo de las tres está en el Artifact.

## Recomendación
**B** como base con la tabla de **C** como densidad opcional para listados largos. Razón: conserva Manrope y un acento cian cercano al actual (menor costo de migración y menos mockups rehechos), cumple el pedido de fondo plano y radios coherentes, y la densidad compacta se resuelve como variante de tabla. **A** es la opción si Gabriel quiere que se parezca de forma explícita a una universidad tradicional.

## Pendiente
Contraste AA de cada par de tokens (no medido todavía; es parte de 26.E) y revisión de ux-advisor antes de elegir.
