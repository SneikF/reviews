// =====================================================================
// SentiData — versión detallada (anterior). El artículo principal es articulo.typ
// Los números, tablas y figuras de resultados se leen de resultados/resultados.json,
// que escribe el cuaderno notebooks/02_sentimiento_aspectos.ipynb.
// Compilar:  typst compile articulo.typ
// =====================================================================

#let mostrar_notas = false   // true muestra las notas internas del grupo

// ---------------------------------------------------------------- formato
#set document(title: "SentiData: Transformando reseñas en métricas", author: (
  "Juan David Güiza Niño", "Juan Sebastián Ochoa Cicua",
  "Deivy Alejandro Patarroyo Ramos", "Esneider Fabián Sierra Alba"))
#set page(paper: "a4", margin: (x: 2.4cm, top: 2.2cm, bottom: 2.4cm), numbering: "1")
#set text(font: "New Computer Modern", size: 11pt, lang: "es")
#set par(justify: true, leading: 0.62em)
#set heading(numbering: none)
#show heading.where(level: 1): it => block(above: 1.3em, below: 0.7em, text(size: 15pt, weight: "bold", it.body))
#show heading.where(level: 2): it => block(above: 1.0em, below: 0.6em, text(size: 12.5pt, weight: "bold", it.body))
#set list(indent: 0.4em)
#set enum(indent: 0.4em)
#show raw.where(block: false): set text(size: 9.5pt)
#show raw.where(block: true): set text(size: 8.5pt)
#show raw.where(block: true): it => block(fill: luma(246), inset: 7pt, radius: 2pt, width: 100%, it)
#show figure.where(kind: image): set figure(supplement: [Figura])
#show figure.where(kind: table): set figure(supplement: [Tabla])
#show figure.where(kind: table): set figure.caption(position: top)
#show figure.caption: set text(size: 9.5pt)
#set table(stroke: none)

// ---------------------------------------------------------------- resultados del cuaderno
#let R = json("resultados/resultados.json")
#let pend = text(fill: rgb("#a01010"))[\[pendiente\]]
#let dato(clave) = {
  let x = R.at("valores", default: (:)).at(clave, default: none)
  if x == none { pend } else { x }
}
#let tabla(clave, encabezado, columnas: auto, alinear: auto, cursiva: ()) = {
  let tablas = R.at("tablas", default: (:))
  let filas = tablas.at(clave, default: ())
  let resaltar = tablas.at(clave + "_resaltar", default: ())
  let n = encabezado.len()
  let celdas = if filas.len() == 0 {
    (table.cell(colspan: n, align: center, pend),)
  } else {
    filas.enumerate().map(((i, fila)) => fila.enumerate().map(((j, c)) => {
      let t = [#c]
      if j in cursiva { t = emph(t) }
      if i in resaltar { t = strong(t) }
      t
    })).flatten()
  }
  let cols = if columnas == auto { n } else { columnas }
  table(
    columns: cols,
    align: alinear,
    inset: (x: 5pt, y: 3.2pt),
    table.hline(stroke: 0.8pt),
    table.header(..encabezado.map(h => strong(h))),
    table.hline(stroke: 0.5pt),
    ..celdas,
    table.hline(stroke: 0.8pt),
  )
}
#let figura_res(clave, ancho) = {
  let ruta = R.at("figuras", default: (:)).at(clave, default: none)
  if ruta == none {
    rect(width: 75%, height: 2.6cm, stroke: 0.5pt + gray)[#align(center + horizon, pend)]
  } else {
    image(ruta, width: ancho)
  }
}
#let vader_palabras(clave) = {
  let ps = R.at("vader_palabras", default: (:)).at(clave, default: none)
  if ps == none { pend } else if ps.len() == 0 { [ninguna] } else {
    ps.map(((w, s)) => [#emph(w) (#s)]).join([, ])
  }
}

// ---------------------------------------------------------------- recuadros
#let ejemplo(titulo, cuerpo) = block(
  fill: rgb("#eef3fa"), stroke: (left: 2pt + rgb("#1f4e79")), inset: 9pt, radius: 2pt,
  width: 100%, breakable: true)[
  #text(weight: "bold", fill: rgb("#1f4e79"))[Ejemplo: #titulo] \
  #set text(size: 10pt)
  #cuerpo
]
#let obtenido = [*Qué se obtuvo.* ]
#let nota(cuerpo) = if mostrar_notas {
  block(fill: rgb("#fdf0f0"), stroke: 0.5pt + rgb("#a01010"), inset: 7pt, radius: 2pt, width: 100%)[
    #set text(size: 9.5pt)
    *Nota para el grupo:* #cuerpo
  ]
}
#let cit(..n) = "[" + n.pos().map(str).join(", ") + "]"
#let notas(s) = text(size: 9pt, fill: luma(90))[(Notas #s)]

// =====================================================================
// Encabezado (estilo SentiData)
// =====================================================================
#grid(
  columns: (1fr, 1fr),
  align: (left + horizon, right + horizon),
  image("figuras/escudo_unal.jpg", width: 4.4cm),
  [
    #smallcaps[Universidad Nacional de Colombia] \
    Departamento de Matemáticas \
    Análisis de Bases de Datos \
    2026-II
  ],
)

#v(0.8em)
#text(size: 17pt, weight: "bold")[SentiData: Transformando reseñas en métricas.]
#v(-0.4em)
#text(size: 12pt)[Sentimiento por aspectos con ejes semánticos]
#v(-0.2em)
#line(length: 100%, stroke: 0.9pt)
#v(0.3em)

Juan David Güiza Niño

Juan Sebastián Ochoa Cicua

Deivy Alejandro Patarroyo Ramos

Esneider Fabián Sierra Alba

#v(0.4em)
#block(fill: luma(244), stroke: 0.5pt + luma(170), inset: 8pt, radius: 2pt, width: 100%)[
  #set text(size: 10pt)
  *Resumen.* Proponemos una medida del sentimiento de cada reseña, $S in [-1, 1]$, que conecta cada palabra de opinión con el aspecto del que habla y mide su polaridad proyectándola sobre un eje positivo--negativo de vectores de palabras. Los resultados se guardan en una base de datos relacional en FNBC y se analizan con SQL. Sobre #dato("NResenas") reseñas de #dato("NProductos") productos de Amazon, la mejor configuración (eje de #dato("MejorEje"), #dato("MejorConfig")) alcanza un F1 macro de #dato("MejorFMacro") y una correlación de #dato("MejorSpearman") con las estrellas, al nivel del léxico de Hu y Liu y por debajo de VADER y de un clasificador supervisado, con la ventaja de indicar sobre qué aspecto recae cada opinión. Las cifras, tablas y gráficas se generan al ejecutar el cuaderno `02_sentimiento_aspectos.ipynb` (resultados del #dato("FechaEjecucion")); las referencias del tipo #notas("3.5") remiten a las notas de clase del curso #cit(11).
]

