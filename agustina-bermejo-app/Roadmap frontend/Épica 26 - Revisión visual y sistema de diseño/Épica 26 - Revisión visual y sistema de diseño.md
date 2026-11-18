# Épica 26 - Revisión visual y sistema de diseño

**Estado (actualizado 17-nov-2026): en curso. Mergeado: 26-A completo (tokens, primitivos, shell de la dirección B, default a B, P1 a P6: PR #759, #761, #768, #772) y 26-B parcial (REUSE-A #774, REUSE-B #775). Falta: 26-C pantallas piloto por rol con mockup aprobado, 26-D migración y retiro de MeshBackground, 26-E accesibilidad. Prioridad 17-nov: después de la deuda de rendimiento y seguridad (Épicas 33, 31, 32, 24, 30).** (Texto original: borrador, sin aprobar.) Fecha: 2026-11-04. Origen: Gabriel dice que el diseño actual (Vidrio Líquido 2.0) "no parece profesional ni fluido", que el degradé de fondo no va y que hay bordes cuadrados junto a otros muy redondeados.
Nota hermana: [[Direcciones visuales propuestas]]. Artifact comparativo: https://claude.ai/artifact/DgQGXyrJoxAPXSvRfWrdAw

## 1. Objetivo
Reemplazar Vidrio Líquido 2.0 por un sistema visual plano, coherente y sobrio, con una escala de radios única, sombras suaves, jerarquía tipográfica clara y movimiento discreto, aplicado de forma gradual sin frenar las demás épicas.

## 2. Benchmark
"La UM" es ambigua. Se midieron las tres candidatas (computed styles en el navegador, 4-nov). No pude confirmar cuál es; **la más probable es Universidad de Mendoza (um.edu.ar)**. Morón y Montevideo también se titulan "UM". Preguntar a Gabriel.

| Fuente | Qué hacen (medido) | Qué tomamos |
|---|---|---|
| UADE (https://www.uade.edu.ar) | Fondo blanco plano. Bordó #A51C30 en botones, azul marino #002F6C en títulos. Montserrat y Nunito Sans, títulos 700-900. Botones radio 2px con sombra Material tenue. Cards radio 18px con sombra suave (0 10px 26px, 5%). Densidad alta. | Fondo plano blanco, un solo color institucional fuerte, botones de esquina casi recta, cards con sombra muy suave. |
| UM Mendoza (https://um.edu.ar) | Blanco, texto #333 en Inter 14.4px. Títulos azul #003366 peso 600. Botones y pestañas radio 3-4px. Header con sombra 0 2px 4px (7.5%). Sin degradé en la UI. | Radios chicos (3-4px), tipografía neutra, un azul marino de títulos, sombras casi invisibles. |
| UM Morón (https://www.unimoron.edu.ar) | Blanco, Proxima Nova. Botón cian #66F2FF radio 8px. Cards radio 20px con sombra azulada. | Contraste: radios medios pero consistentes por rol. No copiar el cian saturado. |
| UM Montevideo (https://um.edu.uy) | Blanco, Muli. Botón azul #004D91 radio 3px. Cards radio 5px con sombra amplia y difusa. | Botón azul sobrio, card de radio chico. |
| Material 3 (https://m3.material.io/styles/shape/overview) | Escala de forma: 0, 4, 8, 12, 16, 28 dp y total; cada componente tiene su nivel fijo. | Una escala corta con asignación por componente. |
| Carbon, IBM (https://carbondesignsystem.com) | Radios casi nulos, bordes y capas planas, tablas de datos de 3 densidades (32/40/48). | Tablas con densidad seleccionable, separación por borde en vez de sombra. |
| Atlassian (https://atlassian.design/foundations/tokens/design-tokens) y Fluent 2 (https://fluent2.microsoft.design) | Tokens semánticos (superficie, borde, texto) con modo oscuro por mapeo; radios 2/4/8. | Tokens por rol, no por valor. |
| Linear, Stripe dashboard | Fondos neutros planos, jerarquía por peso y gris, animaciones de 100-200 ms. | Movimiento corto, sin brillos. |

Aclaración de método: UADE, UM y Morón/Montevideo se midieron en vivo. Material, Carbon, Atlassian, Fluent, Linear y Stripe son referencias de conocimiento general; las URLs son las páginas de cada sistema y no re-medí sus valores. Los portales de alumnos de UADE y UM no son públicos (requieren login institucional), por lo que no pude verlos: el análisis cubre solo los sitios públicos. No se copian marcas, logos ni assets, solo principios.

## 3. Diagnóstico del sistema actual
Capturas hechas con el dev server del frontend y el backend simulado (stub de fetch con un usuario DIRECTOR, sin base de datos): login claro, Gestión de personal y legajo en mobile, y modo oscuro. Las capturas quedaron en el panel del navegador; no se guardaron como archivos en la nota.

Hallazgos con referencia a código:
1. **Degradé de fondo.** `frontend/src/components/MeshBackground.jsx:14` y `:18` dibujan dos radial-gradient lila y cian (opacidad 0.4 y 0.35) sobre `--bg1..3` (`frontend/src/theme/tokens.css:13-15`). Es lo que se ve lila-celeste en mobile.
2. **Escala de radios exagerada.** `frontend/src/index.css:66-69` define 12, 16, 22 y 28px. En el DOM del legajo mobile los radios computados fueron solo 22px (14 elementos), 28px (7) y píldora (7): no hay nada intermedio.
3. **Uso inconsistente en el código.** Conteo en `frontend/src/**/*.jsx`: rounded-xl 185, rounded-2xl 93, rounded-lg 80, rounded-full 76, rounded-md 18, rounded-sm 2, rounded-none 2, más valores sueltos como `rounded-[10px]` (4) y `rounded-[4px]`, `rounded-[2px]`. `components/ui/button.jsx:26` usa rounded-xl; `components/ui/input.jsx:15` y `select.jsx:42` usan rounded-lg (22px, que con la altura del campo parece píldora); `components/ui/card.jsx:15` rounded-xl (28px); `components/ui/badge.jsx:8` rounded-4xl.
4. **Tablas sin radio.** `components/ui/table.jsx` no declara ningún radio: las tablas quedan con esquina recta dentro de cards de 28px. Es el origen del contraste "recto / muy redondeado" que ve Gabriel.
5. **Botón primario con degradé y glow.** `components/ui/button.jsx:26`: gradient-to-br de brand a accent-2, sombra de 24px teñida y elevación en hover. Se ve decorativo, no sobrio.
6. **Vidrio translúcido.** `--surface` con alpha 0.7 (tokens.css:18) y 0.55 en oscuro. Obliga a hacks: `--dialog-bg` sólido (tokens.css:49) y celdas sticky que componen gradientes (`index.css:173-211`).
7. **Tipografía por píxeles sueltos.** 574 usos de `text-[Npx]`: 204 de 13px, 152 de 12px, 117 de 11px, 42 de 15px, 41 de 14px. No hay escala nombrada. Encabezados de tabla en 11px (`table.jsx:78`).
8. **Dark mode duplicado.** El bloque `@media (prefers-color-scheme: dark)` (tokens.css:60-86) y `[data-theme='dark']` (tokens.css:87-111) repiten los mismos valores a mano.
9. **Contraste en capturas.** En mobile el título "Gestión de personal" y los enlaces se ven grises sobre el degradé; no medí ratios, solo lo vi en las capturas. Auditarlo en 26.E.
10. **Comentarios de tokens** reconocen retoques de luminosidad por falta de contraste (tokens.css:9-12, 26-31): señal de que el fondo translúcido compite con el texto.

## 4. Principios de diseño propuestos
1. Fondo plano o neutro sutil; cero degradé y cero blur como base.
2. Escala de radios corta y por rol: control (input, botón) chico, contenedor (card, dialog) medio, píldora solo en badges y chips.
3. Superficie sólida, jerarquía por borde y, como máximo, una sombra suave por nivel.
4. Escala tipográfica nombrada (por ejemplo 12/14/16/20/24) en lugar de `text-[Npx]`; peso 600 para títulos.
5. Tablas y formularios primero: la app es de gestión, la densidad y la legibilidad mandan.
6. Movimiento de 120-200 ms, sin brillos ni elevaciones; respetar `prefers-reduced-motion`.
7. Tokens semánticos por rol (superficie, borde, texto, acción), con un solo mapa claro y uno oscuro.
8. Contraste AA medido por token.

## 5. Fases
- **26.A Tokens y fundamentos.** Elegir una de las 3 direcciones (ver [[Direcciones visuales propuestas]]), definir tokens, escala de radios, sombras, tipografía y densidad. Salida: tokens.css nuevo detrás de un flag y documento de sistema. Sin tocar pantallas.
- **26.B Componentes base.** Button, Input, Select, Card, Badge, Dialog, Tabs, Table/DataTable, header y menú. Una página de catálogo para revisar los estados.
- **26.C Pantallas piloto por rol.** Una por rol (alumno, docente, administrativo, director, platform admin) con mockup aprobado antes de codificar, como exige el flujo con ux-advisor.
- **26.D Migración gradual y dark mode.** Pantallas restantes por feature; eliminar MeshBackground, los hacks de sticky y el dark duplicado.
- **26.E Accesibilidad y pruebas visuales.** Contraste AA, foco visible, reduced-motion, pruebas visuales automáticas por componente y por pantalla piloto.

## 6. Riesgos
- Mockups ya aprobados bajo Vidrio Líquido 2.0 quedan desfasados y hay que rehacerlos o marcarlos como superados.
- Deuda de Vidrio Líquido 2.0: 574 tamaños sueltos y cientos de clases `rounded-*` hay que migrarlas; tocan casi todos los archivos de UI y generan conflictos con épicas en curso.
- Mezcla de estilos durante la migración (pantallas viejas y nuevas conviviendo).
- Tests de snapshot o de clases que dependan de nombres de clase actuales.
- Decidir dirección sin ver datos reales en pantalla: validar con una tabla real del piloto.

## 7. Estimación (orientativa, sin medir)
26.A chica (1 paquete), 26.B mediana (2-3 paquetes), 26.C mediana (1 por rol, 5), 26.D grande (varios paquetes por feature, mecánicos), 26.E chica (1-2). Total aproximado: 12 a 16 paquetes de hasta 100k tokens. Se puede adelantar un "cambio rápido" (sacar MeshBackground y unificar radios) dentro de 26.A.

## 8. Decisiones para Gabriel
1. ¿"La UM" es Universidad de Mendoza, Morón o Montevideo?
2. ¿Cuál de las 3 direcciones? Recomendación: ver nota hermana.
3. ¿Se conserva alguna idea de Vidrio Líquido 2.0 (por ejemplo los tabs segmentados o el shimmer del skeleton)?
4. ¿Los mockups aprobados se rehacen todos o solo los de las pantallas piloto?
5. ¿El azul/verde institucional puede inspirarse en el color de la institución real (Agustina Bermejo)? Hoy no hay manual de marca en el repo que yo haya verificado.
6. ¿Se hace el cambio rápido (fondo plano y radios) antes de 26.A completa?

## Decisión (4-nov-2026)
Gabriel eligió la dirección **B · Producto moderno** como base (gris neutro, acento cian, radios 8/12/16, fondo plano). Falta que elija, patrón por patrón, entre las alternativas dentro de B (tabs, carga, botón principal, cards, header, movimiento) antes de la fase 26.A. El cambio rápido (sacar el degradé y unificar radios) se difiere hasta 26.A.

## 9. Épicas relacionadas (4-nov)
- [[Épica 27 - Auditoría de pantallas (descubrimiento)]]: repite el análisis de las 10 notas de `Auditoría de funcionalidades` en el resto de las pantallas.
- [[Épica 28 - Mejoras de flujos (implementación de hallazgos)]]: implementa los hallazgos. Cada pantalla se toca una sola vez: las pantallas nuevas se mockean con dirección B y esperan a 26.A; las mejoras de lógica no.

## Decisión de patrones (4-nov-2026, Gabriel)
Dirección B · Producto moderno, con estas alternativas elegidas: **tabs a** (segmentado deslizante), **carga a** (shimmer), **botón c** (sólido con borde), **cards b** (plana con borde), **header b** (barra plana de ancho completo), **movimiento a** (transiciones actuales). Diagnóstico de Gabriel: el problema es el vidrio (translúcido + degradé de fondo); se elimina. Se conservan tabs segmentados, shimmer y las transiciones actuales. Pendiente: pasar por ux-advisor la combinación elegida y definirla en tokens (26.A) antes de reestilizar pantallas.
