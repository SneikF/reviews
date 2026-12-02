# SentiData: Transformando reseñas en métricas

Proyecto de **Análisis de Bases de Datos** (Universidad Nacional de Colombia, 2026-II).

Juan David Güiza Niño · Juan Sebastián Ochoa Cicua · Deivy Alejandro Patarroyo Ramos · Esneider Fabián Sierra Alba

**Idea:** cada oración tiene un *centro* (el aspecto del que se habla) y palabras de opinión conectadas a él.
Cada palabra recibe una polaridad entre −1 y 1 (similaridad coseno con dos listas de veinte semillas), que se
ajusta por negación e intensidad. Con esos valores se obtienen medidas por opinión, por reseña, por aspecto y
por producto, guardadas en una base de datos SQLite y consultadas con SQL.

## Estructura

| Ruta | Contenido |
|---|---|
| `paper/sentiData_projecto.typ` | Artículo del proyecto (Typst) |
| `paper/figuras/` | Escudo y árbol de dependencias del ejemplo (`arbol_ejemplo.svg`, generado por `arbol_ejemplo.py`) |
| `paper/resultados.json` | Todas las cifras que muestra el artículo (lo escribe la sección 10 del cuaderno) |
| `notebooks/02_sentimiento_aspectos.ipynb` | Cuaderno: datos, base de datos, opiniones, medidas y comparación con las estrellas |
| `src/nucleo.py` | Reglas del modelo y colecciones de palabras (entre ellas, las 20 + 20 semillas) |
| `datos/` | Base de datos SQLite y muestra de reseñas (se generan; no se suben a git) |
| `references/kdd04-revSummary.pdf` | Hu y Liu (2004), referencia principal |

## Cómo ejecutar

1. Abrir `notebooks/02_sentimiento_aspectos.ipynb` y ejecutar todo (15–25 min la primera vez: descarga los
   datos y el modelo de lenguaje y hace el análisis sintáctico).
2. Al final el cuaderno compila el artículo; a mano: `cd paper && typst compile sentiData_projecto.typ`.

## Datos

[Amazon Reviews 2023](https://amazon-reviews-2023.github.io/), categoría `Appliances`: los 5 productos con más
calificaciones (al menos 10 000) que tienen al menos 300 reseñas escritas; 300 reseñas por producto (1 498 en total).
La sección 3 del cuaderno descarga y selecciona los datos automáticamente.
