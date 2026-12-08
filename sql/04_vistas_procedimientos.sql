-- ============================================================
-- Índices, vistas y procedimientos — RISK_MANAGEMENT_DB
-- Ejecución: mysql -u root -p RISK_MANAGEMENT_DB < sql/04_vistas_procedimientos.sql
-- NOTA IMPORTANTE (ver verificacion/resultados.md):
-- El proyecto original proponía particionar EVALUACIONES_RIESGO
-- por año. En MySQL 8 eso NO se puede aplicar a una tabla que
-- tiene llaves foráneas. Por eso el particionamiento se deja
-- aquí solo como propuesta comentada, y NO se ejecuta, para que
-- el script corra sin errores.
-- ============================================================
USE RISK_MANAGEMENT_DB;

-- Índices para acelerar búsquedas frecuentes
CREATE INDEX idx_eval_posicion_fecha ON EVALUACIONES_RIESGO(posicion_id, fecha_evaluacion);
CREATE INDEX idx_eval_calificacion ON EVALUACIONES_RIESGO(calificacion_riesgo, var_95_monto);
CREATE INDEX idx_alertas_estatus_fecha ON ALERTAS_MITIGACION(estatus, fecha_alerta);

-- Particionamiento por año (PROPUESTA, NO EJECUTABLE con llaves foráneas):
-- ALTER TABLE EVALUACIONES_RIESGO PARTITION BY RANGE (YEAR(fecha_evaluacion)) (
--     PARTITION p_2025 VALUES LESS THAN (2026),
--     PARTITION p_2026 VALUES LESS THAN (2027),
--     PARTITION p_futuro VALUES LESS THAN MAXVALUE
-- );

-- Vista 1: Resumen de riesgo por cliente
CREATE OR REPLACE VIEW VW_RESUMEN_RIESGO_CLIENTE AS
SELECT c.cliente_id, c.nombre_completo, c.perfil_riesgo,
    COUNT(p.posicion_id) AS total_posiciones,
    SUM(p.valor_actual_mercado) AS capital_mercado_mxn,
    SUM(e.var_95_monto) AS var_95_acumulado,
    ROUND((SUM(e.var_95_monto) / SUM(p.valor_actual_mercado)) * 100, 2) AS porcentaje_riesgo
FROM CLIENTES_CARTERA c
JOIN POSICIONES_CARTERA p ON c.cliente_id = p.cliente_id
JOIN EVALUACIONES_RIESGO e ON p.posicion_id = e.posicion_id
WHERE c.estado = 'ACTIVO'
  AND e.evaluacion_id = (SELECT MAX(e2.evaluacion_id) FROM EVALUACIONES_RIESGO e2 WHERE e2.posicion_id = p.posicion_id)
GROUP BY c.cliente_id, c.nombre_completo, c.perfil_riesgo;

-- Vista 2: Alertas activas pendientes de atención
CREATE OR REPLACE VIEW VW_ALERTAS_ACTIVAS AS
SELECT a.alerta_id, a.fecha_alerta, c.nombre_completo AS cliente,
    i.clave_pizarra AS instrumento, e.calificacion_riesgo,
    e.var_95_monto, a.tipo_alerta, a.accion_sugerida, a.estatus
FROM ALERTAS_MITIGACION a
JOIN EVALUACIONES_RIESGO e ON a.evaluacion_id = e.evaluacion_id
JOIN POSICIONES_CARTERA p ON e.posicion_id = p.posicion_id
JOIN CLIENTES_CARTERA c ON p.cliente_id = c.cliente_id
JOIN INSTRUMENTOS_FINANCIEROS i ON p.instrumento_id = i.instrumento_id
WHERE a.estatus IN ('PENDIENTE', 'EN_REVISION');

-- Consultas rápidas usando las vistas:
-- SELECT * FROM VW_RESUMEN_RIESGO_CLIENTE ORDER BY porcentaje_riesgo DESC;
-- SELECT * FROM VW_ALERTAS_ACTIVAS ORDER BY var_95_monto DESC;

DELIMITER //