// =====================================================================
= Descripción del Problema

Las plataformas de comercio electrónico generan grandes volúmenes de reseñas que combinan una calificación de 1 a 5 estrellas con texto libre. Ambas fuentes no siempre coinciden: un cliente puede dar cinco estrellas y quejarse en el texto, o viceversa. Además, las estrellas no dicen _qué_ le gustó o le disgustó al cliente, y un producto popular tiene decenas de miles de reseñas que nadie puede leer #cit(5).

Nuestra idea es que *una oración tiene un centro ---el objeto del que se habla--- y palabras conectadas a él que expresan una opinión*. En "_the water and ice taste terrible_" el centro es _water_ y la opinión _terrible_. Es una versión de las ideas de Hu y Liu #cit(5), que resumen reseñas por características del producto, y de Turney #cit(13), que mide la orientación de una palabra comparándola con _excellent_ y _poor_. Si medimos cuán positiva es cada palabra de opinión, podemos resumir cada reseña en una cifra $S in [-1, 1]$, y también cada aspecto y cada producto, guardarlas en una base de datos y consultarlas con SQL.

*Producto de ejemplo.* A lo largo del documento seguimos un producto real: el filtro de agua y hielo para nevera _everydrop by Whirlpool Ice and Water Refrigerator Filter 1_ (modelo EDR1RXD1, ASIN `B00UXG4WR8`), con 90 203 calificaciones y un promedio de 4,7 estrellas en Amazon, y dos de sus reseñas (@tab-ejemplo).

#figure(kind: table,
  table(
    columns: (auto, auto, 1fr),
    align: (center, center, left),
    inset: (x: 5pt, y: 3.5pt),
    table.hline(stroke: 0.8pt),
    table.header([*Estrellas*], [*Fecha*], [*Título y texto*]),
    table.hline(stroke: 0.5pt),
    [5], [17/01/2021], [*Great product, great value!* _Tastes great! I'm very sensitive to water minerals and this is the best tasting filter I've found! Very easy to install and use, plenty of tutorials on YouTube if you're confused. Best value on Amazon!_],
    [1], [16/12/2022], [*Awful tasting water and ice.* _I just installed this last week and the water and ice taste terrible. I always keep a new one on hand, so my return date is up. Hopefully the company reads this and sends me a replacement!_],
    table.hline(stroke: 0.8pt),
  ),
  caption: [Las dos reseñas del ejemplo (texto original).],
) <tab-ejemplo>

// =====================================================================
= Objetivos

== Objetivo General
Diseñar e implementar un sistema que asigne a cada reseña de un producto una cifra que resuma su sentimiento, integrando una base de datos relacional con técnicas de minería de texto, de modo que el sentimiento pueda analizarse por producto, por aspecto y frente a las estrellas mediante consultas SQL.

== Objetivos Específicos
- Diseñar un modelo de base de datos relacional normalizado que almacene productos, reseñas, opiniones y los resultados del análisis.
- Implementar un proceso de extracción, transformación y carga que pueble la base de datos a partir de Amazon Reviews 2023.
- Medir la polaridad de las palabras de opinión con similaridad coseno y comparar tres formas de construir el eje positivo--negativo (centroides, componentes principales y regresión logística).
- Comparar el modelo con métodos basados en léxico (Hu y Liu, VADER) y en aprendizaje automático supervisado (TF-IDF con regresión logística) mediante precisión, exhaustividad y F1.
- Cruzar el sentimiento con productos, aspectos, estrellas y fecha mediante consultas SQL, y presentar los hallazgos con tablas y gráficas.

// =====================================================================
= Datos

Usamos Amazon Reviews 2023 #cit(4), publicado por el McAuley Lab: 571 millones de reseñas en 33 categorías. Cada reseña tiene estrellas, título, texto, código del producto (`parent_asin`), usuario, fecha, compra verificada y votos de utilidad; un archivo de metadatos describe cada producto, incluido su número total de calificaciones (`rating_number`).

*Selección de productos.* Buscamos productos con muchas calificaciones y con suficientes reseñas escritas. En la categoría #dato("Categoria") (electrodomésticos y repuestos):
+ Se leen los metadatos de toda la categoría y se toman como candidatos los 25 productos con más calificaciones, todos con al menos 10 000.
+ Se recorren las #dato("NLeidas") reseñas de la categoría. Para cada candidato se cuentan sus reseñas escritas y se toma una muestra aleatoria de 300 con el _muestreo de reservorio_: la reseña número $k$ de un producto entra en la muestra con probabilidad $300 \/ k$, reemplazando a una elegida al azar, de modo que al final todas tuvieron la misma probabilidad de quedar.
+ Se eligen los #dato("NProductos") candidatos más calificados con al menos 300 reseñas escritas (@tab-productos).

*¿Por qué 1 500 reseñas (300 por producto)?*
- *Promedio por producto.* El promedio de $S$ con $n$ reseñas tiene un margen de error aproximado de $plus.minus 2 sigma \/ sqrt(n)$ #notas("6.2"). Con $sigma approx "0,6"$, el margen es $plus.minus "0,12"$ con 100 reseñas y $plus.minus "0,07"$ con 300.
- *Reseñas negativas.* Sólo cerca del 10 % de las reseñas tiene 1--2 estrellas. Con 1 500 reseñas y 30 % de prueba quedan unas 45 negativas para evaluar; con 500 quedarían unas 15, y un solo error movería el resultado 7 puntos.
- *Modelos que se entrenan.* El eje logístico y el clasificador TF-IDF aprenden del 70 % restante y necesitan ejemplos de quejas.

Las #dato("NResenas") reseñas se dividen al azar, de forma estratificada por estrellas, en entrenamiento (#dato("NEntrenamiento")) y prueba (#dato("NPrueba")).

