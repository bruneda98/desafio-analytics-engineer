/* =====================================================================
   MASTERPLOP · 02. Indicadores del negocio
   Fuente: dbo.vw_transac y dbo.vw_transac_pbi (ver 01_vistas.sql)
   Los montos están en USD y son netos: las devoluciones se restan.
   ===================================================================== */
USE Masterplop;
GO

/* ---------------------------------------------------------------------
   1. VOLUMEN
   Tarjetas con transacciones, por tipo y trimestre.
   DISTINCT: una tarjeta con muchas compras cuenta una sola vez.
   --------------------------------------------------------------------- */
SELECT
    product_type AS tipo_tarjeta,
    DATEPART(QUARTER, prch_date) AS trimestre,
    COUNT(DISTINCT card_id) AS tarjetas
FROM dbo.vw_transac
WHERE prch_date >= '20240101'
  AND prch_date <  '20240701'
GROUP BY product_type, DATEPART(QUARTER, prch_date)
ORDER BY tipo_tarjeta, trimestre;
GO

/* ---------------------------------------------------------------------
   2. TICKET TRIMESTRAL
   Gasto promedio por tarjeta de crédito en cada trimestre.
   Se divide entre tarjetas, no entre transacciones (por eso no es AVG).
   --------------------------------------------------------------------- */
SELECT
    DATEPART(QUARTER, prch_date) AS trimestre,
    COUNT(DISTINCT card_id) AS tarjetas,
    CAST(SUM(amt) / COUNT(DISTINCT card_id) AS DECIMAL(12, 2)) AS ticket_por_tarjeta
FROM dbo.vw_transac
WHERE product_type = N'Crédito'
  AND prch_date >= '20240101'
  AND prch_date <  '20240701'
GROUP BY DATEPART(QUARTER, prch_date)
ORDER BY trimestre;
GO

/* ---------------------------------------------------------------------
   3. TICKET REGIONAL
   Monto promedio por transacción de crédito, por producto, en Sudamérica.
   País = país de la tarjeta (ctry_card), es decir, el del cliente.
   --------------------------------------------------------------------- */
SELECT
    product_name AS producto,
    CAST(AVG(amt) AS DECIMAL(12, 2)) AS ticket_promedio
FROM dbo.vw_transac
WHERE product_type = N'Crédito'
  AND ctry_card IN (
      N'Argentina', N'Bolivia', N'Brasil', N'Chile', N'Colombia',
      N'Ecuador', N'Paraguay', N'Perú', N'Uruguay'
  )
GROUP BY product_name
ORDER BY producto;
GO

/* ---------------------------------------------------------------------
   4. TOP COMERCIOS
   Las 10 categorías (MCG) con mayor porcentaje del gasto.
   SUM(SUM(amt)) OVER () es el gasto de TODAS las categorías: TOP se
   aplica al final, así que el porcentaje no es solo sobre el Top 10.
   --------------------------------------------------------------------- */
SELECT TOP (10)
    mcg_name,
    SUM(amt) AS gasto,
    CAST(SUM(amt) * 100.0 / SUM(SUM(amt)) OVER () AS DECIMAL(5, 2)) AS porcentaje_gasto
FROM dbo.vw_transac_pbi
GROUP BY mcg_name
ORDER BY SUM(amt) DESC;
GO

/* ---------------------------------------------------------------------
   5. ADOPCIÓN TECNOLÓGICA
   Porcentaje del gasto hecho con contactless, por país del cliente.
   El CASE va dentro del SUM: si se filtrara en el WHERE se perdería el
   total y todos los países darían 100%.
   --------------------------------------------------------------------- */
SELECT
    ctry_card AS pais,
    CAST(SUM(CASE WHEN is_contactless = 1 THEN amt ELSE 0 END) * 100.0
        / NULLIF(SUM(amt), 0) AS DECIMAL(5, 2)) AS porcentaje_contactless
FROM dbo.vw_transac
GROUP BY ctry_card
ORDER BY porcentaje_contactless DESC;
GO
