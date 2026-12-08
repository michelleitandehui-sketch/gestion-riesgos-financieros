-- ============================================================
-- 15 consultas de análisis — RISK_MANAGEMENT_DB
-- Ejecución: mysql -u root -p RISK_MANAGEMENT_DB < sql/03_consultas.sql
-- Los resultados esperados están en verificacion/resultados.md
-- ============================================================
USE RISK_MANAGEMENT_DB;

-- Consulta 1: Clientes activos ordenados por capital invertido
SELECT cliente_id, nombre_completo, perfil_riesgo, capital_invertido
FROM CLIENTES_CARTERA
WHERE estado = 'ACTIVO'
ORDER BY capital_invertido DESC;

-- Consulta 2: Portafolio detallado por cliente con ganancia o pérdida
SELECT c.nombre_completo AS Cliente, i.clave_pizarra AS Instrumento,
    p.cantidad_titulos AS Titulos,
    ROUND(p.cantidad_titulos * p.precio_compra, 2) AS Costo_Inicial,
    p.valor_actual_mercado AS Valor_Actual,
    ROUND(p.valor_actual_mercado - (p.cantidad_titulos * p.precio_compra), 2) AS Ganancia_Perdida
FROM POSICIONES_CARTERA p
JOIN CLIENTES_CARTERA c ON p.cliente_id = c.cliente_id
JOIN INSTRUMENTOS_FINANCIEROS i ON p.instrumento_id = i.instrumento_id
ORDER BY Ganancia_Perdida DESC;

-- Consulta 3: Exposición total y riesgo (VaR 95%) acumulado por cliente (última evaluación por posición)
SELECT c.nombre_completo AS Cliente, c.perfil_riesgo AS Perfil,
    SUM(p.valor_actual_mercado) AS Capital_Mercado,
    SUM(e.var_95_monto) AS VaR_Total_MXN,
    ROUND((SUM(e.var_95_monto) / SUM(p.valor_actual_mercado)) * 100, 2) AS Porcentaje_Riesgo
FROM CLIENTES_CARTERA c
JOIN POSICIONES_CARTERA p ON c.cliente_id = p.cliente_id
JOIN EVALUACIONES_RIESGO e ON p.posicion_id = e.posicion_id
WHERE e.evaluacion_id IN (SELECT MAX(evaluacion_id) FROM EVALUACIONES_RIESGO GROUP BY posicion_id)
GROUP BY c.cliente_id, c.nombre_completo, c.perfil_riesgo
ORDER BY Porcentaje_Riesgo DESC;

-- Consulta 4: Posiciones clasificadas con riesgo ALTO o CRITICO
SELECT c.nombre_completo AS Cliente, i.clave_pizarra AS Instrumento,
    e.fecha_evaluacion AS Fecha, e.var_95_monto AS VaR_MXN,
    ROUND(e.volatilidad_anualizada * 100, 2) AS Volatilidad_Pct,
    e.calificacion_riesgo AS Riesgo
FROM EVALUACIONES_RIESGO e
JOIN POSICIONES_CARTERA p ON e.posicion_id = p.posicion_id
JOIN CLIENTES_CARTERA c ON p.cliente_id = c.cliente_id
JOIN INSTRUMENTOS_FINANCIEROS i ON p.instrumento_id = i.instrumento_id
WHERE e.calificacion_riesgo IN ('ALTO', 'CRITICO')
ORDER BY e.var_95_monto DESC;

-- Consulta 5: Distribución del capital por tipo de instrumento
SELECT i.categoria AS Categoria, COUNT(p.posicion_id) AS Num_Posiciones,
    SUM(p.valor_actual_mercado) AS Monto_Total_MXN,
    ROUND(AVG(i.nivel_riesgo_base), 2) AS Riesgo_Base_Promedio
FROM INSTRUMENTOS_FINANCIEROS i
LEFT JOIN POSICIONES_CARTERA p ON i.instrumento_id = p.instrumento_id
GROUP BY i.categoria
ORDER BY Monto_Total_MXN DESC;

