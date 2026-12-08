# Verificación — Sistema de Gestión de Riesgos Financieros

Cómo se verificó: las 15 consultas del archivo `sql/03_consultas.sql` se recalcularon en Python a partir de los archivos `./data/*.csv` (los mismos datos que carga `sql/02_datos.sql`). Los números de este archivo coinciden con los del proyecto original.

## Resultados de las 15 consultas

**1. Clientes activos por capital:** Inmobiliaria y Construcciones Tarasca $4,200,000; Grupo Industrial del Bajío $2,500,000; Comercializadora Agropecuaria $1,900,000; Carlos Eduardo Mendoza Ríos $850,000; Sofía Valentina Herrera Domínguez $620,000. 5 activos.

**2. Ganancia/pérdida por posición:** la mayor ganancia es NAFTRAC de Grupo Industrial (+$19,000) y la mayor pérdida es NVDA de Carlos Mendoza (−$38,000). BONOSM10 tiene −$10,000. Las demás posiciones ganan entre $2,000 y $15,000.

**3. VaR 95% por cliente (última evaluación por posición):** Carlos Mendoza $85,700 (10.08%), Sofía Herrera $32,400 (5.23%), Grupo Industrial $43,000 (1.72%), Inmobiliaria Tarasca $27,500 (0.65%), Comercializadora Agropecuaria $5,300 (0.28%).

**4. Riesgo ALTO o CRITICO:** 4 evaluaciones: NVDA 2026-11-20 $71,500 CRITICO, NVDA 2026-11-12 $68,250 CRITICO, USDMXN $15,600 ALTO, AMXL $14,200 ALTO.

**5. Capital por categoría:** RENTA_FIJA $7,600,000 (4 posiciones), FONDO_INDEXADO $1,420,000 (2), RENTA_VARIABLE $850,000 (2), DIVISAS $200,000 (1).

**6. Alertas pendientes o en revisión:** 3 alertas: #4 CONCENTRACION NVDA (PENDIENTE), #3 CAIDA_MERCADO USDMXN (PENDIENTE), #1 LIMITE_VAR NVDA (EN_REVISION).

**7. Volatilidad promedio mayor al 15%:** NVDA 37.35%, AMXL 22.40%, USDMXN 18.90%.

**8. Perfil vs. riesgo real:** solo Sofía Valentina Herrera (MODERADO) con USDMXN en ALTO.

**9. Historial NVDA:** 2026-11-12 VaR $68,250 (36.20%, CRITICO); 2026-11-20 VaR $71,500 (38.50%, CRITICO). El riesgo subió.

**10. Concentración:** Carlos Mendoza tiene 76.47% en NVDA y 23.53% en AMXL. Comercializadora Agropecuaria tiene 100% en CETES28.

**11. Alertas por estatus:** PENDIENTE 2 (50%), RESUELTA 1 (25%), EN_REVISION 1 (25%).

**12. Clientes activos sin alertas:** Grupo Industrial del Bajío, Inmobiliaria Tarasca y Comercializadora Agropecuaria (3 clientes).

**13. Incumplimiento promedio por moneda:** MXN 7 evaluaciones, 1.44%; USD 3 evaluaciones, 4.50%.

**14. Top 3 de VaR:** NVDA $71,500, NVDA $68,250, NAFTRAC $38,500.

**15. Resumen general:** 5 clientes activos, 6 instrumentos, 9 posiciones, capital administrado $10,070,000, VaR global $193,900, 3 alertas activas.

## Inconsistencias encontradas al revisar el proyecto original (y cómo quedaron)

1. **Particionamiento con llaves foráneas.** El proyecto original proponía `ALTER TABLE EVALUACIONES_RIESGO PARTITION BY RANGE (YEAR(fecha_evaluacion))`. En MySQL 8 el particionamiento no se puede aplicar a una tabla que tiene llaves foráneas, así que esa sentencia fallaría si se ejecutara tal cual. En este repositorio quedó como propuesta comentada en `sql/04_vistas_procedimientos.sql` y no se ejecuta.
2. **Consulta 13: exposición en USD contada dos veces.** La consulta une instrumentos, posiciones y evaluaciones sin quedarse con la última evaluación por posición. Como NVDA tiene 2 evaluaciones, su valor de mercado ($650,000) se suma 2 veces y la "exposición total" en USD sale $1,500,000 en lugar de $850,000 (el valor real de las posiciones en USD: NVDA $650,000 + USDMXN $200,000). Las probabilidades promedio (MXN 1.44%, USD 4.50%) sí son correctas, porque son promedios por evaluación. Se dejó la consulta tal como estaba en el proyecto original para no cambiar su resultado, pero se anota aquí para no interpretar ese $1,500,000 como capital real en dólares. Las consultas 3 y 15 no tienen este problema porque sí usan la última evaluación por posición.
3. **Consulta 12 en el PDF original.** La tabla de resultados del documento original cortaba la tercera fila, pero el texto y el conteo son correctos: son 3 clientes sin alertas. Aquí el resultado completo es el de arriba.
