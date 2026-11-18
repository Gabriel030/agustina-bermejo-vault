---
proyecto: agustina-bermejo-app
tipo: investigación
estado: borrador sin validar por contador
---

# Investigación - Tratamiento fiscal de facturación (Argentina)

> [!warning] No es asesoramiento profesional
> Esta nota es una investigación hecha en la web (9 de octubre de 2026) para orientar el diseño del sistema de facturación de la [[Épica 18 - Arquitectura backend]]. No reemplaza a un contador matriculado. Cada respuesta indica su **nivel de certeza**:
> - **Norma citada**: hay texto normativo o un fallo identificado (aunque conviene leer el texto vigente completo).
> - **Práctica habitual**: lo que hacen y recomiendan los profesionales, sin una norma que lo diga de forma expresa.
> - **Incierto**: no se encontró norma ni criterio claro, o las fuentes chocan entre sí.
>
> Todo lo que diga "confirmar con contador" está juntado al final. Si algo de acá choca con el [[Registro de decisiones de facturación]], **no se cambia el registro sin pasar antes por el contador**.

**Normas que más aparecen:** Ley de IVA 23.349 (texto ordenado 1997), RG 1415/2003 (régimen general de comprobantes, sigue vigente con muchas modificaciones), RG 4291/2018 (factura electrónica, texto ordenado), RG 4540/2019 (notas de crédito y débito), RG 5616/2024 (moneda extranjera), RG 5866/2026 (reforma de RG 1415 y RG 4291; derogó la RG 5824/2026). La pregunta mencionaba un reemplazo de la RG 1415: **no lo hay**. La RG 1415 sigue siendo la norma general y supletoria; la RG 4291 regula la emisión electrónica y las reformas de 2026 modifican a las dos.

## Resumen ejecutivo

- **Condición frente al IVA define la letra.** Monotributista o exento emite **Factura C**; responsable inscripto (RI) que factura a consumidor final emite **Factura B**. La letra la decide la condición del instituto, no el alumno. *(práctica habitual, consistente con RG 1415)*
- **La enseñanza "oficial" está exenta de IVA.** La ley exime los servicios de establecimientos privados **incorporados a los planes de enseñanza oficial** y reconocidos por la jurisdicción (art. 7 inc. h ap. 3). Los cursos libres o con programa propio, en principio, **están gravados** al 21%. *(norma citada + criterio administrativo reciente)*
- **Recargo por mora: en principio sigue al servicio.** El art. 10 de la ley trata los intereses por pago fuera de término como parte del precio; la Corte ("Angulo", 2010) dijo que los intereses de una operación exenta no están gravados. Recargo sobre cuota exenta → exento; recargo sobre curso gravado → gravado. *(norma + fallo; aplicación al recargo educativo, a confirmar)*
- **El recargo se documenta con Nota de Débito** asociada a la factura de la cuota. La RG 4540 menciona expresamente los "intereses" entre los conceptos de las notas de débito y exige que estén asociadas a la factura original. *(norma citada)*
- **Toda NC o ND tiene que ir asociada a la factura original** (número o período), al mismo receptor, por el mismo emisor, **dentro de los 15 días corridos** desde el hecho que la motiva. *(norma citada, RG 4540)*
- **Contracargo: no hay norma específica.** Lo razonable es tratarlo como reversión del **cobro**, no de la venta: la factura queda, la deuda reaparece y no se emite comprobante fiscal, salvo que el instituto acepte anular el servicio (en ese caso, NC). *(incierto)*
- **Pago anual anticipado: se factura al cobrar.** Para servicios, la factura se emite al terminar la prestación o al percibir el precio, total o parcial, **lo que ocurra primero**. Si no hay devolución por contrato, no hay NC. *(norma citada para el momento; tratamiento de la baja sin devolución, práctica habitual)*
- **Recibo: la factura es el comprobante fiscal obligatorio.** El recibo de cobranza de una factura ya emitida es un documento comercial y probatorio, no reemplaza la factura. Es buena práctica (y protege al instituto) emitirlo en cada cobro. *(práctica habitual)*
- **Dólares: se puede facturar en moneda extranjera** (RG 5616/2024). Si se cobra en la misma moneda, el tipo de cambio es el **vendedor divisa del Banco Nación del día hábil anterior** a la emisión, y el WebService lo pone automático. Cobrar en pesos una factura en dólares no está bien resuelto por la norma. *(norma citada + incierto)*
- **Novedad 2026 para institutos privados:** la RG 5866/2026 (vigente desde el 1/7/2026) habilita a "determinadas instituciones educativas privadas" a emitir un **Comprobante de Liquidación Electrónica Mensual** por alumno y saca el umbral de $5.000 por alumno de la RG 4291. **Conservar 10 años** comprobantes y registros como criterio prudente. *(norma citada, alcance exacto a confirmar)*

