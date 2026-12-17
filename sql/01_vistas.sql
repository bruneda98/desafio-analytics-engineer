/* =====================================================================
   MASTERPLOP · 01. Vistas de limpieza
   Tablas de origen: dbo.db_transac (CSV) y dbo.mcg_list (maestro de MCG).
   La tabla original no se modifica: toda la limpieza vive en las vistas.
   ===================================================================== */
USE Masterplop;
GO

/* ---------------------------------------------------------------------
   A. dbo.vw_transac: tipos de dato, textos y fechas unificados
   --------------------------------------------------------------------- */
CREATE OR ALTER VIEW dbo.vw_transac AS
SELECT
    CAST(t.card_id AS INT) AS card_id,
    t.product_name,

    -- tipo de producto viene en inglés/español y con o sin tilde
    CASE
        WHEN t.product_type IN (N'Credit', N'Credito', N'Crédito') THEN N'Crédito'
        WHEN t.product_type IN (N'Debit',  N'Debito',  N'Débito')  THEN N'Débito'
        ELSE N'Revisar'
    END AS product_type,

    CAST(t.amt AS DECIMAL(12, 2)) AS amt,
    -- montos negativos = devoluciones (se restan en los totales)
    CASE WHEN CAST(t.amt AS DECIMAL(12, 2)) < 0 THEN 1 ELSE 0 END AS es_devolucion,
    CAST(t.is_xb AS INT) AS is_xb,
    CAST(t.is_contactless AS INT) AS is_contactless,

    -- fecha en formato dd/mm/aaaa o dd-mm-aaaa
    CONVERT(DATE, REPLACE(t.prch_date, '-', '/'), 103) AS prch_date,
    -- hora con ':' o '.'
    CAST(REPLACE(t.prch_time, '.', ':') AS TIME(0)) AS prch_time,

    -- nombres de país unificados
    CASE t.ctry_card
        WHEN N'Brazil'               THEN N'Brasil'
        WHEN N'Mexico'               THEN N'México'
        WHEN N'Peru'                 THEN N'Perú'
        WHEN N'Panama'               THEN N'Panamá'
        WHEN N'Republica Dominicana' THEN N'República Dominicana'
        ELSE t.ctry_card
    END AS ctry_card,
    CASE t.ctry_mrch
        WHEN N'Brazil'               THEN N'Brasil'
        WHEN N'Mexico'               THEN N'México'
        WHEN N'Peru'                 THEN N'Perú'
        WHEN N'Panama'               THEN N'Panamá'
        WHEN N'Republica Dominicana' THEN N'República Dominicana'
        ELSE t.ctry_mrch
    END AS ctry_mrch,

    t.mrch,
    CAST(t.mcg_id AS INT) AS mcg_id
FROM dbo.db_transac AS t;
GO

/* ---------------------------------------------------------------------
   B. dbo.vw_transac_pbi: agrega trimestre, región y nombre de categoría
   LEFT JOIN: el MCG 35 no existe en el maestro; así su gasto no se pierde
   y aparece como "Sin categoría".
   --------------------------------------------------------------------- */
CREATE OR ALTER VIEW dbo.vw_transac_pbi AS
SELECT
    t.card_id,
    t.product_name,
    t.product_type,
    t.amt,
    t.es_devolucion,
    t.is_contactless,
    t.prch_date,
    CONCAT(YEAR(t.prch_date), '-Q', DATEPART(QUARTER, t.prch_date)) AS trimestre,
    t.ctry_card,
    t.ctry_mrch,
    CASE
        WHEN t.ctry_card IN (N'Argentina', N'Bolivia', N'Brasil', N'Chile', N'Colombia',
                             N'Ecuador', N'Paraguay', N'Perú', N'Uruguay')
        THEN N'Sudamérica'
        ELSE N'Centroamérica, México y Caribe'
    END AS region_tarjeta,
    t.mcg_id,
    COALESCE(m.mcg_name, N'Sin categoría') AS mcg_name
FROM dbo.vw_transac AS t
LEFT JOIN dbo.mcg_list AS m ON m.mcg = t.mcg_id;
GO

/* ---------------------------------------------------------------------
   C. Controles de calidad (resultado esperado en el comentario)
   --------------------------------------------------------------------- */
SELECT COUNT(*) AS filas,                                                           -- 2,400,000
       MIN(prch_date) AS desde,                                                     -- 2024-01-01
       MAX(prch_date) AS hasta,                                                     -- 2024-06-30
       SUM(CASE WHEN card_id IS NULL OR amt IS NULL OR prch_date IS NULL
                  OR ctry_card IS NULL OR ctry_mrch IS NULL THEN 1 ELSE 0 END) AS nulos,   -- 0
       SUM(CASE WHEN product_type = N'Revisar' THEN 1 ELSE 0 END) AS tipo_sin_clasificar   -- 0
FROM dbo.vw_transac;

-- Tarjetas con más de un país, tipo o producto: debe dar 0
SELECT COUNT(*) AS tarjetas_inconsistentes
FROM (
    SELECT card_id
    FROM dbo.vw_transac
    GROUP BY card_id
    HAVING COUNT(DISTINCT ctry_card) > 1
        OR COUNT(DISTINCT product_type) > 1
        OR COUNT(DISTINCT product_name) > 1
) AS t;
GO