-- Consulta 6: Alertas pendientes o en revisión con detalle del cliente
SELECT a.alerta_id AS ID, a.fecha_alerta AS Fecha, c.nombre_completo AS Cliente,
    i.clave_pizarra AS Activo, a.tipo_alerta AS Tipo_Alerta,
    a.estatus AS Estatus, a.accion_sugerida AS Accion_Sugerida
FROM ALERTAS_MITIGACION a
JOIN EVALUACIONES_RIESGO e ON a.evaluacion_id = e.evaluacion_id
JOIN POSICIONES_CARTERA p ON e.posicion_id = p.posicion_id
JOIN CLIENTES_CARTERA c ON p.cliente_id = c.cliente_id
JOIN INSTRUMENTOS_FINANCIEROS i ON p.instrumento_id = i.instrumento_id
WHERE a.estatus != 'RESUELTA'
ORDER BY a.fecha_alerta DESC;

-- Consulta 7: Instrumentos con volatilidad promedio mayor al 15%
SELECT i.clave_pizarra AS Clave, i.nombre_instrumento AS Instrumento,
    ROUND(AVG(e.volatilidad_anualizada) * 100, 2) AS Volatilidad_Prom_Pct,
    MAX(e.var_95_monto) AS Max_VaR_Registrado
FROM INSTRUMENTOS_FINANCIEROS i
JOIN POSICIONES_CARTERA p ON i.instrumento_id = p.instrumento_id
JOIN EVALUACIONES_RIESGO e ON p.posicion_id = e.posicion_id
GROUP BY i.instrumento_id, i.clave_pizarra, i.nombre_instrumento
HAVING AVG(e.volatilidad_anualizada) > 0.15
ORDER BY Volatilidad_Prom_Pct DESC;

-- Consulta 8: Clientes con posiciones más riesgosas de lo que permite su perfil
SELECT c.nombre_completo AS Cliente, c.perfil_riesgo AS Perfil_Declarado,
    i.clave_pizarra AS Instrumento, e.calificacion_riesgo AS Riesgo_Actual
FROM CLIENTES_CARTERA c
JOIN POSICIONES_CARTERA p ON c.cliente_id = p.cliente_id
JOIN INSTRUMENTOS_FINANCIEROS i ON p.instrumento_id = i.instrumento_id
JOIN EVALUACIONES_RIESGO e ON p.posicion_id = e.posicion_id
WHERE (c.perfil_riesgo = 'CONSERVADOR' AND e.calificacion_riesgo IN ('MEDIO', 'ALTO', 'CRITICO'))
   OR (c.perfil_riesgo = 'MODERADO' AND e.calificacion_riesgo IN ('ALTO', 'CRITICO'));

-- Consulta 9: Historial de evaluaciones de riesgo para NVIDIA (NVDA)
SELECT e.evaluacion_id AS ID_Eval, e.fecha_evaluacion AS Fecha,
    e.var_95_monto AS VaR_95,
    ROUND(e.volatilidad_anualizada * 100, 2) AS Volatilidad_Pct,
    e.calificacion_riesgo AS Calificacion
FROM EVALUACIONES_RIESGO e
JOIN POSICIONES_CARTERA p ON e.posicion_id = p.posicion_id
JOIN INSTRUMENTOS_FINANCIEROS i ON p.instrumento_id = i.instrumento_id
WHERE i.clave_pizarra = 'NVDA'
ORDER BY e.fecha_evaluacion ASC;

-- Consulta 10: Concentración de capital por cliente (peso de cada activo)
SELECT c.nombre_completo AS Cliente, i.clave_pizarra AS Activo,
    p.valor_actual_mercado AS Valor_Posicion,
    c.capital_invertido AS Capital_Cliente,
    ROUND((p.valor_actual_mercado / c.capital_invertido) * 100, 2) AS Peso_Cartera_Pct