#figure(kind: table,
  tabla("productos", ([Id], [Producto], [ASIN], [Calif.], [Prom.], [Estrellas], [$overline(S)$], [$hat(r)$]),
    columnas: (auto, 1fr, auto, auto, auto, auto, auto, auto),
    alinear: (left, left, left, right, right, right, right, right)),
  caption: [Productos analizados. Calificaciones y promedio: Amazon. Las demás columnas se calculan sobre las reseñas de la muestra que tienen al menos una opinión (entre 248 y 276 de las 300 de cada producto); $hat(r) = 3 + 2 overline(S)$.],
) <tab-productos>

// =====================================================================
= Base de Datos

Siguiendo la notación de las notas #notas("3.1"), los esquemas de relación son (clave primaria en primer lugar):
- `Productos(parent_asin, id_corto, titulo, tienda, precio, calificacion_promedio, n_calificaciones)`
- `Resenas(resena_id, parent_asin, user_id, estrellas, titulo, texto, marca_tiempo, compra_verificada, votos_utiles, particion)`
- `Opiniones(opinion_id, resena_id, fuente, oracion, aspecto, palabra, tipo, negada, intensidad)`
- `Ejes(eje, descripcion, n_pos, n_neg)` y `Polaridades((palabra, eje), polaridad)`
- `Metodos(metodo, familia, descripcion)` y `Puntuaciones((resena_id, metodo), puntuacion, n_opiniones)`

`Resenas.parent_asin`, `Opiniones.resena_id`, `Polaridades.eje`, `Puntuaciones.resena_id` y `Puntuaciones.metodo` son claves foráneas.

*¿Por qué la polaridad tiene su propia relación?* Si la guardáramos junto a cada opinión, en una relación `R(opinion_id, resena_id, aspecto, palabra, tipo, negada, intensidad, eje, polaridad)`, tendríamos las dependencias funcionales #notas("3.5.1.4")
$ F = lr(\{ "opinion_id" -> "resena_id aspecto palabra tipo negada intensidad", quad "palabra eje" -> "polaridad" \}). $
Con el algoritmo de clausura #notas("3.5.1.9"), para $alpha = \{"opinion_id", "eje"\}$: la primera dependencia agrega `resena_id`, `aspecto`, `palabra`, `tipo`, `negada` e `intensidad`; como ahora $\{"palabra", "eje"\} subset.eq alpha^+$, la segunda agrega polaridad. Así $alpha^+$ contiene todos los atributos y $alpha$ es clave. En cambio $\{"palabra", "eje"\}^+ = \{"palabra", "eje", "polaridad"\}$ no es superclave, de modo que $"palabra eje" -> "polaridad"$ viola la forma normal de Boyce--Codd, y también la tercera forma normal, porque polaridad no forma parte de ninguna clave. En la práctica, la polaridad de _great_ se repetiría en cada una de sus cientos de apariciones. Por eso se descompone en `Opiniones` y `Polaridades`.

*Consultas en álgebra relacional.* Las consultas combinan selección, proyección y join #notas("3.2"). Las opiniones de la reseña $k$ con su polaridad en el eje $e$ son
$ Pi_("aspecto, palabra, polaridad") (sigma_("resena_id" = k ∧ "eje" = e) ("Opiniones" ⋈ "Polaridades")), $
donde el join natural une por el atributo común `palabra`. La puntuación de cada reseña promedia esas filas por `resena_id` (`GROUP BY` en SQL; ver el anexo).

#ejemplo[la reseña de 1 estrella en la base de datos][
  La reseña _Awful tasting water and ice_ es la tupla con `resena_id` = #dato("EjNegId") en `Resenas`. Sus opiniones en `Opiniones`:
  #align(center, tabla("bd_opiniones", ([`opinion_id`], [`resena_id`], [`fuente`], [`aspecto`], [`palabra`], [`tipo`], [`negada`], [`intensidad`]),
    alinear: (right, right, left, left, left, left, right, right), cursiva: (4,)))
  Sus palabras en `Polaridades` (eje #dato("EjeReal")):
  #align(center, tabla("bd_polaridades", ([`palabra`], [`eje`], [`polaridad`]), alinear: (left, left, right), cursiva: (0,)))
  Y una tupla en `Puntuaciones` por cada método:
  #align(center, tabla("bd_puntuaciones", ([`resena_id`], [`metodo`], [`puntuacion`], [`n_opiniones`]), alinear: (right, left, right, right)))
]

// =====================================================================
= Modelo

#figure(kind: image, image("figuras/flujo.svg", width: 100%), caption: [Flujo del modelo.]) <fig-flujo>

== Paso 1: centros y palabras de opinión
Cada título y cada texto se procesan con el analizador sintáctico de spaCy #cit(3) (modelo `en_core_web_lg`), que convierte cada oración en un árbol: cada palabra apunta a la palabra de la que depende, con una etiqueta (sujeto, modificador, negación...). Con el árbol aplicamos tres patrones (@tab-patrones). Los pronombres que se refieren al producto (_it, this, they_) y los sustantivos genéricos (_product, item, unit_) se registran como el aspecto `<producto>`; los que se refieren a la persona (_I, you, we_) no son aspectos. Se usan los lemas: _best_ se evalúa como _good_.

#figure(kind: table,
  table(
    columns: 4, align: left, inset: (x: 5pt, y: 3pt),
    table.hline(stroke: 0.8pt),
    table.header([*Tipo*], [*Relación*], [*Ejemplo*], [*Centro*]),
    table.hline(stroke: 0.5pt),
    [Adjetivo], [`amod`], [_*great* value_], [_value_],
    [], [`nsubj` + `acomp`], [_the water and ice taste *terrible*_], [_water_],
    [], [`conj`], [_easy and *quick*_], [el del primer adjetivo],
    [Verbo], [`dobj` / `nsubj`], [_the company *reads* this_], [`<producto>` (objeto _this_)],
    [Adverbio], [`advmod` de un verbo], [_it works *perfectly*_], [sujeto del verbo],
    table.hline(stroke: 0.8pt),
  ),
  caption: [Patrones que conectan una palabra de opinión con su centro.],
) <tab-patrones>

#figure(kind: image, image("figuras/arbol.svg", width: 92%),
  caption: [Árbol de dependencias (esquema) de una oración de la reseña de 1 estrella. _terrible_ cuelga del verbo _taste_ (`acomp`) y el sujeto de _taste_ es el centro, _water_. El segundo sujeto, _ice_, está unido a _water_ por `conj` y no se registra: es una limitación de las reglas. Éste es el análisis correcto; en la ejecución, spaCy etiquetó _taste_ como sustantivo (_ice taste_) y el centro registrado fue _taste_ (@tab-ejneg).],
) <fig-arbol>

