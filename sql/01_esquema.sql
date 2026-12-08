-- ============================================================
-- Sistema de Gestión de Riesgos Financieros
-- Base de datos: RISK_MANAGEMENT_DB  |  MySQL 8.0
-- Autora: Michelle Itandehui Fuentes Zavala
-- UMSNH, 5.º semestre, Sección 1
-- Ejecución: mysql -u root -p < sql/01_esquema.sql
--            y después sql/02_datos.sql, sql/04_vistas_procedimientos.sql
-- ============================================================
CREATE DATABASE IF NOT EXISTS RISK_MANAGEMENT_DB
    CHARACTER SET utf8mb4 COLLATE utf8mb4_spanish_ci;
USE RISK_MANAGEMENT_DB;

-- Tabla 1: Clientes de la cartera
CREATE TABLE CLIENTES_CARTERA (
    cliente_id INT AUTO_INCREMENT PRIMARY KEY,
    nombre_completo VARCHAR(120) NOT NULL,
    rfc VARCHAR(13) NOT NULL UNIQUE,
    perfil_riesgo ENUM('CONSERVADOR', 'MODERADO', 'AGRESIVO') NOT NULL,
    capital_invertido DECIMAL(15,2) NOT NULL CHECK (capital_invertido > 0),
    fecha_registro DATE NOT NULL,
    estado ENUM('ACTIVO', 'INACTIVO') DEFAULT 'ACTIVO'
);

-- Tabla 2: Instrumentos financieros
CREATE TABLE INSTRUMENTOS_FINANCIEROS (
    instrumento_id INT AUTO_INCREMENT PRIMARY KEY,
    clave_pizarra VARCHAR(15) NOT NULL UNIQUE,
    nombre_instrumento VARCHAR(100) NOT NULL,
    categoria ENUM('RENTA_FIJA', 'RENTA_VARIABLE', 'DIVISAS', 'FONDO_INDEXADO') NOT NULL,
    moneda VARCHAR(5) NOT NULL DEFAULT 'MXN',
    nivel_riesgo_base TINYINT NOT NULL CHECK (nivel_riesgo_base BETWEEN 1 AND 5)
);

-- Tabla 3: Posiciones en cartera
CREATE TABLE POSICIONES_CARTERA (
    posicion_id INT AUTO_INCREMENT PRIMARY KEY,
    cliente_id INT NOT NULL,
    instrumento_id INT NOT NULL,
    cantidad_titulos DECIMAL(14,4) NOT NULL CHECK (cantidad_titulos > 0),
    precio_compra DECIMAL(12,4) NOT NULL CHECK (precio_compra > 0),
    valor_actual_mercado DECIMAL(15,2) NOT NULL CHECK (valor_actual_mercado >= 0),
    fecha_adquisicion DATE NOT NULL,
    FOREIGN KEY (cliente_id) REFERENCES CLIENTES_CARTERA(cliente_id) ON DELETE CASCADE,
    FOREIGN KEY (instrumento_id) REFERENCES INSTRUMENTOS_FINANCIEROS(instrumento_id) ON DELETE RESTRICT,
    UNIQUE KEY uq_cliente_instrumento (cliente_id, instrumento_id)
);

-- Tabla 4: Evaluaciones de riesgo
CREATE TABLE EVALUACIONES_RIESGO (
    evaluacion_id INT AUTO_INCREMENT PRIMARY KEY,
    posicion_id INT NOT NULL,
    fecha_evaluacion DATE NOT NULL,
    var_95_monto DECIMAL(15,2) NOT NULL CHECK (var_95_monto >= 0),
    volatilidad_anualizada DECIMAL(6,4) NOT NULL CHECK (volatilidad_anualizada >= 0),
    probabilidad_incumplimiento DECIMAL(5,4) NOT NULL CHECK (probabilidad_incumplimiento BETWEEN 0 AND 1),
    calificacion_riesgo ENUM('BAJO', 'MEDIO', 'ALTO', 'CRITICO') NOT NULL,
    FOREIGN KEY (posicion_id) REFERENCES POSICIONES_CARTERA(posicion_id) ON DELETE CASCADE
);

-- Tabla 5: Alertas de mitigación
CREATE TABLE ALERTAS_MITIGACION (
    alerta_id INT AUTO_INCREMENT PRIMARY KEY,
    evaluacion_id INT NOT NULL,
    fecha_alerta DATE NOT NULL,
    tipo_alerta ENUM('LIMITE_VAR', 'VOLATILIDAD_ALTA', 'CONCENTRACION', 'CAIDA_MERCADO') NOT NULL,
    accion_sugerida VARCHAR(250) NOT NULL,
    estatus ENUM('PENDIENTE', 'EN_REVISION', 'RESUELTA') DEFAULT 'PENDIENTE',
    FOREIGN KEY (evaluacion_id) REFERENCES EVALUACIONES_RIESGO(evaluacion_id) ON DELETE CASCADE
);
