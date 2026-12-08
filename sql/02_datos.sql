-- ============================================================
-- Datos de prueba: 6 clientes, 6 instrumentos, 9 posiciones,
-- 10 evaluaciones de riesgo y 4 alertas.
-- Los mismos datos están en ./data/ en formato CSV.
-- Ejecución: mysql -u root -p RISK_MANAGEMENT_DB < sql/02_datos.sql
-- ============================================================
USE RISK_MANAGEMENT_DB;

INSERT INTO CLIENTES_CARTERA (cliente_id, nombre_completo, rfc, perfil_riesgo, capital_invertido, fecha_registro, estado) VALUES
    (1, 'Grupo Industrial del Bajío S.A.', 'GIB180512HT4', 'MODERADO', 2500000.0, '2025-02-10', 'ACTIVO'),
    (2, 'Carlos Eduardo Mendoza Ríos', 'MERC850914PL2', 'AGRESIVO', 850000.0, '2025-04-18', 'ACTIVO'),
    (3, 'Inmobiliaria y Construcciones Tarasca', 'ICT121103MN8', 'CONSERVADOR', 4200000.0, '2025-06-05', 'ACTIVO'),
    (4, 'Sofía Valentina Herrera Domínguez', 'HEDS920327QW1', 'MODERADO', 620000.0, '2025-08-22', 'ACTIVO'),
    (5, 'Comercializadora Agropecuaria de Michoacán', 'CAM150719RT9', 'CONSERVADOR', 1900000.0, '2026-01-15', 'ACTIVO'),
    (6, 'Alejandro Morales Villaseñor', 'MOVA881201JK5', 'AGRESIVO', 1150000.0, '2026-03-04', 'INACTIVO');

INSERT INTO INSTRUMENTOS_FINANCIEROS (instrumento_id, clave_pizarra, nombre_instrumento, categoria, moneda, nivel_riesgo_base) VALUES
    (1, 'CETES28', 'Certificados de la Tesorería 28 Días', 'RENTA_FIJA', 'MXN', 1),
    (2, 'BONOSM10', 'Bono de Desarrollo del Gobierno Federal 10 Años', 'RENTA_FIJA', 'MXN', 2),
    (3, 'NAFTRAC', 'iShares NAFTRAC IPC México ETF', 'FONDO_INDEXADO', 'MXN', 3),
    (4, 'AMXL', 'América Móvil S.A.B. de C.V.', 'RENTA_VARIABLE', 'MXN', 4),
    (5, 'USDMXN', 'Contrato Futuro Dólar Estadounidense', 'DIVISAS', 'USD', 4),
    (6, 'NVDA', 'NVIDIA Corporation (SIC)', 'RENTA_VARIABLE', 'USD', 5);

INSERT INTO POSICIONES_CARTERA (posicion_id, cliente_id, instrumento_id, cantidad_titulos, precio_compra, valor_actual_mercado, fecha_adquisicion) VALUES
    (1, 1, 1, 150000, 9.92, 1500000.0, '2026-06-01'),
    (2, 1, 3, 18000, 54.5, 1000000.0, '2026-06-15'),
    (3, 2, 6, 320, 2150.0, 650000.0, '2026-07-10'),
    (4, 2, 4, 12000, 16.2, 200000.0, '2026-07-12'),
    (5, 3, 1, 300000, 9.95, 3000000.0, '2026-05-20'),
    (6, 3, 2, 12500, 96.8, 1200000.0, '2026-05-25'),
    (7, 4, 3, 7500, 55.1, 420000.0, '2026-08-01'),
    (8, 4, 5, 10000, 19.8, 200000.0, '2026-08-10'),
    (9, 5, 1, 190000, 9.94, 1900000.0, '2026-09-01');

INSERT INTO EVALUACIONES_RIESGO (evaluacion_id, posicion_id, fecha_evaluacion, var_95_monto, volatilidad_anualizada, probabilidad_incumplimiento, calificacion_riesgo) VALUES
    (1, 1, '2026-11-10', 4500.0, 0.018, 0.005, 'BAJO'),
    (2, 2, '2026-11-10', 38500.0, 0.145, 0.021, 'MEDIO'),
    (3, 3, '2026-11-12', 68250.0, 0.362, 0.048, 'CRITICO'),
    (4, 4, '2026-11-12', 14200.0, 0.224, 0.032, 'ALTO'),
    (5, 5, '2026-11-14', 8100.0, 0.0165, 0.004, 'BAJO'),
    (6, 6, '2026-11-14', 19400.0, 0.068, 0.012, 'BAJO'),
    (7, 7, '2026-11-15', 16800.0, 0.151, 0.022, 'MEDIO'),
    (8, 8, '2026-11-15', 15600.0, 0.189, 0.035, 'ALTO'),
    (9, 9, '2026-11-16', 5300.0, 0.017, 0.0045, 'BAJO'),
    (10, 3, '2026-11-20', 71500.0, 0.385, 0.052, 'CRITICO');

INSERT INTO ALERTAS_MITIGACION (alerta_id, evaluacion_id, fecha_alerta, tipo_alerta, accion_sugerida, estatus) VALUES
    (1, 3, '2026-11-12', 'LIMITE_VAR', 'Reducir exposición en NVDA en 25% y trasladar a CETES28', 'EN_REVISION'),
    (2, 4, '2026-11-12', 'VOLATILIDAD_ALTA', 'Activar orden Stop-Loss al 5% debajo del precio actual', 'RESUELTA'),
    (3, 8, '2026-11-15', 'CAIDA_MERCADO', 'Contratar cobertura cambiaria forward a 30 días', 'PENDIENTE'),
    (4, 10, '2026-11-20', 'CONCENTRACION', 'Rebalanceo urgente: el VaR supera el 10% del capital total', 'PENDIENTE');