#ejemplo[qué se extrae de las dos reseñas][
  @tab-ejpos y @tab-ejneg muestran los pares que encuentra el analizador. En la reseña de 5 estrellas aparecen _great_ sobre el producto y sobre _value_ (título _Great product, great value!_) y _best_ ---evaluado con su lema, _good_--- sobre _filter_ y sobre _value_; _I'm very sensitive_ y _you're confused_ tienen como sujeto a la persona y no se cuentan. En la de 1 estrella aparecen _awful_ sobre _water_, _terrible_ sobre _taste_ y _last_ sobre _week_.

  #obtenido Los verbos de la reseña negativa (_install, keep, read, send_) no se registran: están en la lista de verbos que no expresan opinión. Se pierden _Tastes great_ y _Very easy to install_, que no tienen un sujeto sustantivo. Y aparece un falso positivo: _last_ (de _last week_) no es una opinión, pero el eje logístico le da polaridad negativa (@tab-ejneg) porque en el entrenamiento aparece sobre todo en quejas (_last week_, _it should last longer_).
]

== Paso 2: semillas
Partimos de diez semillas positivas y diez negativas genéricas, $P_0$ (_good, great, excellent_, ...) y $N_0$ (_bad, terrible, poor_, ...), más diez palabras de cada signo propias del dominio (_sturdy, quiet, reliable_ / _leaky, noisy, flimsy_). Como Hu y Liu #cit(5), ampliamos las listas con WordNet #cit(8): un sinónimo hereda la orientación y un antónimo la invierte (_unreliable_, antónimo de _reliable_, entra en la lista negativa). Sólo se usan los dos sentidos más frecuentes de cada adjetivo y se descarta una palabra nueva si el eje base no le asigna el signo esperado. Las listas finales tienen #dato("NSemPos") palabras positivas y #dato("NSemNeg") negativas.

== Paso 3: el eje de polaridad
Cada palabra $a$ tiene un vector en $RR^300$ #cit(7). La *similaridad coseno* entre dos palabras es
$ cos(a, b) = (a dot b) / (norm(a) norm(b)), $
la misma medida que en las notas interpreta el coeficiente de correlación #notas("6.2.4") y mide la proximidad entre registros #notas("6.4"). Palabras de significado parecido tienen coseno cercano a 1.

*(a) Centroide.* La idea original es comparar cada palabra con las dos listas:
$ delta(a) = 1/abs(P) sum_(s in P) cos(a, s) - 1/abs(N) sum_(s in N) cos(a, s) = hat(a) dot (overline(P) - overline(N)), $
donde $hat(a) = a \/ norm(a)$ y $overline(P)$, $overline(N)$ son los promedios de los vectores unitarios de cada lista (la igualdad se debe a que el producto interno es lineal). Es decir, *comparar con las dos listas equivale a proyectar la palabra sobre una dirección*, $d = overline(P) - overline(N)$: el *eje*, como en SemAxis #cit(1). La polaridad es
$ p(a) = "recorte"_([-1, 1]) ((hat(a) dot hat(d)) / c), $
donde $c$ es el promedio de $abs(hat(s) dot hat(d))$ sobre las semillas base, de modo que una semilla típica vale $plus.minus 1$. Las palabras con $abs(p(a)) < tau = "0,15"$ son descriptivas (_new, black_) y no cuentan.

*(b) Componentes principales.* Una semilla atípica desplaza el centroide. Alternativamente formamos la matriz $D$ cuyas filas son las diferencias $hat(p)_i - hat(n)_j$ entre cada semilla positiva y cada negativa, y calculamos $D^T D = U Lambda U^T$ #notas("8.3"), o la SVD de $D$ #notas("8.5"). El primer vector propio $u_1$ (el del mayor valor propio $lambda_1$) es la dirección en la que más varían las diferencias, y es el eje #cit(2). La proporción $lambda_1 \/ sum_k lambda_k$ (#dato("VarPCA") en nuestros datos) mide cuánto de la variación total captura ese único eje.

*(c) Regresión logística.* Cada palabra de opinión de una reseña de entrenamiento recibe $y = 1$ si la reseña tiene 4--5 estrellas y $y = 0$ si tiene 1--2 (invertida si está negada), y se ajusta #notas("10.1.3")
$ f(hat(a)) = 1 / (1 + e^(-(beta_0 + beta dot hat(a)))) $
sobre #dato("NEntLogistico") ejemplos. El vector $beta$ es la dirección que mejor separa las palabras de reseñas positivas de las de negativas, y se usa como eje. La etiqueta es ruidosa: en la reseña de 1 estrella, _new_ recibiría $y = 0$ aunque no sea negativa.

== Paso 4: negación e intensidad
Si la palabra (o su verbo) está negada (_not, n't, never_) su valor cambia de signo; si tiene un intensificador se multiplica por $m$ (_very_ 1,5; _extremely_ 2; _slightly_ 0,5) #cit(12):
$ v_i = "recorte"_([-1, 1]) ((-1)^("neg"_i) m_i p(a_i)). $

== Paso 5: puntuación de la reseña
$ S = (sum_i w_i v_i) / (sum_i w_i + alpha), quad
  w_i = cases(2 & "si la opinión está en el título", 1 & "si no") times cases("1,5" & "si el aspecto es el producto", 1 & "si no"), $
con $alpha = 1$. El título pesa el doble porque suele resumir el veredicto; las opiniones sobre el producto completo pesan más que las opiniones sobre una pieza; y $alpha$ equivale a una opinión ficticia de valor 0, de modo que una reseña con una sola opinión débil queda cerca de la neutralidad. En estrellas: $hat(r) = 3 + 2 S$. Comparamos tres configuraciones: *A* sólo adjetivos y promedio simple; *B* más verbos y adverbios; *C* más pesos y contracción.

#ejemplo[la puntuación de las dos reseñas][
  Con el eje #dato("EjeReal") y la configuración C:
  - 5 estrellas: $sum w_i v_i =$ #dato("EjPosSumaWV") sobre #dato("EjPosN") opiniones con $sum w_i =$ #dato("EjPosSumaW"), luego $S =$ #dato("EjPosSC") (A: #dato("EjPosSA"); B: #dato("EjPosSB")).
  - 1 estrella: $sum w_i v_i =$ #dato("EjNegSumaWV") sobre #dato("EjNegN") opiniones con $sum w_i =$ #dato("EjNegSumaW"), luego $S =$ #dato("EjNegSC") (A: #dato("EjNegSA"); B: #dato("EjNegSB")).

  #obtenido La primera tiene $S$ claramente positivo y la segunda negativo; en la negativa, el título _Awful tasting water_ pesa el doble. La contracción ($alpha = 1$) acerca ambas a cero: con cuatro opiniones de valor 1, $S$ es $7 \/ 8$ y no 1.
]