---

## 1. Recargo o interés por pago fuera de término

**Respuesta.**

- **Cómo se documenta.** La RG 4540/2019 (art. 2) dice que solo quien emitió el comprobante original puede emitir notas de crédito o débito "en concepto de descuentos, bonificaciones, quitas, devoluciones, rescisiones, **intereses**, etc.", siempre que estén **relacionadas con una o más facturas emitidas antes**. El art. 3 pide consignar el número de la factura asociada o el período que ajusta, el mismo receptor, los mismos requisitos formales que el original y emisión **dentro de los 15 días corridos** desde que surge el hecho. La forma alineada con la norma es entonces una **Nota de Débito electrónica asociada a la factura de la cuota vencida**.
- **¿Puede ir en el comprobante siguiente?** Es práctica frecuente sumar el recargo como un renglón en la factura del mes siguiente. El problema es que la RG 4540 pide que los ajustes de una operación anterior vayan asociados a ella, así que meter el interés de la cuota de marzo en la factura de abril queda en zona gris. Hay un indicio a favor de que los recargos se facturan: el Anexo II de la RG 4291, cuando define qué suma por alumno para los establecimientos educativos, incluye expresamente "recargos" entre los conceptos facturados.
- **Solo registro interno: no.** Si el instituto cobra el recargo, es un ingreso que necesita comprobante. Lo que sí es razonable es **no emitir nada hasta cobrar**: si el recargo se condona antes del pago, no hay nada que documentar. Esto es una lectura práctica, no una regla escrita.
- **IVA del recargo.** El art. 10 de la Ley de IVA incluye en el precio neto gravado "los intereses, actualizaciones, comisiones, recuperos de gastos y similares percibidos o devengados con motivo de pagos diferidos o fuera de término". La ley sigue el criterio de **unicidad**: el interés es accesorio y sigue la suerte de la operación principal. El decreto reglamentario (art. 10) intentó gravar los intereses siempre, aunque el servicio fuera exento. La Corte Suprema, en "Angulo, José Pedro y otros c/ DGI" (28/9/2010), resolvió que **los intereses que vienen de operaciones exentas o no gravadas no están gravados**, y antes la Cámara, en "Chryse SA" (2002), había considerado que el decreto excedía la ley. Aplicado a este caso: **recargo sobre cuota de enseñanza oficial exenta → exento; recargo sobre un curso gravado → 21%**.

**Certeza.**
- Uso de ND asociada: **norma citada** (RG 4540, arts. 2 y 3).
- Recargo en la factura siguiente: **incierto**; frecuente en la práctica pero choca con la asociación que pide la RG 4540.
- IVA del recargo sigue al principal: **norma citada + jurisprudencia** ("Angulo" trata intereses de financiación de una venta de acciones exenta, no puntualmente de punitorios en educación: la extensión al caso es razonable pero conviene que la confirme el contador).
- Emitir la ND al cobrar el recargo, no al devengarse: **práctica habitual / incierto**.