FROM POSICIONES_CARTERA p
JOIN CLIENTES_CARTERA c ON p.cliente_id = c.cliente_id
JOIN INSTRUMENTOS_FINANCIEROS i ON p.instrumento_id = i.instrumento_id
ORDER BY c.nombre_completo, Peso_Cartera_Pct DESC;

-- Consulta 11: Resumen de alertas por estatus
SELECT estatus AS Estatus_Alerta, COUNT(*) AS Total_Alertas,
    ROUND((COUNT(*) * 100.0) / (SELECT COUNT(*) FROM ALERTAS_MITIGACION), 2) AS Porcentaje
FROM ALERTAS_MITIGACION
GROUP BY estatus
ORDER BY Total_Alertas DESC;

-- Consulta 12: Clientes activos que NO tienen alertas de riesgo
SELECT c.cliente_id, c.nombre_completo AS Cliente, c.perfil_riesgo AS Perfil,
    c.capital_invertido AS Capital_MXN
FROM CLIENTES_CARTERA c
WHERE c.estado = 'ACTIVO'
  AND c.cliente_id NOT IN (
    SELECT DISTINCT p.cliente_id
    FROM POSICIONES_CARTERA p
    JOIN EVALUACIONES_RIESGO e ON p.posicion_id = e.posicion_id
    JOIN ALERTAS_MITIGACION a ON e.evaluacion_id = a.evaluacion_id
  );

-- Consulta 13: Probabilidad de incumplimiento promedio por moneda
SELECT i.moneda AS Moneda, COUNT(e.evaluacion_id) AS Evaluaciones,
    ROUND(AVG(e.probabilidad_incumplimiento) * 100, 3) AS Prob_Incumplimiento_Prom_Pct,
    SUM(p.valor_actual_mercado) AS Exposicion_Total
FROM INSTRUMENTOS_FINANCIEROS i
JOIN POSICIONES_CARTERA p ON i.instrumento_id = p.instrumento_id
JOIN EVALUACIONES_RIESGO e ON p.posicion_id = e.posicion_id
GROUP BY i.moneda;

-- Consulta 14: Top 3 de posiciones con mayor pérdida potencial (VaR 95%)
SELECT c.nombre_completo AS Cliente, i.nombre_instrumento AS Instrumento,
    p.valor_actual_mercado AS Valor_Mercado, e.var_95_monto AS Perdida_Potencial_VaR
FROM EVALUACIONES_RIESGO e
JOIN POSICIONES_CARTERA p ON e.posicion_id = p.posicion_id
JOIN CLIENTES_CARTERA c ON p.cliente_id = c.cliente_id
JOIN INSTRUMENTOS_FINANCIEROS i ON p.instrumento_id = i.instrumento_id
ORDER BY e.var_95_monto DESC
LIMIT 3;

-- Consulta 15: Resumen general de todo el sistema
SELECT
    (SELECT COUNT(*) FROM CLIENTES_CARTERA WHERE estado = 'ACTIVO') AS Clientes_Activos,
    (SELECT COUNT(*) FROM INSTRUMENTOS_FINANCIEROS) AS Instrumentos_Catalogo,
    (SELECT COUNT(*) FROM POSICIONES_CARTERA) AS Posiciones_Abiertas,
    (SELECT ROUND(SUM(valor_actual_mercado), 2) FROM POSICIONES_CARTERA) AS Capital_Administrado_MXN,
    (SELECT ROUND(SUM(var_95_monto), 2) FROM EVALUACIONES_RIESGO
      WHERE evaluacion_id IN (SELECT MAX(evaluacion_id) FROM EVALUACIONES_RIESGO GROUP BY posicion_id)) AS VaR_Global_MXN,
    (SELECT COUNT(*) FROM ALERTAS_MITIGACION WHERE estatus != 'RESUELTA') AS Alertas_Activas;