// =====================================================================
= Evaluación

Las estrellas son la única referencia disponible. Medimos (i) el coeficiente de correlación de Pearson #notas("6.2.4") entre $S$ y las estrellas, y (ii) una clasificación en las #dato("NPruebaBinaria") reseñas de prueba con 1--2 estrellas (negativas) o 4--5 (positivas); el #dato("PorcPositivas") de ellas es positivo. Una puntuación se convierte en clase con $hat(y) = 1$ si $S > theta$, eligiendo $theta$ en entrenamiento. Para cada clase $k$: precisión $P_k = "VP"_k \/ ("VP"_k + "FP"_k)$, exhaustividad $R_k = "VP"_k \/ ("VP"_k + "FN"_k)$ y $"F1"_k = 2 P_k R_k \/ (P_k + R_k)$; el F1 macro promedia las dos clases. Con clases desbalanceadas es más exigente que la exactitud: decir siempre "positiva" daría 90 % de exactitud pero un F1 macro de 0,47.

Métodos de referencia: el léxico de Hu y Liu #cit(5) (conteo de palabras positivas y negativas), VADER #cit(6) y TF-IDF con regresión logística #cit(9). El cuaderno también prepara un modelo preentrenado, DistilBERT #cit(10), pero en esta ejecución no se evaluó (F1 macro: #dato("TransfFMacro")) porque no estaba instalada la librería `transformers`.

// =====================================================================
= Resultados

== El ejemplo: los dos modelos sobre las dos reseñas

#figure(kind: table,
  tabla("ejemplo_pos", ([Fuente], [Aspecto], [Palabra], [Tipo], [Negada], [$m$], [$p$], [$v$], [$w$]),
    alinear: (left, left, left, left, center, right, right, right, right), cursiva: (2,)),
  caption: [Desglose de la reseña de 5 estrellas. $m$: intensidad; $p$: polaridad; $v$: valor; $w$: peso; "---": no cuenta ($abs(p) < tau$).],
) <tab-ejpos>

#figure(kind: table,
  tabla("ejemplo_neg", ([Fuente], [Aspecto], [Palabra], [Tipo], [Negada], [$m$], [$p$], [$v$], [$w$]),
    alinear: (left, left, left, left, center, right, right, right, right), cursiva: (2,)),
  caption: [Desglose de la reseña de 1 estrella.],
) <tab-ejneg>

VADER busca cada palabra en su diccionario (puntajes de $-4$ a $+4$ asignados por personas), suma ajustando por negaciones y mayúsculas, y normaliza la suma $x$ con $x \/ sqrt(x^2 + 15)$ #cit(6).