**Fuentes.**
- Ley 23.349 de IVA, texto ordenado (InfoLEG): https://servicios.infoleg.gob.ar/infolegInternet/anexos/40000-44999/42701/texact.htm
- RG 4540/2019, resumen del articulado (Contadores en Red): https://contadoresenred.com/afip-establece-limites-y-condiciones-para-la-emision-de-notas-de-credito-y-debito-rg-4540-19/
- RG 4540/2019, Boletín Oficial: https://www.boletinoficial.gob.ar/detalleAviso/primera/212546/20190801
- RG 4540/2019, texto (Consejo Profesional de Salta): https://consejosalta.org.ar/wp-content/uploads/AFIP-4540.pdf
- Fallo "Angulo" comentado (Marval O'Farrell Mairal): https://www.marval.com/Publicacion/la-corte-suprema-define-el-tratamiento-en-el-iva-de-los-intereses-sobre-operaciones-exentas-o-no-gravadas-5717
- "Determinan que los intereses por las operaciones exentas de IVA no pagan ese impuesto" (abogados.com.ar): https://abogados.com.ar/determinan-que-los-intereses-por-las-operaciones-exentas-de-iva-no-pagan-ese-impuesto/7339
- RG 4291 Anexo II (Consejo Profesional de Salta): https://consejosalta.org.ar/wp-content/uploads/AFIP-4291-ANEXO-II.pdf

## 2. IVA de la enseñanza privada y tipo de comprobante

**Respuesta.**

- **Qué está exento.** El art. 7, inc. h), **apartado 3** de la Ley de IVA (la pregunta lo ubicaba en "inc. h"; el apartado correcto es el 3, el 2 está derogado) exime los servicios de **establecimientos educacionales privados incorporados a los planes de enseñanza oficial y reconocidos por la jurisdicción**, en los niveles y grados de esos planes, y el posgrado para egresados secundarios, terciarios o universitarios. Incluye el alojamiento y el transporte accesorios si los presta el propio establecimiento. También cubre las clases particulares sobre materias de esos planes y las guarderías y jardines maternales.
- **Cursos libres o no oficiales.** Si el contenido no responde a un plan oficial (programa propio, certificación propia, idiomas fuera de plan, talleres), la regla general es que **están gravados** al 21%. Una consulta administrativa citada por Blog del Contador (consulta 74.124/2025) sostiene que un curso extracurricular solo queda exento si se ciñe a los contenidos del plan oficial. Hay jurisprudencia que discute casos límite (Diario Judicial reporta un fallo de 2026, "Gestión Educativa S.A.", que revocó una denegatoria del Tribunal Fiscal en clases de apoyo de inglés), así que el borde es litigioso.
- **Qué comprobante emite el instituto.** Depende de la condición del instituto, no del producto:
  - **Monotributista** → Factura C siempre.
  - **Exento en IVA** (todo lo que vende es exento) → Factura C.
  - **Responsable inscripto** (por ejemplo, porque además dicta cursos gravados) → Factura B a consumidores finales, con el renglón exento informado como exento y el gravado con IVA incluido.
- **Novedad RG 5866/2026 para instituciones educativas privadas.** Según Blog del Contador, la reforma (publicada el 29/6/2026, vigente desde el 1/7/2026, derogó la RG 5824/2026):
  - Las instituciones de gestión privada alcanzadas por la **Ley 26.206** no pueden ampararse en la excepción a facturar cuando el servicio lo paga directamente el usuario.
  - Elimina el umbral de $5.000 mensuales por alumno de la RG 4291, de modo que la factura electrónica alcanza a primario y secundario sin piso.
  - Elimina la firma y aclaración del responsable en los comprobantes de aranceles.
  - Habilita para "determinadas instituciones educativas privadas" el **Comprobante de Liquidación Electrónica Mensual**: un comprobante por mes y por cliente, emitido hasta el último día del mes y puesto a disposición en 10 días corridos, conservando el detalle de las operaciones de origen.
- **Datos adicionales para establecimientos educativos (RG 4291 Anexo II).** Los comprobantes de cuotas van separados según la actividad esté o no dentro del régimen especial y llevan en "Adicionales por R.G." el código 10 (1 = comprendida, 0 = no comprendida) y el tipo y número de documento del **titular del pago** (códigos 10.11 y 10.12). El "titular del pago" puede ser el padre o tutor, no el alumno.

**Certeza.**
- Exención de la enseñanza incorporada: **norma citada**.
- Cursos libres gravados: **norma citada + criterio administrativo**; los casos límite son **inciertos**.
- Letra del comprobante: **práctica habitual**, consistente con RG 1415 (no se leyó el artículo exacto en esta investigación).
- Alcance de la RG 5866 para "determinadas instituciones educativas": **norma citada vía fuente secundaria**; no se pudo leer el texto oficial (el PDF disponible estaba comprimido). **Confirmar** si el instituto entra en la Ley 26.206 y en la opción de liquidación mensual.

