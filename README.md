# Desafío Masterplop · Analytics Engineer

Análisis de un semestre de transacciones de tarjetas para la gerencia de Masterplop, con SQL Server y Power BI.

**Dashboard:** [descargar Masterplop.pbix](dashboard/Masterplop.pbix). Se abre con Power BI Desktop; incluye los datos, así que funciona sin conexión a SQL Server. Tiene dos hojas: **Resumen General** (visión del negocio, con filtros para explorar) y **Campaña Cashback** (el reto de mayo y los cinco indicadores, con cifras fijas).

**Uso de IA:** [AI_LOG.md](AI_LOG.md)

## Contenido del repositorio

| Archivo | Qué contiene |
|---|---|
| `sql/00_carga.sql` | Creación de la base y carga de los archivos originales |
| `sql/01_vistas.sql` | Vistas de limpieza y controles de calidad |
| `sql/02_indicadores.sql` | Los cinco indicadores |
| `sql/03_campana_cashback.sql` | Campaña de mayo: costo, tope por producto y efecto en el gasto |
| `dashboard/Masterplop.pbix` | Dashboard interactivo, con datos |
| `dashboard/Masterplop.pbip` y carpetas | Código fuente del dashboard: modelo, medidas DAX y hojas |
| `AI_LOG.md` | Cómo usé la IA |

## Cómo reproducirlo

1. En SQL Server 2017 o superior, ejecutar `sql/00_carga.sql` después de cambiar la ruta de los archivos. Todo se carga como texto, porque las fechas y horas traen formatos mezclados.
2. Ejecutar los otros tres archivos de `sql/` en orden.
3. Abrir `dashboard/Masterplop.pbip`, cambiar el servidor si hace falta y pulsar **Actualizar**.

Para ver el dashboard no hace falta nada de esto: basta con abrir el `.pbix`. Los archivos originales (CSV y Excel) no se incluyen en el repositorio.

# Justificación de negocio
Análisis de 2,400,000 transacciones y 59,997 tarjetas, de enero a junio de 2024. Los montos están en USD.

## 1. Respuesta al reto principal

**La campaña de mayo de 2024 le costó a Masterplop 178,470.91 USD y benefició a 4,029 tarjetas.**

| Dato | Valor |
|---|---|
| Costo total del cashback | 178,470.91 USD |
| Tarjetas que recibieron cashback | 4,029 |
| Tarjetas que llegaron al tope de 50 USD | 2,676 (66%) |
| Costo si no existiera el tope | 512,356.58 USD |
| Ahorro gracias al tope | 333,885.67 USD (65%) |

### Cómo se calculó

El cálculo está en `sql/03_campana_cashback.sql` y tiene tres pasos:

1. **Filtrar y sumar por tarjeta.** Se toman las compras de mayo, de tarjetas de crédito, emitidas en Chile (`ctry_card`) y hechas en comercios fuera de Chile (`ctry_mrch`). Luego se suma el gasto de cada tarjeta.
2. **Calcular el 7% y aplicar el tope.** Un `CASE` limita el cashback a 50 USD por tarjeta.
3. **Sumar el resultado.** Se obtiene el costo total y se cuentan las tarjetas.

### Qué decisiones cambian el resultado

| Instrucción | Por qué se usó | Qué pasaría sin ella |
|---|---|---|
| `GROUP BY card_id` antes del tope | El premio es "del mes" y el tope es "por tarjeta" | Con el tope por transacción, el costo subiría a 408,059 USD (+129%) |
| `CASE` con máximo de 50 | Es la letra chica de la campaña | El costo subiría a 512,357 USD (+187%) |
| `SUM(amt)` con montos negativos | Una compra devuelta no debe generar premio | El costo subiría 0.08% |
| `ctry_mrch <> 'Chile'` | El enunciado pide este campo | El campo `is_xb` solo marca cerca de la mitad de estas compras: el costo bajaría a 128,695 USD (-28%) |
| `>= '20240501'` y `< '20240601'` | Cubre el mes completo, sin depender del idioma del servidor | Un formato como `'01/05/2024'` puede leerse como 5 de enero |

## 2. Los cinco indicadores