#figure(kind: table,
  table(
    columns: (auto, auto, auto, 1fr), align: (left, center, center, left), inset: (x: 5pt, y: 3.5pt),
    table.hline(stroke: 0.8pt),
    table.header([], [*Nuestro modelo* ($S$; $hat(r)$)], [*VADER* (compound; $hat(r)$)], [*Palabras del diccionario de VADER*]),
    table.hline(stroke: 0.5pt),
    [5 estrellas], [#dato("EjPosSMejor"); #dato("EjPosR")], [#dato("EjPosVader"); #dato("EjPosVaderR")], [#vader_palabras("pos")],
    [1 estrella], [#dato("EjNegSMejor"); #dato("EjNegR")], [#dato("EjNegVader"); #dato("EjNegVaderR")], [#vader_palabras("neg")],
    table.hline(stroke: 0.8pt),
  ),
  caption: [Los dos modelos sobre las dos reseñas ($hat(r) = 3 + 2 S$ o $3 + 2 dot "compound"$).],
) <tab-dosmodelos>

Los dos modelos aciertan el signo en las dos reseñas, pero llegan a él de manera distinta. En la reseña de 5 estrellas ambos dan una cifra muy positiva ($hat(r)$ de #dato("EjPosR") y #dato("EjPosVaderR")); VADER cuenta además _confused_ ($-"1,3"$), que describe a la persona y no al producto, y nuestro modelo lo descarta por tener como sujeto a _you_. La diferencia está en la reseña de 1 estrella: VADER queda casi neutral (#dato("EjNegVader")) porque _hand_ (de _on hand_) y _hopefully_ suman $+"3,9"$ y compensan casi por completo a _awful_ y _terrible_; nuestro modelo ignora _hand_, que no está conectada a ningún centro, y _hopefully_, que está en la lista de adverbios que no expresan opinión; además, el título pesa el doble, de modo que la puntuación es más negativa (#dato("EjNegSMejor")). Por otra parte, nuestro modelo dice sobre qué recae cada opinión: el producto y su relación calidad--precio (_value_) en la primera, el agua y el sabor en la segunda; VADER sólo da una cifra global. Aun así, en la reseña de 1 estrella ninguno de los dos se acerca a la calificación real (#dato("EjNegR") y #dato("EjNegVaderR") estrellas): en nuestro modelo, la contracción y la polaridad moderada que el eje logístico da a _awful_ y _terrible_ (alrededor de $-"0,4"$) acercan la cifra a cero.

== ¿Captura el eje la polaridad?
Verificamos cada eje contra el léxico anotado de Hu y Liu #cit(5): fracción de palabras (sin contar las semillas del eje) cuyo signo coincide con la etiqueta, y área bajo la curva ROC de $p(a)$ (0,5 es azar; 1 es separación perfecta).

#figure(kind: table,
  tabla("lexico", ([Eje], [Palabras], [Acuerdo de signo], [AUC]), alinear: (left, right, right, right)),
  caption: [Validación de los ejes contra el léxico de Hu y Liu.],
) <tab-lexico>

Los tres ejes construidos con semillas reproducen bien la polaridad general (cerca del 87 % de acuerdo y AUC superior a 0,92); expandir las semillas con WordNet o usar componentes principales no mejora al centroide base. El eje logístico es el que menos coincide con el léxico (#dato("NEntLogistico") ejemplos, 67,5 % de acuerdo), y sin embargo es el que mejor clasifica las reseñas (@tab-ablacion). La razón es que aprende la polaridad *del dominio* y no la general: _return_ y _leak_ quedan claramente negativas ($-"0,73"$ y $-"0,62"$), mientras que en el centroide base son casi neutras ($+"0,06"$ y $-"0,35"$). El costo es el ruido de la etiqueta: palabras descriptivas frecuentes en quejas, como _last_ o _cause_, también quedan negativas.

== Configuraciones y comparación con otros métodos

#figure(kind: table,
  tabla("ablacion", ([Eje], [Config.], [Cobertura], [$r$], [F1#super[$-$]], [F1#super[$+$]], [F1 macro]),
    alinear: (left, center, right, right, right, right, right)),
  caption: [Configuraciones en prueba. Cobertura: reseñas con al menos una opinión; $r$: correlación de Pearson con las estrellas. En negrita, la configuración elegida en entrenamiento.],
) <tab-ablacion>

Con el eje #dato("MejorEje"), añadir verbos y adverbios llevó la cobertura de #dato("CobA") a #dato("CobB") y el F1 macro de #dato("FMacroA") a #dato("FMacroB"); los pesos y la contracción lo llevaron a #dato("FMacroC"). Frente al prototipo inicial (centroide base, configuración A; F1 macro #dato("BaseFMacro")), la configuración elegida obtuvo #dato("MejorFMacro").

#figure(kind: table,
  text(size: 9.5pt, tabla("comparacion", ([Método], [Familia], [P#super[$-$]], [R#super[$-$]], [F1#super[$-$]], [P#super[$+$]], [R#super[$+$]], [F1#super[$+$]], [F1 macro], [$r$]),
    alinear: (left, left, right, right, right, right, right, right, right, right))),
  caption: [Comparación en prueba (1--2 frente a 4--5 estrellas).],
) <tab-comparacion>

#figure(kind: image, figura_res("comparacion", 72%), caption: [F1 macro en prueba por método.]) <fig-comparacion>

*Ubicación del modelo.* Con un F1 macro de #dato("MejorFMacro"), el modelo propuesto mejora en 0,13 al prototipo inicial (#dato("BaseFMacro")) y queda al nivel del léxico de Hu y Liu (#dato("HuLiuFMacro")), por debajo de VADER (#dato("VaderFMacro")) y, sobre todo, del clasificador supervisado TF-IDF (#dato("TfidfFMacro")). En correlación con las estrellas, en cambio, los cuatro métodos son parecidos (entre 0,62 y 0,64) y el nuestro (#dato("MejorSpearman")) supera a VADER y a Hu y Liu: ordena bien las reseñas aunque le cueste separar las dos clases.

*La clase negativa.* Las diferencias están en F1#super[$-$]. Todos los métodos aciertan casi siempre con las positivas (F1#super[$+$] entre 0,93 y 0,97), pero en las 56 negativas de prueba nuestro modelo tiene una precisión de 0,75 y una exhaustividad de sólo 0,43: cuando dice "negativa" casi siempre acierta, pero reconoce menos de la mitad de las quejas. Hay dos causas. Primera, la cobertura: el F1 se calcula sobre todas las reseñas de prueba, y el 14,6 % que no tiene ninguna opinión recibe $S = 0$, que con el umbral elegido ($theta = -"0,019"$) se clasifica como positiva. Segunda, muchas quejas de electrodomésticos no usan adjetivos de opinión sino hechos (_it stopped working after two months_, _it didn't fit_), que nuestras reglas no capturan o interpretan mal (ver los desacuerdos abajo). TF-IDF, que usa palabras y pares de palabras, puede aprender directamente esas frases (_stopped working_, _not fit_) y alcanza un F1#super[$-$] de 0,82; a cambio, no dice sobre qué aspecto recae la queja ni se puede leer en una base de datos opinión por opinión.

== Productos, aspectos y fecha

#figure(kind: image, figura_res("cajas", 66%), caption: [Distribución de $S$ según las estrellas. Si la medida funciona, las medianas crecen con las estrellas.]) <fig-cajas>

Las medianas de $S$ crecen con las estrellas ($-"0,09"$, $-"0,03"$, $"0,27"$, $"0,52"$ y $"0,60"$ de 1 a 5 estrellas), de modo que la medida ordena las reseñas en el sentido correcto. La separación es clara entre 3, 4 y 5 estrellas, pero débil en el extremo negativo: sólo el 64 % de las reseñas de 1 estrella y el 59 % de las de 2 tienen $S < 0$, lo que confirma la dificultad con la clase negativa.

*El producto de ejemplo.* Las 300 reseñas del filtro everydrop (#dato("EjId")), tomadas de sus #dato("EjNResenas") reseñas escritas, tienen en promedio #dato("EjEstrellasMuestra") estrellas; su puntuación media es $overline(S) =$ #dato("EjSMedia"), es decir, $hat(r) =$ #dato("EjRMedia") estrellas (@tab-productos y @fig-productos). Ese promedio se calcula sobre las 253 reseñas con al menos una opinión, que tienen en promedio 3,93 estrellas: las reseñas sin opiniones extraídas son, en este producto, más positivas que las demás.

*Los cinco productos.* Las estrellas estimadas son siempre menores que las reales (entre 0,2 y 0,7 estrellas), porque la contracción y la polaridad moderada de las palabras acercan $S$ a cero; por eso $hat(r)$ sirve para comparar productos entre sí y no como predicción de la calificación. Como comparación funciona: el orden por $hat(r)$ (P3, P2, P5, P1, P4) coincide con el orden por estrellas de la muestra salvo en P1 y P4, cuyas estrellas difieren en 0,05 y sus $hat(r)$ en 0,03, diferencias menores que el margen de error de cada promedio.

#figure(kind: image, figura_res("productos", 58%), caption: [Estrellas promedio frente a estrellas estimadas del texto, por producto.]) <fig-productos>

*Aspectos frecuentes.* Como Hu y Liu #cit(5), un aspecto es frecuente si aparece en al menos el 1 % de las reseñas del producto (soporte mínimo). Un valor medio negativo señala un aspecto que genera quejas.

Ningún aspecto frecuente tiene valor medio negativo, pero sí hay contrastes claros (@tab-aspectos). En los tres filtros de nevera (P1, P4, P5) el aspecto más mencionado es el propio _filter_, con el valor medio más bajo (entre 0,20 y 0,32) y casi la mitad de opiniones negativas en el everydrop (46 de 98); en cambio, el precio (_price_) es positivo en los cuatro productos donde aparece (entre 0,70 y 0,89). Es decir, los clientes están contentos con lo que pagan y se quejan del funcionamiento del filtro. En el filtro de café K&J (P3) los tres aspectos son casi siempre positivos, lo que coincide con su promedio de 4,88 estrellas.

#figure(kind: table,
  tabla("aspectos", ([Producto], [Aspecto], [Menciones], [Soporte], [Positivas], [Negativas], [Valor medio]),
    alinear: (left, left, right, right, right, right, right), cursiva: (1,)),
  caption: [Los tres aspectos frecuentes más mencionados de cada producto.],
) <tab-aspectos>

#figure(kind: table,
  tabla("anio", ([Año], [Reseñas], [Estrellas], [$overline(S)$]), alinear: (center, right, right, right)),
  caption: [Estrellas y puntuación media por año (años con al menos 20 reseñas).],
) <tab-anio>

Por año (@tab-anio), las estrellas y $overline(S)$ se mueven juntas: alcanzan su máximo en 2019 (4,50 estrellas; $overline(S) = "0,500"$) y bajan cada año desde entonces hasta 2023 (3,98; $"0,351"$). La medida del texto detecta la misma tendencia que las estrellas. Los años de los extremos tienen pocas reseñas (42 en 2015 y 48 en 2023), así que su margen de error es mayor.

*Desacuerdos.* #dato("NDesacuerdos") reseñas con al menos dos opiniones tienen un texto que contradice la calificación (4--5 estrellas con $S < -"0,3"$, o 1--2 estrellas con $S > "0,3"$).

#figure(kind: table,
  tabla("ejemplos", ([Estrellas], [$S$], [Título], [Extracto]), columnas: (auto, auto, 30%, 1fr),
    alinear: (center, right, left, left), cursiva: (2,)),
  caption: [Ejemplos de desacuerdo entre estrellas y texto.],
) <tab-desacuerdos>

Leímos las #dato("NDesacuerdos") reseñas y las clasificamos según la causa del desacuerdo (@tab-causas).

#figure(kind: table,
  table(
    columns: (auto, auto, 1fr), align: (left, center, left), inset: (x: 5pt, y: 3.5pt),
    table.hline(stroke: 0.8pt),
    table.header([*Causa*], [*Reseñas*], [*Ejemplo*]),
    table.hline(stroke: 0.5pt),
    [El cliente se contradice], [4], [1 estrella: _I liked my filters. They work great_; 5 estrellas: _it doesn't work... a fake or dud_],
    [Negación mal resuelta], [5], [_Not a great filter_ (la negación recae sobre el sustantivo, no sobre _great_); _It doesn't get much better than that_ (expresión positiva que la negación invierte)],
    [Verbo fuera de contexto], [5], [_stopped working_ cuenta _work_ como positivo; _the one recommended_ cuenta _recommend_ aunque lo recomendó el fabricante],
    [Comparación con otro producto], [3], [_a new filter from Home Depot... worked just fine_],
    [Palabra descriptiva con polaridad], [1], [_really wide and ugly_: _wide_ y _extra_ quedan positivas],
    table.hline(stroke: 0.8pt),
  ),
  caption: [Causas de los desacuerdos entre estrellas y texto.],
) <tab-causas>

Sólo 4 de los #dato("NDesacuerdos") desacuerdos son reales: el texto es claro y la calificación parece un error del cliente; en esos casos el modelo acierta y las estrellas no. Los otros 14 son errores del método, y casi todos se deben a que un hecho negativo se expresa con palabras neutras o positivas. Un caso muestra cómo se combinan dos errores: _Filter doesn't last long_ tiene la negación bien detectada, pero como el eje logístico da a _last_ una polaridad negativa ($-"0,39"$), la negación la vuelve positiva. No encontramos sarcasmo en estas reseñas.

// =====================================================================
= Análisis de un Producto

El cuaderno incluye dos funciones para usar el modelo:
```python
analizar_producto("P1")        # o el ASIN, p. ej. "B00UXG4WR8"
comparar_modelos(resena_id)    # nuestro modelo y VADER sobre una reseña
```
`analizar_producto` reporta las calificaciones en Amazon, las estrellas promedio de la muestra, $overline(S)$ con su margen $plus.minus 2 sigma \/ sqrt(n)$, las estrellas estimadas, los porcentajes de reseñas con texto positivo y negativo, los desacuerdos y los aspectos frecuentes. `comparar_modelos` hace, para cualquier reseña, el cálculo de @tab-ejpos y @tab-dosmodelos.

#ejemplo[`analizar_producto("P1")`][
  Para el filtro everydrop, la función reporta 90 203 calificaciones en Amazon (4,7 estrellas) y 300 reseñas en la muestra, con 4,07 estrellas en promedio; $overline(S) = +"0,354" plus.minus "0,045"$, es decir, 3,71 estrellas estimadas; el 67 % de las reseñas tiene texto positivo y el 17 % negativo; 7 reseñas están en desacuerdo con su calificación. Sus aspectos frecuentes son _filter_ (98 menciones; 52 positivas y 46 negativas), _water_ (60), _price_ (25; valor medio 0,72), _taste_ (19) y _brand_ (12).

  #obtenido En una sola consulta se ve lo que las 4,7 estrellas de Amazon no dicen: el precio y la marca generan opiniones favorables, y las quejas se concentran en el filtro mismo, que es el aspecto con más opiniones negativas.
]

// =====================================================================
= Conclusiones

- La base de datos relacional en FNBC permite pasar de la reseña a la opinión y de la opinión al aspecto y al producto con consultas SQL de selección, join y agregación. Separar `Polaridades` de `Opiniones` evita repetir la polaridad de cada palabra y permite comparar varios ejes sobre las mismas opiniones.
- Medir la polaridad con similaridad coseno frente a dos listas de semillas equivale a proyectar sobre un eje. Los ejes construidos con semillas coinciden en un 87 % con un léxico anotado; el eje aprendido por regresión logística coincide menos con el léxico, pero capta la polaridad propia del dominio (_return_, _leak_) y es el que mejor clasifica.
- Añadir verbos y adverbios fue la mejora más grande: la cobertura pasó de #dato("CobA") a #dato("CobB") y el F1 macro de #dato("FMacroA") a #dato("FMacroB"). La configuración elegida en entrenamiento (#dato("MejorConfig"), F1 macro #dato("MejorFMacro")) supera en 0,13 al prototipo inicial y queda al nivel del léxico de Hu y Liu, por debajo de VADER y de TF-IDF.
- La puntuación ordena bien las reseñas (las medianas de $S$ crecen con las estrellas; correlación #dato("MejorSpearman")) y reproduce el orden de los productos y la tendencia por año, pero subestima las estrellas y reconoce menos de la mitad de las reseñas negativas.
- A diferencia de los métodos de referencia, el modelo dice *de qué* se habla: en los filtros de nevera, el precio es positivo y las quejas se concentran en el funcionamiento del filtro.

// =====================================================================
= Limitaciones y Trabajo Futuro

- *Referencia ruidosa.* Las estrellas no son una anotación del texto; justamente los desacuerdos son el fenómeno de interés.
- *Reglas sintácticas.* No se captan sujetos coordinados (_ice_ en @fig-arbol) ni frases sin sujeto (_Very easy to install_); la negación de un sustantivo (_Not a great filter_) no se transmite a su adjetivo, y _stop_ + verbo (_stopped working_) no invierte el verbo. Corregir estos dos casos atacaría la mayoría de los errores de @tab-causas.
- *Comparaciones.* Las opiniones sobre otro producto (_a new filter from Home Depot worked_) se atribuyen al producto reseñado; las menciones de otros productos (`[[ASIN:...]]` en el texto) podrían usarse para detectarlas.
- *Ruido del eje logístico.* El eje aprende de las estrellas y da polaridad a palabras descriptivas frecuentes en quejas (_last_, _cause_); una lista de palabras descriptivas o un umbral $tau$ mayor para este eje reduciría el problema.
- *Polaridad independiente del aspecto.* _cheap_ es bueno para el precio y malo para la calidad, pero un eje le asigna un único valor.
- *Vectores.* El modelo mediano de spaCy comprime los vectores y llega a asignar el mismo vector a _good_ y _bad_; por eso se usa el modelo grande, y el cuaderno verifica que sean distintos.
- *Modelos preentrenados.* Evaluar DistilBERT #cit(10), que el cuaderno ya incluye, instalando la librería `transformers`.
- *Modelos de aspectos.* Comparar con los modelos neuronales de PyABSA #cit(14), que resuelven las mismas dos tareas (extraer el aspecto y clasificar su polaridad) con datos anotados.

// =====================================================================
= Referencias
#set text(size: 9.5pt)
#set enum(numbering: "[1]")
+ J. An, H. Kwak y Y.-Y. Ahn. SemAxis: A lightweight framework to characterize domain-specific word semantics beyond sentiment. _Proc. ACL_, 2018.
+ T. Bolukbasi, K.-W. Chang, J. Zou, V. Saligrama y A. Kalai. Man is to computer programmer as woman is to homemaker? Debiasing word embeddings. _NeurIPS_, 2016.
+ M. Honnibal, I. Montani, S. Van Landeghem y A. Boyd. spaCy: Industrial-strength natural language processing in Python. Zenodo, 2020.
+ Y. Hou, J. Li, Z. He, A. Yan, X. Chen y J. McAuley. Bridging language and items for retrieval and recommendation. _arXiv:2403.03952_, 2024.
+ M. Hu y B. Liu. Mining and summarizing customer reviews. _Proc. ACM SIGKDD_, 2004, pp. 168--177.
+ C. J. Hutto y E. Gilbert. VADER: A parsimonious rule-based model for sentiment analysis of social media text. _Proc. ICWSM_, 2014.
+ T. Mikolov, I. Sutskever, K. Chen, G. Corrado y J. Dean. Distributed representations of words and phrases and their compositionality. _NIPS_, 2013.
+ G. A. Miller. WordNet: A lexical database for English. _Communications of the ACM_, 38(11):39--41, 1995.
+ F. Pedregosa et al. Scikit-learn: Machine learning in Python. _JMLR_, 12:2825--2830, 2011.
+ V. Sanh, L. Debut, J. Chaumond y T. Wolf. DistilBERT, a distilled version of BERT. _arXiv:1910.01108_, 2019.
+ H. Sarria. _Notas de clase: Análisis de Bases de Datos_. Departamento de Matemáticas, Universidad Nacional de Colombia, 2026.
+ M. Taboada, J. Brooke, M. Tofiloski, K. Voll y M. Stede. Lexicon-based methods for sentiment analysis. _Computational Linguistics_, 37(2):267--307, 2011.
+ P. D. Turney. Thumbs up or thumbs down? Semantic orientation applied to unsupervised classification of reviews. _Proc. ACL_, 2002.
+ H. Yang, C. Zhang y K. Li. PyABSA: A modularized framework for reproducible aspect-based sentiment analysis. _Proc. CIKM_, 2023.

#set text(size: 11pt)
// =====================================================================
= Anexo: Consultas SQL

Puntuación de cada reseña (configuración B):
```sql
SELECT o.resena_id,
       AVG(MAX(-1.0, MIN(1.0,
           CASE WHEN o.negada = 1 THEN -1 ELSE 1 END * o.intensidad * p.polaridad))) AS S,
       COUNT(*) AS n_opiniones
FROM opiniones o
JOIN polaridades p ON p.palabra = o.palabra AND p.eje = :eje
WHERE ABS(p.polaridad) >= 0.15
GROUP BY o.resena_id;
```

Aspectos frecuentes por producto (soporte mínimo del 1 %, Hu y Liu):
```sql
WITH v AS (
    SELECT o.resena_id, o.aspecto,
           MAX(-1.0, MIN(1.0, CASE WHEN o.negada = 1 THEN -1 ELSE 1 END
                              * o.intensidad * p.polaridad)) AS valor
    FROM opiniones o
    JOIN polaridades p ON p.palabra = o.palabra AND p.eje = :eje
    WHERE ABS(p.polaridad) >= 0.15)
SELECT pr.id_corto, v.aspecto, COUNT(*) AS menciones,
       1.0 * COUNT(DISTINCT v.resena_id) / n.total AS soporte,
       SUM(v.valor > 0) AS positivas, SUM(v.valor < 0) AS negativas
FROM v
JOIN resenas r USING (resena_id)
JOIN productos pr USING (parent_asin)
JOIN (SELECT parent_asin, COUNT(*) AS total FROM resenas GROUP BY parent_asin) n
     USING (parent_asin)
WHERE v.aspecto <> '<producto>'
GROUP BY pr.parent_asin, v.aspecto, n.total
HAVING 1.0 * COUNT(DISTINCT v.resena_id) / n.total >= 0.01;
```
