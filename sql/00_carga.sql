/* =====================================================================
   MASTERPLOP · 00. Carga de los archivos originales
   Antes de ejecutar:
   - Cambiar C:\datos\ por la carpeta donde están los archivos.
   - Guardar mcg_list.xlsx como mcg_list.csv (CSV UTF-8).
   ===================================================================== */
IF DB_ID(N'Masterplop') IS NULL
    CREATE DATABASE Masterplop;
GO
USE Masterplop;
GO

-- Todo entra como texto: las fechas, horas y tipos vienen en varios formatos
-- y se convierten después, en 01_vistas.sql.
-- Si la tabla ya existe, el bloque se detiene y no duplica filas.
CREATE TABLE dbo.db_transac (
    card_id        NVARCHAR(MAX),
    product_name   NVARCHAR(MAX),
    product_type   NVARCHAR(MAX),
    amt            NVARCHAR(MAX),
    is_xb          NVARCHAR(MAX),
    is_contactless NVARCHAR(MAX),
    prch_date      NVARCHAR(MAX),
    prch_time      NVARCHAR(MAX),
    ctry_card      NVARCHAR(50),
    ctry_mrch      NVARCHAR(50),
    mrch           NVARCHAR(50),
    mcg_id         NVARCHAR(MAX)
);

-- FORMAT = 'CSV' respeta las comas dentro de comillas (nombres de comercio)
-- CODEPAGE 65001 = UTF-8, para conservar las tildes
BULK INSERT dbo.db_transac
FROM 'C:\datos\db_transac.csv'
WITH (FORMAT = 'CSV', FIRSTROW = 2, CODEPAGE = '65001', TABLOCK);
GO

CREATE TABLE dbo.mcg_list (
    mcg      TINYINT,
    mcg_name NVARCHAR(50)
);

BULK INSERT dbo.mcg_list
FROM 'C:\datos\mcg_list.csv'
WITH (FORMAT = 'CSV', FIRSTROW = 2, CODEPAGE = '65001');
GO

-- Control: 2,400,000 transacciones y 25 categorías
SELECT (SELECT COUNT(*) FROM dbo.db_transac) AS transacciones,
       (SELECT COUNT(*) FROM dbo.mcg_list)   AS categorias;
GO