**Fuentes.**
- Ley 23.349 de IVA (InfoLEG): https://servicios.infoleg.gob.ar/infolegInternet/anexos/40000-44999/42701/texact.htm
- Cursos extracurriculares, consulta 74.124/2025 (Blog del Contador SIAP): https://siap.blogdelcontador.com.ar/rubro_normativa/cursos-extracurriculares/
- "Las clases particulares no pagan IVA" (Diario Judicial): https://www.diariojudicial.com/news-17727-las-clases-particulares-no-pagan-iva
- RG 5866/2026, resumen (Blog del Contador SIAP): https://siap.blogdelcontador.com.ar/?p=86043
- RG 5824/2026, claves (Blog del Contador SIAP, antecedente derogado): https://siap.blogdelcontador.com.ar/?p=80421
- RG 5866/2026, PDF (Consejo Profesional de Salta): https://www.consejosalta.org.ar/wp-content/uploads/arca-5866.pdf
- RG 5824/2026 y nuevos obligados (Blog del Contador): https://blogdelcontador.com.ar/news-46459-cambios-en-facturacion-arca-los-nuevos-obligados-a-emitir-comprobantes-electronicos
- RG 4291 Anexo II (Consejo Profesional de Salta): https://consejosalta.org.ar/wp-content/uploads/AFIP-4291-ANEXO-II.pdf
- Diferencias de Facturas A, B y C (guía de facturación, fuente no oficial): https://yo-facturo.com/blog/factura-a-b-c-diferencias/

## 3. Contracargo (el titular desconoce un pago con tarjeta)

**Respuesta.** No se encontró norma de ARCA ni pronunciamiento de un Consejo Profesional sobre contracargos. Lo que sigue es razonamiento a partir de la RG 4540:

- El contracargo **revierte el cobro**, no la operación. El servicio se prestó y la factura describe una operación real.
- La RG 4540 reserva las notas de crédito para descuentos, quitas, devoluciones o rescisiones, es decir, para cuando la **operación** cambia. Si el instituto mantiene que la cuota se debe, **no hay nada fiscal que corregir**: la factura queda y la deuda vuelve a estar abierta.
- Internamente: se anula o revierte el recibo/cobro, la cuota vuelve a "impaga", se registra el costo del contracargo (comisión de la procesadora) como gasto, y se conserva la documentación que se presentó en la disputa.
- Si el instituto **acepta** que el cargo no correspondía (cobro duplicado, servicio no prestado, se resuelve devolver), entonces sí hay una rescisión o devolución, y corresponde **Nota de Crédito** asociada a la factura dentro de los 15 días.
- Si la deuda resulta incobrable, eso es un tema de Ganancias (deducción de incobrables, con sus índices) y no de comprobantes.

**Certeza.** **Incierto.** Es la lectura más coherente con la RG 4540, pero no hay norma ni doctrina específica que se haya podido citar.

**Fuentes.**
- RG 4540/2019 (Contadores en Red): https://contadoresenred.com/afip-establece-limites-y-condiciones-para-la-emision-de-notas-de-credito-y-debito-rg-4540-19/
- Qué es un contracargo y cómo disputarlo (Naranja X, fuente comercial, sirve para el circuito operativo): https://www.naranjax.com/blog/que-es-un-contracargo-y-como-disputarlo-si-cobras-con-la-app-de-naranja-x

## 4. Notas de crédito por baja, beca retroactiva o cancelación

**Respuesta.** Requisitos de la RG 4540/2019 (vigente desde 2019/2020 por la prórroga de la RG 4589/2019):

1. **Solo el emisor original** puede emitirla.
2. **Al mismo receptor** del comprobante original (si la factura salió a nombre del padre, la NC también).
3. **Asociada** a una o más facturas (número) o al **período** que ajusta. Las diferencias de precio o cantidad tienen que identificar la factura individualmente.
4. **Mismos requisitos formales** que la operación original (misma letra, mismo tratamiento de IVA).
5. **Plazo: 15 días corridos** desde que surge el hecho (la baja, el otorgamiento de la beca, la cancelación).
6. **Descuentos conocidos al facturar van en la factura, no en una NC.** Si la beca está otorgada antes de emitir la factura del mes, se aplica en esa factura. La NC queda solo para becas **retroactivas** sobre meses ya facturados.
7. La norma **no fija tope de monto**; en la práctica, una NC no puede superar lo facturado en los comprobantes asociados.

