# Sistema de Gestión de Riesgos Financieros

Base de datos en **MySQL 8.0** (`RISK_MANAGEMENT_DB`) para llevar el control de las inversiones y los riesgos financieros de una firma de asesoría patrimonial: clientes, activos, posiciones, evaluaciones de riesgo (VaR 95%, volatilidad y probabilidad de incumplimiento) y alertas de mitigación.

> Autora: **Michelle Itandehui Fuentes Zavala** — UMSNH, 5.º semestre, Sección 1, Administración y manejo de Bases de Datos.
> Este es el proyecto 1 de mi portafolio. Los otros dos son [seguros-vida-reservas-actuariales](https://github.com/michelleitandehui-sketch/seguros-vida-reservas-actuariales) y [pensiones-anualidades](https://github.com/michelleitandehui-sketch/pensiones-anualidades).

## Qué resuelve

- **Control de inversiones:** cuánto dinero tiene cada cliente, en qué activos está invertido y si va ganando o perdiendo.
- **Medición de riesgo:** VaR 95% y volatilidad por posición, para detectar a tiempo si un cliente corre demasiado peligro.
- **Alertas automáticas:** cuando una evaluación sale ALTO o CRITICO, el sistema crea una alerta con una recomendación para proteger el capital.
- **Orden y seguridad:** llaves primarias, llaves foráneas y reglas `CHECK` y `UNIQUE` evitan datos duplicados o erróneos.

## Estructura del repositorio

```text
gestion-riesgos-financieros/
├── README.md                      # este archivo
├── docs/
│   └── documento-teorico.md       # por qué, para qué y cómo (marco teórico y metodología)
├── sql/
│   ├── 01_esquema.sql             # creación de la base y las 5 tablas
│   ├── 02_datos.sql               # datos de prueba (6 clientes, 6 instrumentos, 9 posiciones, 10 evaluaciones, 4 alertas)
│   ├── 03_consultas.sql           # 15 consultas de análisis
│   └── 04_vistas_procedimientos.sql  # índices, 2 vistas y 2 procedimientos con transacciones
├── data/
│   ├── clientes_cartera.csv
│   ├── instrumentos_financieros.csv
│   ├── posiciones_cartera.csv
│   ├── evaluaciones_riesgo.csv
│   └── alertas_mitigacion.csv
└── verificacion/
    └── resultados.md              # resultados esperados de las 15 consultas, ya verificados
```

## Requisitos

- MySQL 8.0 (o MariaDB 10.6+) y un cliente MySQL (`mysql` en terminal, MySQL Workbench o similar).
- No se necesita ninguna librería extra. Todas las rutas son relativas (`./sql/...`, `./data/...`).

## Cómo ejecutarlo, paso a paso

```bash
1. Entrar a la carpeta del proyecto
cd gestion-riesgos-financieros

2. Crear las tablas
mysql -u root -p < sql/01_esquema.sql

3. Cargar los datos de prueba
mysql -u root -p RISK_MANAGEMENT_DB < sql/02_datos.sql

4. Crear índices, vistas y procedimientos
mysql -u root -p RISK_MANAGEMENT_DB < sql/04_vistas_procedimientos.sql

5. Correr las 15 consultas de análisis
mysql -u root -p RISK_MANAGEMENT_DB < sql/03_consultas.sql
```

En MySQL Workbench es lo mismo: abrir cada archivo `.sql` en orden (01, 02, 04 y luego 03) y ejecutarlo.

## Para probar los procedimientos:

```sql
USE RISK_MANAGEMENT_DB;
CALL SP_RegistrarEvaluacionConAlerta(4, '2026-11-22', 16500.00, 0.2450, 0.0360);
CALL SP_RegistrarEvaluacionConAlerta(1, '2026-11-22', 5000.00, 0.0200, 1.4500); -- falla y hace ROLLBACK
CALL SP_EjecutarMitigacionAlerta(3, 150000.00);
```

## Resultados principales (verificados)

| Dato | Valor |
|---|---|
| Clientes activos | 5 de 6 |
| Capital administrado (valor de mercado) | $10,070,000 MXN |
| VaR 95% global (última evaluación por posición) | $193,900 MXN (1.93%) |
| Cliente con más riesgo | Carlos Eduardo Mendoza Ríos: 10.08% de su capital (76.47% concentrado en NVDA) |
| Clientes conservadores | Menos de 0.70% de riesgo |
| Alertas activas (pendientes o en revisión) | 3 de 4 |

Los resultados completos de las 15 consultas están en [`verification/resultados.md`](verification/resultados.md).

## Diseño (resumen)

5 tablas en 3FN, relaciones 1:N: un cliente tiene varias posiciones, cada posición varias evaluaciones y una evaluación riesgosa puede generar alertas. El documento teórico en [`docs/documento-teorico.md`](docs/documento-teorico.md) explica la normalización, el VaR 95%, los índices, las vistas y las transacciones con `COMMIT` y `ROLLBACK`.

Nota sobre el particionamiento

En el proyecto original se proponía particionar `EVALUACIONES_RIESGO` por año. En MySQL 8 eso no se puede aplicar a una tabla con llaves foráneas, así que en `sql/04_vistas_procedimientos.sql` quedó como propuesta comentada y no se ejecuta, para que el script corra sin errores. El detalle está en `verificacion/resultados.md`.