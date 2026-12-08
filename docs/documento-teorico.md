# Documento teórico y metodológico — Sistema de Gestión de Riesgos Financieros

**Autora:** Michelle Itandehui Fuentes Zavala, matrícula 1825847D
**Universidad:** Universidad Michoacana de San Nicolás de Hidalgo (UMSNH), Escuela de Estudios Superiores Interdisciplinarios, 5.º semestre, Sección 1
**Materia:** Administración y manejo de Bases de Datos
**Base de datos:** `RISK_MANAGEMENT_DB` (MySQL 8.0)

## 1. Por qué: problemática y contexto

Una firma de asesoría patrimonial que administra el dinero de varios clientes necesita saber, en cualquier momento, cuánto tiene cada cliente, en qué está invertido y cuánto podría perder si el mercado se mueve en contra. Sin un sistema, esa información vive en hojas sueltas, se duplica y las alertas llegan tarde: un cliente conservador puede terminar con demasiado dinero en un activo volátil sin que nadie lo note.

El problema no es solo guardar datos, es medir el riesgo de forma comparable entre clientes y actuar a tiempo. Por eso este proyecto no es solo una base de datos de inversiones: es una base de datos de riesgo, donde cada posición se evalúa periódicamente y las evaluaciones riesgosas generan alertas con una acción concreta.

## 2. Para qué: objetivo e impacto

**Objetivo general:** Diseñar e implementar en MySQL una base de datos normalizada que controle las carteras de inversión de una firma de asesoría patrimonial, mida su riesgo (VaR 95%, volatilidad y probabilidad de incumplimiento) y genere alertas de mitigación.

**Objetivos específicos:**
1. Registrar clientes, instrumentos, posiciones, evaluaciones y alertas sin duplicar información.
2. Calcular por cliente la ganancia o pérdida, el capital en mercado y el VaR 95% acumulado.
3. Detectar automáticamente posiciones con riesgo ALTO o CRITICO y clientes cuyo riesgo no corresponde a su perfil declarado.
4. Garantizar la integridad de los datos con llaves foráneas, `CHECK`, `UNIQUE` y transacciones.

**Impacto:** la firma puede priorizar a los clientes más expuestos (en los datos de prueba, un solo cliente concentra el 10.08% de riesgo), justificar un rebalanceo con números y demostrar que ninguna evaluación riesgosa queda sin seguimiento.

## 3. Cómo: fundamento teórico

### 3.1 Valor en Riesgo (VaR 95%)
El VaR al 95% es la pérdida máxima esperada en un escenario adverso con 95% de confianza: con probabilidad del 95%, la pérdida no superará ese monto. En este proyecto el VaR es un dato registrado por evaluación (en pesos), y la base lo acumula por cliente. Se usa la última evaluación por posición para no contar dos veces la misma posición, que es justo el criterio de las consultas 3 y 15.

### 3.2 Volatilidad y probabilidad de incumplimiento
La volatilidad anualizada mide cuánto se mueve el precio de un activo; la probabilidad de incumplimiento (entre 0 y 1) estima la probabilidad de que el emisor no cumpla. Ambas se guardan por evaluación y se promedian por instrumento o por moneda para comparar grupos.

### 3.3 Normalización hasta 3FN
- **1FN:** cada columna guarda un solo dato y cada tabla tiene su propio ID único.
- **2FN:** la tabla `POSICIONES_CARTERA` une clientes con instrumentos y guarda ahí cantidad y precio de compra, para no repetir el nombre o el RFC del cliente en cada compra.
- **3FN:** los datos propios de cada activo (nombre, moneda, categoría) viven únicamente en `INSTRUMENTOS_FINANCIEROS`; si cambia la información de un activo, se corrige en un solo lugar.

### 3.4 Diseño entidad-relación
5 tablas, relaciones 1:N: un cliente puede tener varias posiciones; cada posición, varias evaluaciones a lo largo del tiempo; una evaluación riesgosa puede generar alertas. Las llaves foráneas usan `ON DELETE CASCADE` (al borrar un cliente se borran sus posiciones y evaluaciones) y `ON DELETE RESTRICT` en instrumentos (no se puede borrar un instrumento que todavía tiene posiciones).

## 4. Metodología paso a paso

1. **Análisis:** se definieron las entidades (cliente, instrumento, posición, evaluación, alerta) y qué pregunta debe responder cada una.
2. **Diseño:** se dibujó el diagrama entidad-relación y se normalizó hasta 3FN.
3. **Implementación:** `sql/01_esquema.sql` crea la base y las 5 tablas con `PRIMARY KEY`, `FOREIGN KEY`, `UNIQUE` y `CHECK`.
4. **Datos:** `sql/02_datos.sql` (y los mismos datos en `./data/*.csv`) carga 6 clientes, 6 instrumentos, 9 posiciones, 10 evaluaciones y 4 alertas, con fechas y montos coherentes entre sí.
5. **Análisis:** `sql/03_consultas.sql` tiene 15 consultas: clientes por capital, ganancia/pérdida, VaR por cliente, riesgo ALTO/CRITICO, distribución por categoría, alertas pendientes, volatilidad, perfil vs. riesgo real, historial de NVDA, concentración, alertas por estatus, clientes sin alertas, incumplimiento por moneda, top 3 de VaR y resumen general.
6. **Optimización:** índices en las columnas más buscadas (`posicion_id, fecha_evaluacion`, `calificacion_riesgo, var_95_monto`, `estatus, fecha_alerta`) y 2 vistas (`VW_RESUMEN_RIESGO_CLIENTE` y `VW_ALERTAS_ACTIVAS`) para los reportes principales.
7. **Transacciones:** 2 procedimientos con `START TRANSACTION`, `COMMIT` y `ROLLBACK` con manejador de excepciones: registrar una evaluación y crear su alerta automática, y ejecutar una mitigación y marcar la alerta como resuelta. Si un dato está fuera de rango o la posición no existe, se hace `ROLLBACK` y no queda información incompleta.
8. **Verificación:** los resultados de las 15 consultas se recalcularon en Python a partir de los CSV y están en `verificacion/resultados.md`.

## 5. Análisis de resultados y conclusiones

- La firma administra **$10,070,000 MXN** en valor de mercado entre 5 clientes activos. El VaR 95% global es **$193,900 MXN (1.93%)**.
- Los clientes conservadores (CETES y Bonos) tienen menos de 0.70% de riesgo, mientras que Carlos Eduardo Mendoza alcanza **10.08%** por tener el 76.47% de su dinero en NVDA.
- El 50% de las alertas están pendientes, 25% en revisión y 25% resueltas; las 3 activas son sobre NVDA y USDMXN.
- Las inversiones en dólares tienen una probabilidad promedio de incumplimiento de 4.50%, mayor que en pesos (1.44%).
- **Conclusión 1:** la diferencia entre perfiles es real y medible: el riesgo no está en el mercado en general, está en la concentración.
- **Conclusión 2:** las reglas `CHECK` y las transacciones evitan que se guarden datos incorrectos o que una inversión riesgosa quede sin alerta.
- **Conclusión 3:** gracias a la normalización en 3FN, los índices y las vistas, las consultas son rápidas y fáciles de entender para tomar decisiones financieras.
- **Limitación honesta:** el VaR de este proyecto es un dato de entrada por evaluación, no se estima aquí a partir de una serie histórica de precios; eso sería el siguiente paso del proyecto.
