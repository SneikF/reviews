# SentiData: Transformando reseñas en métricas

Proyecto de **Análisis de Bases de Datos** (Universidad Nacional de Colombia, 2026-II).

Juan David Güiza Niño · Juan Sebastián Ochoa Cicua · Deivy Alejandro Patarroyo Ramos · Esneider Fabián Sierra Alba

**Idea:** cada oración tiene un *centro* (el aspecto del que se habla) y palabras de opinión conectadas a él.
Cada palabra recibe una polaridad entre −1 y 1 (similaridad coseno con dos listas de semillas), que se ajusta
por negación e intensidad. Con esos valores se obtienen medidas por opinión, por reseña ($S\in[-1,1]$),
por aspecto y por producto, guardadas en una base de datos SQLite y consultadas con SQL.

## Estructura

| Ruta | Contenido |
|---|---|
| `paper/articulo.typ` | **Artículo principal** (Typst) |
| `paper/articulo_detallado.typ` | Versión anterior, más técnica (lee `paper/resultados/`) |
| `paper/figuras/` | Escudo y figuras |
| `paper/resultados/` | Cifras, tablas y figuras que genera el cuaderno (usadas por la versión detallada) |
| `notebooks/02_sentimiento_aspectos.ipynb` | Cuaderno: datos, base de datos, modelo, evaluación y análisis por producto |
| `src/nucleo.py` | Funciones del modelo (las mismas del cuaderno) y colecciones de palabras |
| `datos/` | Base de datos SQLite y muestra de reseñas (se generan; no se suben a git) |
| `references/` | Artículos de referencia |

## Cómo ejecutar

1. Abrir `notebooks/02_sentimiento_aspectos.ipynb` y ejecutar todo (15–25 min la primera vez: descarga los
   datos y hace el análisis sintáctico).
2. Compilar el artículo: `cd paper && typst compile articulo.typ`.

El artículo principal usa el método `centroide_base|B` del cuaderno (semillas base; adjetivos, verbos y
adverbios; promedio simple). Sus cifras están escritas en el documento y se calcularon sobre `datos/resenas.db`.

## Datos

[Amazon Reviews 2023](https://amazon-reviews-2023.github.io/), categoría `Appliances`: los 5 productos con más
calificaciones (al menos 10 000) que tienen al menos 300 reseñas escritas; 300 reseñas por producto (1 498 en total).
La sección 3 del cuaderno descarga y selecciona los datos automáticamente.