**Certeza.** **Norma citada** (RG 4540, arts. 2 y 3). La forma de contar los 15 días en casos dudosos (por ejemplo, una beca aprobada con efecto retroactivo varios meses) no está definida: **confirmar con contador**.

**Fuentes.**
- RG 4540/2019 (Contadores en Red): https://contadoresenred.com/afip-establece-limites-y-condiciones-para-la-emision-de-notas-de-credito-y-debito-rg-4540-19/
- RG 4540/2019, Boletín Oficial: https://www.boletinoficial.gob.ar/detalleAviso/primera/212546/20190801
- RG 4589/2019 (prórroga): https://www.consejosalta.org.ar/wp-content/uploads/AFIP-4589.pdf

## 5. Pagos anticipados (año pagado por adelantado con descuento)

**Respuesta.**

- **Cuándo facturar.** Para prestaciones de servicios, la factura debe emitirse el día en que **termina la prestación o se percibe el precio, total o parcialmente, lo que ocurra primero** (RG 1415). La Ley de IVA usa el mismo criterio para el nacimiento del hecho imponible en servicios (art. 5 inc. b: "en el momento en que se termina la ejecución o prestación o en el de la percepción total o parcial del precio"). **Si el alumno paga el año en marzo, se factura el año en marzo**, por el monto cobrado.
- **El descuento va en la misma factura.** Al ser conocido al facturar, la RG 4540 exige aplicarlo en el comprobante original, no por NC posterior.
- **Si es exento en IVA**, el adelanto no genera IVA, pero el momento de emisión del comprobante es el mismo.
- **Baja sin devolución (por contrato).** Si no se devuelve nada, **no hay hecho que ajustar**: no hay rescisión con quita ni devolución de precio, así que no corresponde NC. El ingreso ya facturado queda.
- **Baja con devolución parcial.** NC asociada a la factura anual por el monto devuelto, dentro de los 15 días de la baja.
- **Contablemente** el cobro anticipado es un pasivo (ingreso diferido) que se devenga mes a mes; eso es contable o de Ganancias, no de comprobantes, y lo define el contador.
- **Con RG 5866** y liquidación mensual, si el instituto la adopta, habría que ver cómo encaja un cobro anual en un comprobante mensual: **confirmar con contador**.

**Certeza.** Momento de emisión: **norma citada** (RG 1415 y Ley de IVA art. 5). Baja sin devolución: **práctica habitual**. Interacción con la liquidación mensual: **incierto**.

**Fuentes.**
- Plazo de emisión y entrega de facturas (Contadores en Red): https://contadoresenred.com/facturas-plazo-para-su-emision-y-entrega/amp/
- Ley 23.349 de IVA, art. 5 (InfoLEG): https://servicios.infoleg.gob.ar/infolegInternet/anexos/40000-44999/42701/texact.htm
- RG 1415/2003, texto (Universidad Nacional de Córdoba): https://www.unc.edu.ar/sites/default/files/RG-AFIP-01415-03.pdf
- RG 4540/2019 (Contadores en Red): https://contadoresenred.com/afip-establece-limites-y-condiciones-para-la-emision-de-notas-de-credito-y-debito-rg-4540-19/

## 6. Recibos

**Respuesta.**

- El comprobante **fiscal obligatorio** de la operación es la **factura** (o NC/ND) electrónica con CAE. Un recibo no la reemplaza.
- Para cobranzas de facturas ya emitidas, el recibo es un **documento comercial y probatorio** (acredita que se pagó). Blog del Contador lo trata, en una consulta de 2026, dentro de "Otros comprobantes que no cumplan con la RG 1415", con **carácter no fiscal** (el contenido completo es pago y no se pudo leer).
- Los "Recibos A/B/C" existen como **documento equivalente a la factura** en ciertos casos (por ejemplo, prestadores de servicios que facturan con recibo). No son un recibo de cobranza adicional.
- **Recomendación práctica:** emitir un **recibo interno (no fiscal) por cada cobro**, numerado, con referencia a las facturas que cancela, el medio de pago y el identificador de la transacción. Sirve para el alumno, para la conciliación y para defender contracargos. No hace falta CAE.

