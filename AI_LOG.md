# AI Log

Usé Claude (Claude Code) como tutor, revisor y asistente de desarrollo. Aquí explico qué le pedí, en qué me ayudó y qué decidí yo.

## Quién hizo qué

| Parte | Yo | IA |
|---|---|---|
| Reglas del negocio | Decidí restar devoluciones, usar `ctry_card` como país del cliente y mostrar el MCG 35 como "Sin categoría" | Midió cuánto cambiaba el resultado con cada lectura |
| Carga y limpieza | Cargué los datos y definí las vistas | Ordenó las vistas en un archivo, agregó los controles de calidad y escribió el script de carga |
| SQL de la campaña | Escribí los filtros y la agrupación por tarjeta, en varios intentos | Revisó cada intento y completó el tope de 50 USD y el resumen final, y agregó los análisis por producto y contra otros países |
| SQL de los indicadores | Escribí las cinco consultas; en las primeras partí de una estructura que me dio la IA | Dio la estructura de las primeras, las revisó y las ordenó en archivos |
| Dashboard | Definí el diseño a partir de un tablero mío, los colores y ajusté los textos | Dibujó el boceto y generó el modelo, las medidas DAX y las dos hojas |
| Documentación | Revisión final | Redactó el primer borrador del README y de este registro |

## Prompts que más me sirvieron

### 1. Pedir un tutor, no una respuesta

> "Actúa como mi tutor y revisor técnico (nivel senior Analytics Engineer). [...] Lógica de negocio y cálculos clave: NO me des la solución. Hazme preguntas o dame pistas progresivas."

**Qué destrabó:** entender la granularidad. Mi primer intento agrupaba por producto y fecha. Con las pistas llegué a que cada fila debía ser una tarjeta, porque el tope es por tarjeta.

### 2. Pedir una revisión con criterios fijos

> "Cuando escriba código, revísalo así: (a) ¿es correcto?, (b) ¿cumple el enunciado?, (c) ¿hay casos borde?, (d) ¿se puede simplificar?"

**Qué mejoró:** encontró errores que no daban ningún aviso.

| Mi versión | Problema | Corrección |
|---|---|---|
| `'01/05/2024'` | Según el idioma del servidor se lee como 5 de enero | Formato `'20240501'` |
| Volumen por `product_name` | Mezclaba crédito y débito | `product_type` |
| Ticket trimestral sin filtro | Incluía tarjetas de débito | `product_type = 'Crédito'` |

### 3. Medir las ambigüedades en lugar de suponer

> "Si una regla del enunciado es ambigua, no supongas: muéstrame las 2 lecturas posibles, cuánto cambia el resultado con cada una y pregúntame cuál elijo."

**Qué mejoró:** pude justificar mis decisiones con números. Aplicar el tope por transacción habría subido el costo 129%. En cambio, ignorar las devoluciones lo cambiaba solo 0.08%.

### 4. Dar una referencia y pedir un boceto antes de construir

> "Te voy a dar una referencia de un dashboard que ya he hecho. [...] Primero hacer un sketch de cómo quedaría plasmado en el Power BI."

**Qué destrabó:** el tiempo. Aprobé el diseño antes de construirlo. Al preparar las conclusiones, la IA propuso comparar Chile con los países sin campaña, y de ahí salió el hallazgo de que no se ve un efecto claro en el gasto.

### 5. Auditar la entrega con agentes

> "Agregar agentes para que hagan una auditoría para ver que hayamos cumplido con todos los requerimientos que nos dan las instrucciones."

Tres agentes de IA compararon la entrega con el PDF del desafío, cada uno por separado y sin poder modificar los archivos de la entrega.

| Agente | Qué revisó | Qué encontró | Qué se corrigió |
|---|---|---|---|
| SQL y cifras | Recalculó los indicadores y la campaña desde el CSV original, con Python | Todo coincide, pero faltaba explicar cómo cargar los datos | Se agregó `sql/00_carga.sql` |
| Dashboard | Indicadores, medidas, colores, textos y posiciones | Una tilde, una imagen duplicada y cifras de campaña que no responden a los filtros sin avisarlo | Quité los filtros de la hoja de campaña, porque responde preguntas con cifras fijas, y los dejé solo en Resumen General |
| Documentación | README, AI Log y coherencia con el código | Faltaba cuantificar el impacto de `is_xb` y precisar qué hizo la IA | Se actualizaron el README y este registro |

**Qué mejoró:** los cálculos quedaron confirmados por un segundo camino, independiente de SQL Server. Las sugerencias también se comprobaron: un agente indicó que los cinco indicadores estaban en la hoja Resumen General, y en realidad están en Campaña Cashback.

## Cómo verifiqué lo que hizo la IA

- Las consultas se ejecutaron completas contra la base y los indicadores se compararon con las medidas del dashboard: coinciden.
- Se hicieron controles de calidad: 2,400,000 filas, sin nulos en los campos clave y sin tarjetas con más de un país, tipo o producto.

**La IA también se equivocó.** Primero afirmó que el MCG 35 debía aparecer en el Top 10 como "Sin categoría". Al revisar los datos, estaba en el puesto 17 con 0.5% del gasto. El `LEFT JOIN` sigue siendo necesario, pero para que ese gasto cuente en el total.

## Qué aprendí

- Definir qué representa cada fila antes de escribir el `GROUP BY`.
- Una consulta que ejecuta sin errores no siempre responde la pregunta.
- Tener un número de control para cada indicador antes de pasar al dashboard.
