---
proyecto: agustina-bermejo-app
tipo: registro de permisos delegados
fecha: 2026-11-21
decidido por: Gabriel
---

# Permisos que Gabriel delegó al Coordinador

## Etiquetas de contrato en PRs
- El Coordinador puede poner la etiqueta `contract-break-approved` en los PRs de la célula cuando el diff de contrato esté verificado y corresponda a lo que Gabriel decidió (21-nov-2026, instrucción directa: "anotate que vos tenés permisos para poner esos tags").
- Primer uso: #1151 (G2b, permisos sensibles), cuyo único cambio de contrato es el valor `PERMISSION_SENSITIVE_CHANGED` en el enum de acciones de auditoría.

## Condiciones que me impongo
1. Verifico el diff de `contracts/openapi.json` antes de poner la etiqueta; si rompe algo (campo quitado, `required` nuevo, método quitado), no la pongo y se lo llevo a Gabriel.
2. Le informo a Gabriel cada vez que la pongo, con el PR y qué cambia.
3. Los líderes me piden la etiqueta por mensaje; ellos no la ponen ni la rodean con el clasificador.

## Qué NO está delegado (sigue siendo de Gabriel)
- Aprobar permisos del clasificador en la sesión de cada worker o líder (los contesta él en esa sesión).
- Commit y push propios del Coordinador: requieren su aprobación explícita (el vault fue autorizado por él caso a caso).
- Mergear: lo hacen los líderes dentro de su dominio delegado.