**Certeza.** Factura obligatoria: **norma citada**. Recibo de cobranza no fiscal y no obligatorio por norma de ARCA: **práctica habitual**, no se pudo leer el texto exacto del art. 8 de la RG 1415 vigente.

**Fuentes.**
- Recibos de cobranza de RI: formalidades y carácter no fiscal (Blog del Contador SIAP, consulta 2026, acceso pago): https://siap.blogdelcontador.com.ar/?p=88731
- Apunte sobre la RG 1415 (UNC Ciencias Sociales, 2007, para el concepto de documento equivalente): https://sociales.unc.edu.ar/sites/default/files/Facturaci%C3%B3n%20y%20Reg.-apunte%20parcial%20RG%20AFIP%201415.pdf
- Generador de recibos (aclara que un recibo no reemplaza la factura): https://yo-facturo.com/herramientas/generador-recibo/

## 7. Facturación en dólares

**Respuesta.**

- **RG 5616/2024** (Boletín Oficial del 18/12/2024) adecuó la facturación al DNU 70/2023, que reformó los arts. 765 y 766 del Código Civil y Comercial: el deudor de una obligación en moneda extranjera se libera entregando esa moneda.
- Alcanza a comprobantes clase A, B, C, E y T.
- **Si se cancela en la misma moneda** del comprobante: tipo de cambio **vendedor divisa del Banco Nación al cierre del día hábil cambiario anterior** a la emisión. En comprobantes electrónicos el sistema lo carga automáticamente al indicar que se cancela en la misma moneda.
- Si la moneda no cotiza en el Banco Nación, el emisor informa el tipo de cambio usado.
- **WebService:** la versión nueva es obligatoria desde el **15/4/2025**. Un aviso del Boletín Oficial del 24/6/2025 mantuvo transitoriamente la carga manual del tipo de cambio en algunos sistemas.
- **Factura en dólares cobrada en pesos.** La RG 5616 no lo resuelve. La práctica habitual es usar el tipo de cambio pactado o el del día de emisión, y si al cobrar hay diferencia de cambio, documentarla con **ND o NC** asociada (la RG 4540 deja informar el período o el número). El tratamiento de diferencias de cambio en operaciones **exentas** no se encontró: **confirmar con contador**.
- **Diseño:** cada comprobante tiene que guardar moneda, cotización usada, fuente de la cotización y si se cancela en la misma moneda.

**Certeza.** Tipo de cambio para cobro en la misma moneda: **norma citada**. Cobro en pesos de factura en dólares y diferencias de cambio: **incierto**.

**Fuentes.**
- Novedad oficial ARCA, "Se facilita la emisión de facturas en moneda extranjera": https://servicioscf.afip.gob.ar/publico/sitio/contenido/novedad/ver.aspx?id=4468
- RG 5616/2024 (Contadores en Red): https://contadoresenred.com/resolucion-general-5616-2024/
- RG 5616/2024 (Microjuris): https://aldiaargentina.microjuris.com/2024/12/18/legislacion-arca-se-modifican-las-normas-de-facturacion-para-comprobantes-electronicos-en-moneda-extranjera/
- Aviso Boletín Oficial 24/6/2025: https://www.boletinoficial.gob.ar/pdf/aviso/primera/318374/20250624
- Boletín RSM diciembre 2024: https://rsm.global/argentina/sites/default/files/media/documents/Boletin%20Informativo%202%C2%B0%20Diciembre%202024.pdf

## 8. Trazabilidad y conservación

**Respuesta.**

