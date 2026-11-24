---
proyecto: agustina-bermejo-app
tipo: tablero de control
fecha: 2026-11-24
estado: comparación 14-nov vs 24-nov calculada por una sesión de análisis (provisoria); desde ahora el tablero vivo es el Issue «Tablero de épicas» de GitHub
---

# Tablero de control (24-nov): avance del 14-nov y de hoy

Copia para ver en el celular: https://claude.ai/artifact/Dzu3wXpnAzzMjPgrasVGEu (privada).

Base 14-nov: la del [[Tablero de control]]. Hoy: 420 PRs mergeados a develop desde el 14-nov (desde #900; #868 a #899 se asumen ya contados) más Issues cerrados. Un paquete cuenta como hecho solo con PR mergeado o Issue cerrado. **No se verificó contra el código de `origin/develop` ni contra `contracts/openapi.json`**: los totales ampliados son una estimación a partir de las specs nuevas, no un dato oficial. sv = sin verificar.

| Épica | % 14-nov | % hoy | Δ | Paquetes hoy/total | Falta | Notas |
|---|---:|---:|---:|---|---|---|
| E33 Base de datos | 0 | 83 | +83 | 5/6 | 33.6 (#975 abierto) | total inferido (sv) |
| E21 Certificados | 27 | 93 | +66 | 13/14 | F5; #1083 abierto | total 11 a 14 (+#1081, #1102, firmantes) |
| E26 Restyling B | 32 | 78 | +46 | 25/32 | 26-B P7 a P12, #1317 | total 19 a 32 (+5 pilotos, +8 de 26-D). A base constante: 63 % |
| E31 HTTP | 0 | 33 | +33 | 1/3 | 31.1 (#964), #1311 | total estimado (sv) |
| E2 Alumno | 40 | 64 | +24 | 7/11 | 2.4a, 2.4b, #1233, #1193 | total 5 a 11 |
| E22 Transacciones | 47 | 67 | +20 | 10/15 | 22.10, 22.11b, 22.12 a 22.14 | #1147 abierto (sv) |
| E24 Seguridad | 62 | 82 | +20 | 9/11 | 24.6 pentest (#1199 abierto) | total 8 a 11 (G7, F6, S3), sv |
| E29 Producción | 44 | 62 | +18 | 44/71 | D8, D11, D12, D13, G7 y el resto | el 44 % publicado el 14-nov no coincide con 30/71 = 42 % |
| E28 Mejoras de flujos | 73 | 91 | +18 | 10/11 | 1 sin identificar | sv |
| E5 Integraciones | 75 | 88 | +13 | 7/8 | WhatsApp (#995) | |
| E10 Gestión académica | 88 | 100 | +12 | 8/8 | nada | sv: se asume que #1088 es el 10.0 |
| E19 Multi-instituto | 55 | 64 | +9 | 7/11 | E19-05, 06, 10, 11 | #1223 podría ser 05 (no contado) |
| E25 Rendimiento | 21 | 30 | +9 | 6/20 | P0, P2, P7, A5 k6 | total 19 a 20, sv |
| E18 Arquitectura backend | 81 | 84 | +3 | 144/172 | Calidad, Dominio rico, Programa y Curso | recuento aproximado (sv) |
| E23 Certificado regular y constancias | 71 | 55 | -16 | 6/11 | 23.3 (#1075 abierto), #1103, #1104, #1106, #1211 | total 7 a 11 por constancias nuevas. A base constante: 86 % |
| Roles y permisos #1108 | n/d | ~74 | nueva | ~31/42 | ~11 rebanadas | sv; no estaba en la base |

Sin cambio: E1, E4, E6, E9 en 100 %. E3 83 % (sv). E7 75 % (sv). E17 50 %. E27 78 % (sv). E20 y E12 a E16 en 0 %. E30 CSP 0 % (ningún PR; se levantó la espera de #919). E32 0 % (inventario #966 mergeado). E8 descartada.

Top 5 por variación: E33 (+83), E21 (+66), E26 (+46), E31 (+33), E2 (+24).

## Estado vivo
Desde el 24-nov el tablero vivo es el Issue «Tablero de épicas» de GitHub, que se actualiza con cada PR mergeado por etiqueta `epic:<id>` (PR del worker `feature/epic-board`). Esta nota es una copia de referencia.
