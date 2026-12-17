/* =====================================================================
   MASTERPLOP · 03. Campaña de cashback, mayo 2024
   Regla: 7% del gasto del mes en comercios fuera de Chile, para tarjetas
   de crédito chilenas, con un máximo de 50 USD por tarjeta.
   ===================================================================== */
USE Masterplop;
GO

/* ---------------------------------------------------------------------
   A. COSTO TOTAL Y TARJETAS IMPACTADAS
   --------------------------------------------------------------------- */
WITH gasto_tarjeta AS (
    -- 1) Gasto neto de mayo: una fila por tarjeta
    SELECT card_id, SUM(amt) AS gasto_neto
    FROM dbo.vw_transac
    WHERE prch_date >= '20240501'
      AND prch_date <  '20240601'
      AND product_type = N'Crédito'
      AND ctry_card = N'Chile'
      AND ctry_mrch <> N'Chile'
    GROUP BY card_id
),
cashback_tarjeta AS (
    -- 2) 7% por tarjeta, con tope de 50 USD
    SELECT card_id, gasto_neto,
           CASE
               WHEN gasto_neto <= 0 THEN 0          -- más devoluciones que compras
               WHEN gasto_neto * 0.07 > 50 THEN 50  -- tope
               ELSE gasto_neto * 0.07
           END AS cashback
    FROM gasto_tarjeta
)
-- 3) Resumen: una sola fila
SELECT CAST(SUM(cashback) AS DECIMAL(12, 2)) AS costo_total,
       SUM(CASE WHEN cashback > 0 THEN 1 ELSE 0 END) AS tarjetas_con_cashback,
       SUM(CASE WHEN cashback = 50 THEN 1 ELSE 0 END) AS tarjetas_en_tope,
       CAST(SUM(gasto_neto) * 0.07 AS DECIMAL(12, 2)) AS costo_sin_tope
FROM cashback_tarjeta;
GO

/* ---------------------------------------------------------------------
   B. TARJETAS EN EL TOPE, POR PRODUCTO
   Se llega a 50 USD con un gasto de 50 / 0.07 = 714.29 USD.
   --------------------------------------------------------------------- */
WITH gasto_tarjeta AS (
    SELECT card_id, product_name, SUM(amt) AS gasto_neto
    FROM dbo.vw_transac
    WHERE prch_date >= '20240501'
      AND prch_date <  '20240601'
      AND product_type = N'Crédito'
      AND ctry_card = N'Chile'
      AND ctry_mrch <> N'Chile'
    GROUP BY card_id, product_name   -- cada tarjeta tiene un solo producto
)
SELECT product_name AS producto,
       COUNT(*) AS tarjetas,
       SUM(CASE WHEN gasto_neto * 0.07 >= 50 THEN 1 ELSE 0 END) AS tarjetas_en_tope,
       CAST(SUM(CASE WHEN gasto_neto * 0.07 >= 50 THEN 1 ELSE 0 END) * 100.0
            / COUNT(*) AS DECIMAL(5, 1)) AS porcentaje_en_tope
FROM gasto_tarjeta
GROUP BY product_name
ORDER BY producto;
GO

/* ---------------------------------------------------------------------
   C. ¿LA CAMPAÑA MOVIÓ EL GASTO?
   Crecimiento mensual del gasto de crédito fuera del país del cliente:
   Chile (con campaña en mayo) frente a los demás países (sin campaña).
   LAG trae el valor del mes anterior.
   --------------------------------------------------------------------- */
WITH gasto_mes AS (
    SELECT MONTH(prch_date) AS mes,
           SUM(CASE WHEN ctry_card =  N'Chile' THEN amt ELSE 0 END) AS chile,
           SUM(CASE WHEN ctry_card <> N'Chile' THEN amt ELSE 0 END) AS otros
    FROM dbo.vw_transac
    WHERE product_type = N'Crédito'
      AND ctry_mrch <> ctry_card
      AND prch_date >= '20240101'
      AND prch_date <  '20240701'
    GROUP BY MONTH(prch_date)
)
SELECT mes,
       CAST((chile / LAG(chile) OVER (ORDER BY mes) - 1) * 100 AS DECIMAL(5, 1)) AS crecimiento_chile,
       CAST((otros / LAG(otros) OVER (ORDER BY mes) - 1) * 100 AS DECIMAL(5, 1)) AS crecimiento_otros
FROM gasto_mes
ORDER BY mes;
GO