- **Código Civil y Comercial, art. 328:** los registros contables y su documentación respaldatoria se conservan **10 años** (desde el último asiento o la fecha del comprobante).
- **Fiscal (Ley 11.683 y su decreto reglamentario, art. 48):** la documentación se conserva hasta **5 años después** de que prescriban las obligaciones tributarias del período. En la práctica, también da **unos 10 años**. La Ley 27.799 cambió plazos de prescripción tributaria desde el 2/1/2026; los plazos en curso siguen por la ley anterior (KPMG). No se pudo confirmar el plazo general vigente.
- **Liquidación mensual (RG 5866):** quien la use debe conservar registros, documentación respaldatoria e información que identifique las operaciones de origen de cada comprobante mensual.
- **Qué conservar en el sistema (práctica habitual):**
  - Cada comprobante emitido: tipo, letra, punto de venta, número, CAE y vencimiento del CAE, fecha, receptor (tipo y número de documento del titular del pago), montos por tratamiento de IVA, moneda y cotización, y los comprobantes asociados (para NC y ND).
  - La respuesta completa del WebService de ARCA (request y response).
  - La vinculación cobro ↔ comprobantes, con el medio de pago y el ID de la transacción de la pasarela.
  - Los eventos que motivan ajustes (baja, beca, contracargo, condonación) con fecha, usuario que actuó y motivo, para demostrar el plazo de 15 días.
  - Contratos o reglamentos aceptados por el alumno (base del recargo y de la política de devoluciones).
  - Que nada se borre: las anulaciones se hacen con contracomprobantes, nunca editando o borrando el original.

**Certeza.** 10 años: **norma citada** (CCyC art. 328) y **práctica habitual** en lo fiscal. Efecto de la Ley 27.799: **incierto**.

**Fuentes.**
- Documentación contable, conservación (Blog del Contador SIAP): https://siap.blogdelcontador.com.ar/categoria_normativa/documentacion-contable/
- Conservación de comprobantes (Blog del Contador SIAP): https://siap.blogdelcontador.com.ar/rubro_normativa/conservacion-de-comprobantes/
- Criterios de ARCA sobre reducción de plazos de prescripción (Blog del Contador SIAP): https://siap.blogdelcontador.com.ar/?p=80350
- Instrucción General 3/2026 (KPMG): https://assets.kpmg.com/content/dam/kpmg/ar/pdf/2026/Instruccion-General-3-2026.pdf
- RG 5866/2026, resumen (Blog del Contador SIAP): https://siap.blogdelcontador.com.ar/?p=86043

---

## Implicancia para el sistema

"Factura" significa Factura B o C según la condición del instituto (sección 2). Si el instituto adopta la **liquidación electrónica mensual** de la RG 5866, las filas "Factura" se agrupan en un comprobante mensual por titular del pago; el resto de la tabla no cambia.

| Evento | Documento fiscal | Asociación | Momento | IVA | Certeza |
|---|---|---|---|---|---|
| **Cuota mensual** | Factura | — | Al cobrar o al terminar el mes de servicio, lo primero | Exenta si es enseñanza oficial; 21% si es curso libre | Norma citada |
| **Matrícula** | Factura (renglón propio) | — | Al cobrar (normalmente se cobra antes de empezar) | Sigue al curso: exenta si es plan oficial | Norma citada / práctica habitual |
| **Cargo suelto** (examen, certificado, material) | Factura | — | Al cobrar o al prestar, lo primero | Según el concepto; accesorios fuera de plan oficial, posiblemente gravados | Incierto: confirmar por concepto |
| **Recargo por mora** | **Nota de Débito** | Factura de la cuota vencida | Recomendado: al cobrar el recargo, dentro de los 15 días | Sigue a la cuota ("Angulo") | Norma citada (ND) / a confirmar (IVA) |
| **Beca otorgada antes de facturar** | Ninguno extra: descuento en la propia factura | — | Al facturar | Igual que la cuota | Norma citada (RG 4540) |
| **Beca retroactiva** | **Nota de Crédito** | Factura o facturas de los meses alcanzados | Dentro de los 15 días del otorgamiento | Igual que lo que corrige | Norma citada |
| **Baja con devolución** | **Nota de Crédito** por lo devuelto + devolución del dinero | Factura cobrada | Dentro de los 15 días de la baja | Igual que lo que corrige | Norma citada |
| **Baja sin devolución** (cuotas no facturadas) | Nada: se dejan de generar las cuotas futuras | — | — | — | Práctica habitual |
| **Cuota facturada e impaga al darse de baja** | Nota de Crédito solo si se condona; si se sigue reclamando, nada | Factura de la cuota | Dentro de los 15 días de la condonación | Igual que lo que corrige | Norma citada (NC) / decisión de negocio |
| **Contracargo con deuda vigente** | **Nada fiscal**: se revierte el recibo y la cuota vuelve a impaga | — | — | — | Incierto |
| **Contracargo aceptado** (no correspondía el cobro) | **Nota de Crédito** | Factura del cobro | Dentro de los 15 días de aceptarlo | Igual que lo que corrige | Incierto / práctica habitual |
| **Pago anual anticipado** | **Una factura por el total cobrado**, con el descuento en la misma factura | — | Al cobrar | Igual que la cuota | Norma citada |
| **Baja con pago anual y sin devolución** | Nada | — | — | — | Práctica habitual |
| **Baja con pago anual y devolución parcial** | **Nota de Crédito** por lo devuelto | Factura anual | Dentro de los 15 días de la baja | Igual que lo que corrige | Norma citada |
| **Cualquier cobro** | **Recibo interno no fiscal** (numerado, referencia a facturas, medio de pago, ID de transacción) | Facturas que cancela | Al cobrar | — | Práctica habitual |
| **Factura en USD cobrada en USD** | Factura en moneda USD con cancelación en la misma moneda | — | Al cobrar o al prestar | Igual que el concepto | Norma citada (RG 5616) |
| **Factura en USD cobrada en pesos con diferencia de cambio** | ND o NC por la diferencia | Factura original | Dentro de los 15 días | A confirmar | Incierto |

