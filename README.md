# SentiData: Transformando reseñas en métricas

Proyecto de **Análisis de Bases de Datos** (Universidad Nacional de Colombia, 2026-II) — prototipo inicial.

Juan David Güiza Niño · Juan Sebastián Ochoa Cicua · Deivy Alejandro Patarroyo Ramos · Esneider Fabián Sierra Alba

**Idea:** cada oración tiene un *centro* (el aspecto del que se habla) y palabras de opinión conectadas a él.
La polaridad de cada palabra se mide con similaridad coseno frente a dos listas de sinónimos (equivale a
proyectarla sobre un eje positivo–negativo); la puntuación de la reseña, $S\in[-1,1]$, es un promedio ponderado.

## Estructura

| Ruta | Contenido |
|---|---|
| `notebooks/02_sentimiento_aspectos.ipynb` | Cuaderno: datos, base de datos, modelo, evaluación, análisis por producto y exportación |
| `src/nucleo.py` | Funciones del modelo (las mismas del cuaderno) |
| `paper/articulo.typ` | Documento en Typst (diseño SentiData) |
| `paper/figuras/` | Escudo y figuras fijas del documento |
| `paper/resultados/resultados.json` | Cifras, tablas y figuras que genera el cuaderno |
| `datos/` | Base de datos SQLite y muestra de reseñas (se generan; no se suben a git) |
| `references/` | Artículos de referencia |

## Cómo ejecutar

1. Abrir `notebooks/02_sentimiento_aspectos.ipynb` y ejecutar todo (15–25 min la primera vez).
2. Los resultados quedan en `paper/resultados/` y al final se compila `paper/articulo.pdf` con Typst
   (comando `typst` o, si no está, el paquete de Python `typst`).
3. Para compilar a mano: `cd paper && typst compile articulo.typ`.

## Datos

[Amazon Reviews 2023](https://amazon-reviews-2023.github.io/), categoría `Appliances`: los 5 productos con más
calificaciones (al menos 10 000) que tienen al menos 300 reseñas escritas; 300 reseñas por producto.
Producto de ejemplo: everydrop by Whirlpool Filter 1 (`B00UXG4WR8`).