-- Procedimiento 1: Guardar evaluación y crear alerta automática si el riesgo es ALTO o CRITICO
CREATE PROCEDURE SP_RegistrarEvaluacionConAlerta(
    IN p_posicion_id INT, IN p_fecha_eval DATE, IN p_var_95 DECIMAL(15,2),
    IN p_volatilidad DECIMAL(6,4), IN p_prob_incump DECIMAL(5,4)
)
BEGIN
    DECLARE v_valor_mercado DECIMAL(15,2);
    DECLARE v_calificacion VARCHAR(10);
    DECLARE v_nueva_eval_id INT;
    DECLARE v_error_msg VARCHAR(255);
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        GET DIAGNOSTICS CONDITION 1 v_error_msg = MESSAGE_TEXT;
        SELECT CONCAT('ERROR (ROLLBACK ejecutado): ', v_error_msg) AS Resultado;
    END;
    START TRANSACTION;
    SELECT valor_actual_mercado INTO v_valor_mercado
    FROM POSICIONES_CARTERA WHERE posicion_id = p_posicion_id;
    IF v_valor_mercado IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La posición indicada no existe';
    END IF;
    IF p_var_95 < 0 OR p_prob_incump < 0 OR p_prob_incump > 1 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Datos de riesgo fuera de rango permitido';
    END IF;
    IF (p_var_95 / v_valor_mercado) >= 0.08 THEN SET v_calificacion = 'CRITICO';
    ELSEIF (p_var_95 / v_valor_mercado) >= 0.05 THEN SET v_calificacion = 'ALTO';
    ELSEIF (p_var_95 / v_valor_mercado) >= 0.025 THEN SET v_calificacion = 'MEDIO';
    ELSE SET v_calificacion = 'BAJO';
    END IF;
    INSERT INTO EVALUACIONES_RIESGO (posicion_id, fecha_evaluacion, var_95_monto, volatilidad_anualizada, probabilidad_incumplimiento, calificacion_riesgo)
    VALUES (p_posicion_id, p_fecha_eval, p_var_95, p_volatilidad, p_prob_incump, v_calificacion);
    SET v_nueva_eval_id = LAST_INSERT_ID();
    IF v_calificacion IN ('ALTO', 'CRITICO') THEN
        INSERT INTO ALERTAS_MITIGACION (evaluacion_id, fecha_alerta, tipo_alerta, accion_sugerida, estatus)
        VALUES (v_nueva_eval_id, p_fecha_eval, 'LIMITE_VAR',
                CONCAT('Revisión inmediata: exposición VaR clasificada como ', v_calificacion), 'PENDIENTE');
    END IF;
    COMMIT;
    SELECT CONCAT('ÉXITO (COMMIT): Evaluación #', v_nueva_eval_id, ' guardada con nivel ', v_calificacion) AS Resultado;
END //

-- Procedimiento 2: Actualizar valor de inversión y marcar la alerta como RESUELTA
CREATE PROCEDURE SP_EjecutarMitigacionAlerta(
    IN p_alerta_id INT, IN p_nuevo_valor_mercado DECIMAL(15,2)
)
BEGIN
    DECLARE v_posicion_id INT;
    DECLARE v_error_msg VARCHAR(255);
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        GET DIAGNOSTICS CONDITION 1 v_error_msg = MESSAGE_TEXT;
        SELECT CONCAT('ERROR (ROLLBACK): ', v_error_msg) AS Resultado;
    END;
    START TRANSACTION;
    SELECT e.posicion_id INTO v_posicion_id
    FROM ALERTAS_MITIGACION a
    JOIN EVALUACIONES_RIESGO e ON a.evaluacion_id = e.evaluacion_id
    WHERE a.alerta_id = p_alerta_id;
    IF v_posicion_id IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La alerta especificada no existe';
    END IF;
    UPDATE POSICIONES_CARTERA SET valor_actual_mercado = p_nuevo_valor_mercado
    WHERE posicion_id = v_posicion_id;
    UPDATE ALERTAS_MITIGACION SET estatus = 'RESUELTA' WHERE alerta_id = p_alerta_id;
    COMMIT;
    SELECT CONCAT('ÉXITO (COMMIT): Alerta #', p_alerta_id, ' resuelta y posición actualizada.') AS Resultado;
END //

DELIMITER ;

-- Ejemplos de uso:
-- CALL SP_RegistrarEvaluacionConAlerta(4, '2026-11-22', 16500.00, 0.2450, 0.0360);
-- CALL SP_RegistrarEvaluacionConAlerta(1, '2026-11-22', 5000.00, 0.0200, 1.4500); -- Falla y hace ROLLBACK
-- CALL SP_EjecutarMitigacionAlerta(3, 150000.00);