Reglas transversales que salen de la tabla:

- Toda NC o ND **guarda la referencia a la factura** que ajusta y la fecha del hecho que la motivó, para poder demostrar los 15 días.
- El **receptor** de NC y ND es siempre el mismo de la factura: el sistema no puede cambiar de titular del pago a mitad de camino sin anular y re-facturar.
- El **tratamiento de IVA se guarda por renglón**, no por comprobante (un RI puede mezclar exento y gravado).
- **Nunca se edita ni se borra** un comprobante con CAE: todo se corrige con contracomprobantes.

## Confirmar con contador

1. **Condición del instituto frente al IVA** (monotributo, exento o RI) y, por lo tanto, la letra del comprobante.
2. **¿Qué cursos están incorporados a planes oficiales** y reconocidos por la jurisdicción? Lista concreta de qué es exento y qué gravado (incluida la matrícula y cada cargo suelto: examen, certificado, material, seguro).
3. **IVA del recargo por mora** sobre cuotas exentas: ¿se aplica "Angulo" sin discusión o ARCA sigue sosteniendo el criterio del decreto reglamentario?
4. **Recargo: ¿ND asociada o renglón en la factura siguiente?** ¿Se emite al devengarse o al cobrarse? ¿Qué pasa si se condona?
5. **Contracargos:** validar que no corresponde NC mientras la deuda siga reclamándose.
6. **RG 5866/2026:** ¿el instituto está entre las "determinadas instituciones educativas privadas" (Ley 26.206) que pueden usar la liquidación electrónica mensual? ¿Conviene? ¿Cómo encaja con pagos anuales y NC?
7. **Datos "Adicionales por R.G."** del Anexo II de la RG 4291 para establecimientos educativos: ¿aplican al instituto? ¿Quién es el "titular del pago" que se informa?
8. **Becas retroactivas:** cómo se cuentan los 15 días cuando la beca abarca varios meses ya facturados.
9. **Pagos anuales:** imputación en Ganancias e Ingresos Brutos (devengado mensual) y tratamiento de la baja sin devolución.
10. **Dólares:** cobro en pesos de facturas en USD, tipo de cambio pactado y diferencias de cambio en operaciones exentas.
11. **Ingresos Brutos provincial:** no se investigó. Las exenciones educativas provinciales son distintas a la nacional y pueden pedir requisitos propios.
12. **Plazo de conservación** con la Ley 27.799 (prescripción tributaria modificada en 2026).
13. **Recibos:** confirmar que el recibo interno no fiscal alcanza o si hace falta otro formato.