Las consultas están en `sql/02_indicadores.sql`.

| Indicador | Instrucción principal | Resultado | Qué significa |
|---|---|---|---|
| **Volumen** | `COUNT(DISTINCT card_id)`: cuenta tarjetas, no compras | Crédito: 46,747 → 51,037. Débito: 8,224 → 8,960 | La base activa creció cerca de 9% |
| **Ticket trimestral** | `SUM(amt) / COUNT(DISTINCT card_id)`: gasto por tarjeta. Con `AVG(amt)` saldría el promedio por compra (169.06 → 223.15) | 3,229.40 → 5,019.38 USD | Cada tarjeta de crédito gastó 55% más |
| **Ticket regional** | `AVG(amt)`: promedio por transacción | De 67.59 (P1) a 1,008.62 USD (P5) | Una compra con P5 vale 15 veces una con P1 |
| **Top comercios** | `SUM(SUM(amt)) OVER ()`: porcentaje sobre el gasto total | Supermercados 22.16%, restaurantes 17.12%, entretenimiento 13.40% | Tres categorías concentran el 53% del gasto |
| **Adopción tecnológica** | `SUM(CASE WHEN is_contactless = 1 ...)`: separa el gasto contactless sin perder el total | Cinco países cerca de 70%; doce cerca de 20% | Hay dos grupos de países muy marcados |

## 3. Conclusiones y recomendaciones

1. **El tope protegió el presupuesto.** Evitó pagar 333,886 USD. *Recomendación: mantener un tope en próximas campañas.*
2. **No se ve un efecto claro en el gasto.** En mayo, el gasto de crédito fuera del país creció 22.1% en las tarjetas chilenas y 20.7% en las de los demás países, que no tenían campaña. *Recomendación: definir un grupo de control antes de repetirla.*
3. **El incentivo se agota pronto.** Con 714 USD de gasto (50 / 0.07) se llega al tope. Lo alcanzó el 66% de las tarjetas y el 99% de las P4 y P5. *Recomendación: evaluar topes distintos por producto.*
4. **El crecimiento viene del gasto por tarjeta.** En crédito, las tarjetas activas crecieron 9% y el gasto por tarjeta, 55%. *Recomendación: priorizar el uso de las tarjetas actuales.*
5. **El gasto está concentrado.** Supermercados, restaurantes y entretenimiento suman el 53%. *Recomendación: enfocar ahí las alianzas con comercios.*
6. **Contactless divide a los países en dos grupos.** México, Colombia, Brasil, Argentina y Chile rondan el 70%; los otros doce, el 20%. *Recomendación: investigar la causa en los países rezagados.*

## 4. Limpieza y supuestos

**Limpieza** (`sql/01_vistas.sql`). La tabla original no se modifica; todo se corrige en una vista:

- Fechas con `/` o `-` y horas con `:` o `.` se llevan a un solo formato.
- El tipo de tarjeta venía en inglés y español, con y sin tilde. Se unifica en Crédito y Débito.
- Los nombres de país se unifican (por ejemplo, Brazil y Brasil).

**Supuestos**

- **Devoluciones:** los montos negativos se restan. Las devoluciones de junio no se descuentan de la campaña, porque no hay un campo que las una a su compra original. Restarlas todas bajaría el costo solo 0.05%.
- **Tarjetas impactadas:** son las que recibieron cashback. Las que llegaron al tope se muestran como dato adicional.
- **País del cliente:** es el de la tarjeta (`ctry_card`). La campaña usa además el país del comercio (`ctry_mrch`), como pide el enunciado.
- **MCG 35:** no existe en el maestro. Se muestra como "Sin categoría" y cuenta en el total (0.5% del gasto), aunque no entra en el Top 10.
- **Orden de Adopción Tecnológica:** de mayor a menor porcentaje, para ver qué países lideran.

**Límites**

- La comparación entre Chile y los demás países es una referencia, no una prueba de causa y efecto.
- Los datos no incluyen ingresos ni márgenes, así que se conoce el costo de la campaña, pero no su rentabilidad.
- Con un solo semestre no se puede separar el crecimiento real de la estacionalidad.
