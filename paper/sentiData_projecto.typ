// =====================================================================
// SentiData — artículo del proyecto
// Las cifras de los ejemplos y de la sección de comparación las calcula el cuaderno
// notebooks/02_sentimiento_aspectos.ipynb (secciones 8 a 10) sobre datos/resenas.db.
// Compilar:  typst compile sentiData_projecto.typ
// =====================================================================

#set document(title: "SentiData: Transformando reseñas en métricas", author: (
  "Juan David Güiza Niño", "Juan Sebastián Ochoa Cicua",
  "Deivy Alejandro Patarroyo Ramos", "Esneider Fabián Sierra Alba"))
#set page(paper: "a4", margin: (x: 2.4cm, top: 2.2cm, bottom: 2.4cm), numbering: "1")
#set text(font: "New Computer Modern", size: 11pt, lang: "es")
#set par(justify: true, leading: 0.62em)
#set heading(numbering: "1.1")
#show heading.where(level: 1): it => block(above: 1.3em, below: 0.7em, text(size: 15pt, weight: "bold", it))
#show heading.where(level: 2): it => block(above: 1.0em, below: 0.6em, text(size: 12.5pt, weight: "bold", it))
#set list(indent: 0.4em)
#set enum(indent: 0.4em)
#show raw.where(block: false): set text(size: 9.5pt)
#show raw.where(block: true): set text(size: 8.5pt)
#show raw.where(block: true): it => block(fill: luma(246), inset: 7pt, radius: 2pt, width: 100%, it)
#show figure.where(kind: table): set figure(supplement: [Tabla])
#show figure.where(kind: table): set figure.caption(position: top)
#show figure.caption: set text(size: 9.5pt)
#set table(stroke: none)

// tabla con líneas horizontales al estilo del documento
#let tabla(columnas, alinear, encabezado, ..celdas) = table(
  columns: columnas, align: alinear, inset: (x: 5pt, y: 3.2pt),
  table.hline(stroke: 0.8pt),
  table.header(..encabezado.map(h => strong(h))),
  table.hline(stroke: 0.5pt),
  ..celdas,
  table.hline(stroke: 0.8pt),
)

// recuadro del ejemplo que acompaña a cada paso
#let ejemplo(titulo, cuerpo) = block(
  fill: rgb("#eef3fa"), stroke: (left: 2pt + rgb("#1f4e79")), inset: 9pt, radius: 2pt,
  width: 100%, breakable: true)[
  #text(weight: "bold", fill: rgb("#1f4e79"))[Ejemplo: #titulo] \
  #set text(size: 10pt)
  #cuerpo
]
// aclaración breve, separada del texto principal
#let nota(cuerpo) = block(fill: luma(246), stroke: (left: 1.5pt + luma(150)), inset: 7pt, radius: 2pt, width: 100%)[
  #set text(size: 9.5pt)
  *Nota.* #cuerpo
]
#let cit(..n) = "[" + n.pos().map(str).join(", ") + "]"
#let prod = raw("<producto>")

// =====================================================================
// Encabezado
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
#text(size: 12pt)[Sentimiento por aspectos a partir del centro de cada oración]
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
  *Resumen.* Una reseña de Amazon combina unas estrellas con un texto. Las estrellas dicen _cuánto_ le gustó el producto al cliente, pero no _qué_ le gustó. Proponemos descomponer el texto en oraciones, encontrar en cada una el centro (aquello de lo que se habla) y las palabras de opinión conectadas a él, y darle a cada palabra un valor entre $-1$ y $1$. Con esos valores se obtienen medidas por opinión, por reseña, por aspecto y por producto, que se guardan en una base de datos y se consultan con SQL. Sobre 1 498 reseñas de 5 productos, la medida de la reseña crece con las estrellas y acierta el signo en el 96 % de las reseñas positivas, pero sólo en el 47 % de las negativas.
]

// =====================================================================
= Introducción

Las plataformas de comercio electrónico acumulan miles de reseñas por producto. Nadie puede leerlas todas, y las estrellas no dicen si el cliente se queja del precio, del sabor del agua o de la instalación. Hu y Liu #cit(1) propusieron resumir las reseñas por _características_ del producto: encontrar de qué se habla y si se habla bien o mal. Turney #cit(2) propuso medir lo positiva que es una palabra comparándola con palabras de significado conocido, como _excellent_ y _poor_.

Nuestro modelo combina las dos ideas. Cada oración tiene un centro ---el objeto del que se habla--- y palabras conectadas a él que expresan una opinión. Si sabemos cuán positiva es cada una de esas palabras, podemos resumir cada reseña, cada aspecto y cada producto en una cifra.

Para explicar cada paso usamos siempre la misma reseña de un filtro de agua para nevera. La escribimos nosotros, del mismo estilo que las del conjunto de datos, para que cada regla aparezca una vez y se vea con claridad. Los valores numéricos son los que asigna el modelo: la sección 8 del cuaderno le aplica el modelo a esta reseña, y la función `explicar_resena` hace el mismo desglose para cualquier otra.

#ejemplo[la reseña][
  *Título:* _Great taste, poor quality_ \
  *Texto:* _I bought this filter for my fridge. The installation was very easy and it works perfectly. The water is clean and fresh. However, it is not durable._
]

// =====================================================================
= Datos: cómo se obtienen

Usamos Amazon Reviews 2023 #cit(3), un conjunto de datos público del McAuley Lab (#link("https://amazon-reviews-2023.github.io/")[amazon-reviews-2023.github.io]) con 571 millones de reseñas en 33 categorías. Cada categoría tiene dos archivos comprimidos en formato JSON Lines (un registro por línea):
- `Appliances.jsonl.gz`: las reseñas, con estrellas, título, texto, código del producto (`parent_asin`), usuario y fecha;
- `meta_Appliances.jsonl.gz`: los productos, con nombre, tienda, precio, calificación promedio y número total de calificaciones.

*Todo esto lo hace el cuaderno* `notebooks/02_sentimiento_aspectos.ipynb` en su sección 3. Los archivos se leen directamente desde el servidor del McAuley Lab, línea por línea y sin guardarlos completos; si ese servidor falla, se usa la copia de Hugging Face. Si ya se descargaron a mano, basta con poner sus rutas en las variables `RESENAS_LOCAL` y `META_LOCAL`. La selección tiene tres pasos:
+ De los metadatos se toman los 25 productos de la categoría _Appliances_ con más calificaciones (todos con al menos 10 000).
+ Se recorren una vez las 2 128 605 reseñas de la categoría. Para cada uno de esos productos se cuentan sus reseñas escritas y se guarda una muestra al azar de 300.
+ Se eligen los 5 productos más calificados que tienen al menos 300 reseñas escritas (@tab-productos).

El resultado se guarda en la carpeta `datos/` (`candidatos_Appliances.csv` y `muestra_Appliances.csv.gz`), de modo que las siguientes ejecuciones no vuelven a descargar nada. Quedan 1 498 reseñas.

#figure(kind: table,
  tabla((auto, 1fr, auto, auto), (left, left, right, right),
    ([Id], [Producto], [Calificaciones], [Promedio]),
    [P1], [Filtro de agua everydrop by Whirlpool (EDR1RXD1)], [90 203], [4,7],
    [P2], [Cubiertas de silicona para el espacio entre estufa y mesón, Linda's Essentials], [53 964], [4,3],
    [P3], [Filtros de repuesto para cafetera Keurig, K&J (12 unidades)], [51 830], [4,7],
    [P4], [Filtro de agua para nevera GE RPWFE], [48 905], [4,7],
    [P5], [Filtro de agua para nevera Frigidaire WF3CB], [46 301], [4,7],
  ),
  caption: [Productos analizados (calificaciones y promedio en Amazon).],
) <tab-productos>

// =====================================================================
= Oraciones y centros

== De un párrafo a oraciones
El título y el texto se procesan por separado, porque el título es una unidad propia. Primero se uniformizan los apóstrofos (_I’m_ → _I'm_) para que se reconozcan las contracciones. Luego el analizador sintáctico de la librería spaCy (modelo `en_core_web_lg`) lee el texto completo y hace tres cosas con cada palabra:
- la reconoce como sustantivo, adjetivo, verbo, adverbio, pronombre...;
- obtiene su forma base (_works_ → _work_, _best_ → _good_);
- la conecta con la palabra de la que depende, con una etiqueta que dice qué papel cumple.

Estas conexiones forman lo que en lingüística se llama un *árbol de dependencias*: en cada oración hay una palabra principal, normalmente el verbo, de la que dependen todas las demás. Por eso la división en oraciones sale del mismo análisis: una oración termina donde termina su árbol. El punto ayuda, pero no basta (_Mr. Smith_ no corta la oración, y una reseña sin puntos sí puede tener varias).

#ejemplo[la reseña dividida en oraciones][
  El texto tiene cuatro oraciones; con el título son cinco unidades:
  #align(center, tabla((auto, 1fr), (center, left), ([Unidad], [Texto]),
    [T], [_Great taste, poor quality_],
    [1], [_I bought this filter for my fridge._],
    [2], [_The installation was very easy and it works perfectly._],
    [3], [_The water is clean and fresh._],
    [4], [_However, it is not durable._],
  ))
]

== El árbol de dependencias de una oración
Sólo necesitamos unas pocas etiquetas del árbol de dependencias:

#figure(kind: table,
  tabla((auto, 1fr, auto), (left, left, left),
    ([Etiqueta], [Significado], [Ejemplo]),
    [`nsubj`], [sujeto del verbo], [_installation_ #sym.arrow _was_],
    [`amod`], [adjetivo pegado a un sustantivo], [_great_ #sym.arrow _taste_],
    [`acomp`], [adjetivo que completa al verbo], [_easy_ #sym.arrow _was_],
    [`conj`], [palabra coordinada con _and_], [_fresh_ #sym.arrow _clean_],
    [`advmod`], [adverbio que modifica a otra palabra], [_very_ #sym.arrow _easy_; _perfectly_ #sym.arrow _works_],
    [`neg`], [negación], [_not_ #sym.arrow _is_],
  ),
  caption: [Etiquetas del árbol que usa el modelo. La flecha va de la palabra a la palabra de la que depende.],
) <tab-etiquetas>

#ejemplo[el árbol de dependencias de la oración 2 (primera parte)][
  _The installation was very easy_:
  #align(center, tabla((auto, auto, auto, auto), (left, left, left, left),
    ([Palabra], [Clase], [Depende de], [Etiqueta]),
    [_The_], [determinante], [_installation_], [`det`],
    [_installation_], [sustantivo], [_was_], [`nsubj`],
    [_was_], [verbo], [---], [raíz],
    [_very_], [adverbio], [_easy_], [`advmod`],
    [_easy_], [adjetivo], [_was_], [`acomp`],
  ))
  La raíz es _was_. Del verbo cuelgan el sujeto _installation_ y el adjetivo _easy_, y de _easy_ cuelga _very_. La @fig-arbol dibuja este árbol, junto con los del título y las demás oraciones.
]

#figure(image("figuras/arbol_ejemplo.svg", width: 80%),
  placement: auto,
  caption: [Árboles de dependencias (esquema) de la reseña del ejemplo. Cada palabra cuelga de la palabra de la que depende; se omiten los signos de puntuación.],
) <fig-arbol>

En la @fig-arbol, las palabras conservan su orden en la oración y cada panel muestra una de las reglas de la @sec-opinion: (a) adjetivos pegados a un sustantivo (`amod`); (b) un adjetivo que completa al verbo (`acomp`) con su intensificador, y un verbo con su adverbio; (c) adjetivos coordinados (`conj`); (d) la negación (`neg`). Es el análisis que se espera para estas oraciones; la sección 8 del cuaderno muestra el árbol que produce spaCy para cada una.

== Qué es el centro
El centro de una opinión es el sustantivo del que habla esa opinión, es decir, el aspecto del producto que se está evaluando. En el árbol de dependencias se encuentra así (los recuadros azules de la @fig-arbol):
- si el adjetivo está pegado a un sustantivo (`amod`), el centro es ese sustantivo: _great taste_ #sym.arrow _taste_;
- si el adjetivo completa a un verbo (`acomp`), el centro es el sujeto de ese verbo: _the installation was easy_ #sym.arrow _installation_;
- si la opinión es un verbo o un adverbio, el centro es el sujeto del verbo: _it works perfectly_ #sym.arrow _it_.

Dos casos especiales: los pronombres que se refieren al producto (_it, this, they_...) y los sustantivos genéricos (_product, item_...) se registran como el centro #prod, el producto completo; los pronombres que se refieren a personas (_I, you, we_) no son centros, porque lo que se diga de ellos no es una opinión sobre el producto (_I'm very happy_ habla del cliente). El centro se guarda con su lema: _filters_ y _filter_ son el mismo aspecto.

#ejemplo[los centros de la reseña][
  - T: _taste_ (de _great_) y _quality_ (de _poor_).
  - 1: ninguno. _I_ es la persona y _bought_ no expresa opinión.
  - 2: _installation_ (de _easy_) y #prod (de _works_ y _perfectly_, porque el sujeto es _it_).
  - 3: _water_ (de _clean_ y _fresh_).
  - 4: #prod (de _durable_, sujeto _it_).
]

// =====================================================================
= Palabras de opinión y negación <sec-opinion>

== Cómo se asocian al centro
El modelo recorre cada palabra de la oración y la registra como opinión cuando cumple una de las reglas de la @tab-reglas; en la @fig-arbol, las palabras de opinión son los recuadros verdes. Hay tres tipos de palabras de opinión:

#figure(kind: table,
  tabla((auto, 1fr, auto), (left, left, left),
    ([Tipo], [Regla], [En la reseña]),
    [Adjetivo], [`amod`: el centro es el sustantivo], [_*Great* taste_, _*poor* quality_],
    [], [`acomp`: el centro es el sujeto del verbo], [_The installation was very *easy*_],
    [], [`conj`: hereda el centro del primer adjetivo], [_clean and *fresh*_ #sym.arrow _water_],
    [Verbo], [verbo de opinión; el centro es su objeto o su sujeto], [_it *works*_],
    [Adverbio], [adverbio de modo (en _-ly_) de un verbo; el centro es el sujeto], [_works *perfectly*_],
  ),
  caption: [Reglas que conectan una palabra de opinión con su centro.],
) <tab-reglas>

No todo verbo ni todo adverbio expresa una opinión: _bought_, _install_ o _use_ describen acciones, y _only_ o _finally_ no califican nada. Por eso hay listas de verbos y adverbios que se descartan (@sec-colecciones).

== Negación
Una palabra está negada si de ella, o del verbo del que depende, cuelga una negación (_not, n't, never, no, hardly_). En _it is not durable_, _not_ no cuelga de _durable_ sino del verbo _is_; como _durable_ también depende de _is_, la regla la encuentra. Una palabra negada cambia de signo: _durable_ es positiva, _not durable_ es negativa.

#ejemplo[las opiniones de la reseña][
  Las reglas encuentran ocho opiniones (la última columna se explica en la @sec-intensidad):
  #align(center, tabla((auto, auto, auto, auto, auto, auto), (center, left, left, left, center, right),
    ([Unidad], [Centro], [Palabra], [Tipo], [Negada], [$m$]),
    [T], [_taste_], [_great_], [adjetivo], [no], [1],
    [T], [_quality_], [_poor_], [adjetivo], [no], [1],
    [2], [_installation_], [_easy_], [adjetivo], [no], [1,5],
    [2], prod, [_work_], [verbo], [no], [1],
    [2], prod, [_perfectly_], [adverbio], [no], [1],
    [3], [_water_], [_clean_], [adjetivo], [no], [1],
    [3], [_water_], [_fresh_], [adjetivo], [no], [1],
    [4], prod, [_durable_], [adjetivo], [sí], [1],
  ))
  La oración 1 no aporta ninguna. _However_ (oración 4) tampoco: depende del verbo _is_, que no expresa opinión.
]

// =====================================================================
= Intensidad <sec-intensidad>

Las palabras como _very_ o _slightly_ no expresan una opinión por sí mismas, pero cambian su fuerza: _very easy_ es más que _easy_ y _slightly noisy_ es menos que _noisy_. Si una palabra de opinión tiene colgando (`advmod`) un intensificador, su valor se multiplica por un factor $m$:

#figure(kind: table,
  tabla((auto, auto, auto, auto, auto, auto, auto, auto), (left, right, left, right, left, right, left, right),
    ([Palabra], [$m$], [Palabra], [$m$], [Palabra], [$m$], [Palabra], [$m$]),
    [_extremely_], [2], [_very_], [1,5], [_so_], [1,3], [_fairly_], [0,8],
    [_incredibly_], [2], [_really_], [1,5], [_quite_], [1,2], [_somewhat_], [0,6],
    [_absolutely_], [1,8], [_highly_], [1,5], [_pretty_], [1,1], [_slightly_], [0,5],
    [], [], [_super_, _totally_], [1,5], [], [], [_barely_], [0,3],
  ),
  caption: [Intensificadores y su factor $m$ (sin intensificador, $m = 1$).],
) <tab-intensidad>

Los valores mayores que 1 refuerzan la opinión y los menores que 1 la atenúan. Como el valor final debe quedar entre $-1$ y $1$, un resultado mayor que 1 se deja en 1 y uno menor que $-1$ se deja en $-1$: _very nice_ daría $"1,5" times "0,99" approx "1,49"$ y queda en 1.

#ejemplo[intensidad en la reseña][
  Sólo _easy_ tiene intensificador (_very_), así que su $m$ es 1,5; las demás opiniones tienen $m = 1$.
]

// =====================================================================
= La polaridad de cada palabra <sec-polaridad>

La polaridad $p(a)$ de una palabra $a$ es un número entre $-1$ y $1$ que dice cuán positiva o negativa es: cerca de $1$ para _excellent_, cerca de $-1$ para _awful_ y cerca de 0 para palabras que sólo describen, como _cheap_ o _black_. Es la pieza que convierte las palabras en números.

Para calcularla se usan vectores de palabras: spaCy representa cada palabra con un vector de 300 números, construido de modo que las palabras que se usan en contextos parecidos tienen vectores parecidos. La cercanía entre dos palabras se mide con la similaridad coseno,
$ cos(a, b) = (a dot b) / (norm(a) norm(b)), $
que vale 1 si los vectores apuntan en la misma dirección y 0 si no tienen relación. Siguiendo a Turney #cit(2), comparamos cada palabra con dos listas de veinte palabras de signo conocido, las semillas:
- positivas $P$: _good, great, excellent, perfect, amazing, awesome, wonderful, nice, fantastic, superb, outstanding, brilliant, terrific, fabulous, marvelous, lovely, pleasant, impressive, exceptional, incredible_;
- negativas $N$: _bad, terrible, awful, poor, horrible, useless, worthless, disappointing, mediocre, lousy, dreadful, pathetic, atrocious, abysmal, appalling, shoddy, inferior, unpleasant, miserable, crappy_.

La polaridad es la similaridad media con las positivas menos la similaridad media con las negativas,
$ p(a) = 1 / c (1/20 sum_(s in P) cos(a, s) - 1/20 sum_(s in N) cos(a, s)), $
donde $c$ es una constante que ajusta la escala para que una semilla típica valga $plus.minus 1$ (si el resultado pasa de 1 o baja de $-1$, se deja en 1 o en $-1$). Una palabra que se parece más a las positivas que a las negativas tiene polaridad positiva. Las palabras con $abs(p(a)) < "0,15"$ se consideran descriptivas y no cuentan como opinión. El número de semillas es una elección del modelo: con más o menos semillas el método es el mismo y sólo cambian los valores de las polaridades.

#ejemplo[las polaridades de la reseña][
  #align(center, tabla((auto, auto, auto, auto, auto, auto, auto, auto), (center,) * 8,
    ([_great_], [_poor_], [_easy_], [_work_], [_perfectly_], [_clean_], [_fresh_], [_durable_]),
    [1,000], [$-$0,713], [0,641], [0,467], [0,655], [0,453], [0,700], [0,536],
  ))
  _great_ y _poor_ son semillas y quedan cerca de los extremos. Todas pasan el umbral de 0,15; en cambio, _cheap_ (0,055) no pasaría.
]

// =====================================================================
= Las medidas

Con el centro, la polaridad, la negación y la intensidad, obtenemos cuatro medidas.

*1. Valor de cada opinión.* Para la opinión $i$, con palabra $a_i$, factor de intensidad $m_i$ y $"neg"_i = 1$ si está negada (0 si no):
$ v_i = max(-1, min(1, (-1)^("neg"_i) dot m_i dot p(a_i))). $
Las funciones $max$ y $min$ dejan el valor entre $-1$ y $1$: un resultado mayor que 1 queda en 1 y uno menor que $-1$ queda en $-1$. Sólo ocurre con intensificadores, como en _very nice_.

*2. Puntuación de la reseña.* El promedio de los valores de sus $n$ opiniones:
$ S = 1/n sum_(i=1)^n v_i, quad S in [-1, 1]. $
Cada opinión pesa lo mismo, y dividir por $n$ mantiene $S$ entre $-1$ y $1$ sin importar la longitud: una reseña no resulta más positiva sólo por tener más opiniones. Si una reseña no tiene ninguna opinión, no recibe puntuación.

*3. Valor de cada aspecto.* El promedio de los valores de las opiniones que tienen ese centro, junto con cuántas son positivas y cuántas negativas. Se puede calcular dentro de una reseña o sobre todas las reseñas de un producto; un valor bajo, o muchas opiniones negativas, señala un aspecto del que la gente se queja.

*4. Puntuación del producto.* Si el producto tiene $k$ reseñas con puntuaciones $S_1, dots, S_k$, su puntuación es el promedio
$ overline(S) = 1/k sum_(j=1)^k S_j . $
Se promedian las reseñas, no todas las opiniones juntas, para que cada cliente cuente una vez, igual que en el promedio de estrellas de Amazon. Si se juntaran las opiniones, una reseña larga pesaría más que una corta. Por ejemplo, con una reseña de 10 opiniones de valor $"0,5"$ y otra de una sola opinión de valor $-"0,8"$:
- promediando reseñas: $overline(S) = ("0,5" + (-"0,8")) \/ 2 = -"0,15"$, y las dos reseñas pesan lo mismo;
- juntando opiniones: $(10 dot "0,5" - "0,8") \/ 11 approx "0,38"$, y la reseña larga decide el resultado.

*Estrellas estimadas.* Para comparar $overline(S)$ con las estrellas hay que pasarla a la misma escala: $S$ va de $-1$ a $1$ y las estrellas de 1 a 5. Usamos una transformación lineal, $hat(r) = a + b overline(S)$, que conserva las proporciones (una diferencia el doble de grande en $overline(S)$ es una diferencia el doble de grande en estrellas). Los extremos deben coincidir:
+ $overline(S) = -1$ (todo negativo) corresponde a 1 estrella: $a - b = 1$;
+ $overline(S) = 1$ (todo positivo) corresponde a 5 estrellas: $a + b = 5$;
+ sumando las dos ecuaciones, $2a = 6$, luego $a = 3$; restándolas, $2b = 4$, luego $b = 2$.

Así
$ hat(r) = 3 + 2 overline(S). $
Como comprobación, $overline(S) = 0$ (neutral) da 3 estrellas, la mitad de la escala. La misma fórmula sirve para una sola reseña: $hat(r) = 3 + 2 S$.

#nota[$hat(r)$ es un cambio de escala para leer $overline(S)$ en estrellas, no una predicción de la calificación. Las reseñas reales mezclan opiniones de los dos signos, así que $overline(S)$ rara vez llega a los extremos y $hat(r)$ suele quedar por debajo de las estrellas reales (@tab-prod-s). Por eso sirve sobre todo para comparar productos entre sí.]

#ejemplo[las medidas de la reseña][
  #align(center, tabla((auto, auto, auto, auto, auto, auto), (left, left, right, right, center, right),
    ([Centro], [Palabra], [$p$], [$m$], [Negada], [$v$]),
    [_taste_], [_great_], [1,000], [1], [no], [1,000],
    [_quality_], [_poor_], [$-$0,713], [1], [no], [$-$0,713],
    [_installation_], [_easy_], [0,641], [1,5], [no], [0,962],
    prod, [_work_], [0,467], [1], [no], [0,467],
    prod, [_perfectly_], [0,655], [1], [no], [0,655],
    [_water_], [_clean_], [0,453], [1], [no], [0,453],
    [_water_], [_fresh_], [0,700], [1], [no], [0,700],
    prod, [_durable_], [0,536], [1], [sí], [$-$0,536],
  ))
  *Reseña:* $S = "2,988" \/ 8 = "0,374"$, es decir, $hat(r) = 3 + 2 dot "0,374" approx "3,7"$ estrellas: una reseña positiva con reservas. \
  *Aspectos:* _taste_ 1,00; _installation_ 0,96; _water_ $("0,453" + "0,700") \/ 2 = "0,58"$; #prod $("0,467" + "0,655" - "0,536") \/ 3 = "0,20"$; _quality_ $-"0,71"$. \
  Las medidas por aspecto dicen lo que la cifra global no dice: el cliente está contento con el sabor, el agua y la instalación, y se queja de la calidad y la duración del filtro.
]

// =====================================================================
= Colecciones de palabras <sec-colecciones>

Además del analizador, el modelo usa varias listas de palabras fijas. Son las que deciden qué es una opinión, qué es un centro y cómo se modifica cada valor:

#figure(kind: table,
  tabla((auto, auto, 1fr, auto), (left, right, left, left),
    ([Colección], [Palabras], [Ejemplos], [Uso]),
    [Semillas positivas y negativas], [20 + 20], [_good, great, excellent_ / _bad, terrible, poor_], [calcular la polaridad],
    [Negaciones], [5], [_not, n't, never, no, hardly_], [cambiar el signo],
    [Intensificadores], [15], [_very, extremely, slightly_ (@tab-intensidad)], [multiplicar el valor],
    [Pronombres del producto], [7], [_it, this, that, they, these, those, one_], [centro #prod],
    [Sustantivos genéricos], [7], [_product, item, unit, thing, purchase, machine, appliance_], [centro #prod],
    [Verbos neutros], [67], [_be, have, buy, install, use, keep, read, send_], [no son opinión],
    [Adverbios neutros], [41], [_only, finally, hopefully, recently, daily_], [no son opinión],
  ),
  caption: [Colecciones de palabras del modelo (archivo `src/nucleo.py`).],
) <tab-colecciones>

Al aplicar las reglas a las 1 498 reseñas se forma una colección más: la de las opiniones encontradas. Son 5 075 pares (centro, palabra): 2 345 con un adjetivo, 2 391 con un verbo y 339 con un adverbio, sobre 470 centros distintos; 204 están negadas y 187 tienen intensificador.

// =====================================================================
= Base de datos

El análisis sintáctico es la parte lenta: tarda minutos. Por eso se hace *una sola vez* y su resultado se guarda en una base de datos relacional (SQLite). Todas las medidas de la sección anterior se calculan después con consultas SQL, sin volver a leer el texto. Las tablas son:
- `productos`: un registro por producto (código, nombre, tienda, precio, calificaciones);
- `resenas`: un registro por reseña (producto, estrellas, título, texto, fecha);
- `opiniones`: un registro por opinión (reseña, centro, palabra, tipo, negada, intensidad), como las filas del ejemplo;
- `polaridades`: un registro por palabra con su polaridad;
- `puntuaciones`: la puntuación $S$ de cada reseña.

#nota[La polaridad se guarda en su propia tabla y no junto a cada opinión. La palabra _great_ aparece cientos de veces en `opiniones`, pero su polaridad es una sola: guardada en cada opinión estaría repetida cientos de veces, y al cambiar las semillas habría que corregirla en todas sus apariciones. Separada, cada polaridad se guarda una vez; cambiar las semillas sólo cambia la tabla `polaridades`, y las opiniones se vuelven a puntuar con una consulta.]

La puntuación de cada reseña, por ejemplo, es un promedio agrupado por reseña:
```sql
SELECT o.resena_id,
       AVG(MAX(-1.0, MIN(1.0,
           CASE WHEN o.negada = 1 THEN -1 ELSE 1 END * o.intensidad * p.polaridad))) AS S,
       COUNT(*) AS n_opiniones
FROM opiniones o
JOIN polaridades p ON p.palabra = o.palabra AND p.eje = 'centroide_base'
WHERE ABS(p.polaridad) >= 0.15
GROUP BY o.resena_id;
```
La medida por aspecto es la misma consulta agrupada por producto y centro en lugar de por reseña.

// =====================================================================
= Comparación con las estrellas <sec-comparacion>

Nadie ha marcado a mano cuáles opiniones son positivas, así que la única referencia disponible son las estrellas que cada persona le puso a su reseña. Si nuestras medidas son acertadas, deberían ir de la mano con ellas. Las cifras de esta sección se calculan sobre las 1 220 reseñas (81 %) que tienen al menos una opinión.

*Por estrellas.* La puntuación mediana crece con las estrellas (@tab-estrellas) y la correlación entre $S$ y las estrellas es 0,54. Las reseñas positivas se reconocen bien: el 96 % de las de 4 y 5 estrellas tiene $S > 0$. Las negativas no tanto: sólo el 47 % de las de 1 y 2 estrellas tiene $S < 0$.

#figure(kind: table,
  tabla((auto, auto, auto, auto), (center, right, right, right),
    ([Estrellas], [Reseñas con opiniones], [Mediana de $S$], [Con $S < 0$]),
    [1], [128], [$-$0,04], [55 %],
    [2], [28], [0,13], [36 %],
    [3], [59], [0,15], [37 %],
    [4], [103], [0,45], [13 %],
    [5], [895], [0,55], [5 %],
  ),
  caption: [Puntuación de la reseña según sus estrellas.],
) <tab-estrellas>

#nota[Las reseñas negativas se reconocen peor porque muchas quejas sobre electrodomésticos no usan adjetivos de opinión sino hechos: _it stopped working after two months_, _it didn't fit_. En la primera, _work_ cuenta como positiva, ya que el modelo no sabe que _stopped_ la invierte; en la segunda, _fit_ es un verbo neutro y no cuenta.]

*Por producto.* El orden de los productos por $overline(S)$ coincide con su orden por estrellas, salvo en dos pares cuyas estrellas difieren en 0,02 o menos (@tab-prod-s). Las estrellas estimadas quedan por debajo de las reales, porque las reseñas mezclan opiniones de los dos signos; sirven para comparar productos entre sí más que para predecir la calificación.

#figure(kind: table,
  tabla((auto, auto, auto, auto), (left, right, right, right),
    ([Producto], [Estrellas (muestra)], [$overline(S)$], [$3 + 2 overline(S)$]),
    [P3 Keurig K&J], [4,86], [0,603], [4,21],
    [P2 Linda's Essentials], [4,44], [0,419], [3,84],
    [P5 Frigidaire], [4,42], [0,466], [3,93],
    [P4 GE], [3,92], [0,283], [3,57],
    [P1 everydrop], [3,91], [0,368], [3,74],
  ),
  caption: [Estrellas promedio y puntuación media por producto.],
) <tab-prod-s>

*Por aspecto.* En los tres filtros de nevera (P1, P4, P5) el aspecto más mencionado es el propio filtro, con valores medios bajos (entre 0,24 y 0,38) y muchas opiniones negativas, mientras que el precio es claramente positivo (entre 0,45 y 0,71). Los clientes están conformes con lo que pagan y se quejan del funcionamiento del filtro, algo que las estrellas solas no dicen.

#figure(kind: table,
  tabla((auto, auto, auto, auto, auto, auto), (left, left, right, right, right, right),
    ([Producto], [Aspecto], [Menciones], [Positivas], [Negativas], [Valor medio]),
    [P1], [_filter_], [95], [63], [32], [0,25],
    [], [_price_], [23], [21], [2], [0,55],
    [P2], [_gap_], [40], [33], [7], [0,22],
    [], [_stove_], [19], [19], [0], [0,44],
    [P3], [_filter_], [75], [70], [5], [0,59],
    [], [_price_], [63], [62], [1], [0,77],
    [P4], [_filter_], [75], [50], [25], [0,24],
    [], [_price_], [25], [21], [4], [0,45],
    [P5], [_filter_], [62], [48], [14], [0,38],
    [], [_price_], [21], [21], [0], [0,71],
  ),
  caption: [Dos aspectos de cada producto: el más mencionado y el precio (en P2, que no tiene opiniones frecuentes sobre el precio, los dos más mencionados).],
) <tab-aspectos>

*Trabajo futuro: validar las medidas de otra manera.* Las estrellas son una referencia imperfecta: califican la experiencia completa, no cada opinión, y a veces contradicen el texto (una reseña de 1 estrella que dice _They work great_). Una validación más directa sería tomar una muestra de opiniones, pedirles a dos o más personas que marquen si cada una es positiva o negativa y sobre qué aspecto recae, y medir cuánto coincide el modelo con ellas (y cuánto coinciden ellas entre sí). También se podrían comparar las polaridades con un diccionario de palabras ya anotado, como el de Hu y Liu #cit(1).

// =====================================================================
= Limitaciones y mejoras

- *Frases de hechos.* _stop_ + verbo (_stopped working_) no invierte el verbo, y las quejas sin adjetivos (_it didn't fit_) no se capturan.
- *Negación sobre el sustantivo.* En _Not a great filter_, _not_ cuelga de _filter_ y no de _great_, así que la negación se pierde.
- *Una polaridad por palabra.* _cheap_ es bueno para el precio y malo para la calidad, pero recibe un único valor.
- *Frases sin sujeto.* _Very easy to install_ no tiene un sustantivo al que conectar _easy_.
- *Comparaciones.* En _a new filter from another store worked fine_, la opinión se le atribuye al producto reseñado.

// =====================================================================
= Conclusiones

Descomponer cada oración en un centro y sus palabras de opinión permite pasar de una cifra global a medidas por aspecto: en los filtros de nevera, el precio es positivo y las quejas se concentran en el funcionamiento. La polaridad de cada palabra se obtiene sin anotar datos, comparándola con dos listas de veinte semillas, y la negación y la intensidad ajustan su signo y su fuerza. Guardar las opiniones en una base de datos permite calcular todas las medidas con SQL sin volver a procesar el texto. La medida va de la mano con las estrellas en las reseñas positivas, pero reconoce sólo la mitad de las negativas; mejorar las reglas para las frases de hechos y validar con opiniones marcadas a mano son los siguientes pasos.

// =====================================================================
#heading(numbering: none)[Referencias]
#set text(size: 9.5pt)
#set enum(numbering: "[1]")
+ M. Hu y B. Liu. Mining and summarizing customer reviews. _Proc. ACM SIGKDD_, 2004, pp. 168--177.
+ P. D. Turney. Thumbs up or thumbs down? Semantic orientation applied to unsupervised classification of reviews. _Proc. ACL_, 2002.
+ Y. Hou, J. Li, Z. He, A. Yan, X. Chen y J. McAuley. Bridging language and items for retrieval and recommendation. _arXiv:2403.03952_, 2024.

#set text(size: 11pt)
// =====================================================================
#heading(numbering: none)[Anexo: dónde se hace cada paso en el cuaderno]

El cuaderno `notebooks/02_sentimiento_aspectos.ipynb` calcula todo lo que aparece en este artículo, y `src/nucleo.py` contiene las reglas y las colecciones de palabras.

#tabla((auto, 1fr, auto), (left, left, left),
  ([Sección del cuaderno], [Qué hace], [Sección del artículo]),
  [3. Datos], [Descarga y selecciona productos y reseñas], [2],
  [4. Base de datos], [Crea las cinco tablas en SQLite], [9],
  [5. Oraciones y opiniones], [Divide en oraciones y extrae los pares (centro, palabra) con negación e intensidad], [3, 4 y 5],
  [6. Polaridad], [Calcula la polaridad de cada palabra con las semillas], [6],
  [7. Medidas], [Calcula el valor de cada opinión y $S$ de cada reseña], [7],
  [8. El ejemplo], [Aplica el modelo a la reseña del ejemplo], [3 a 7],
  [9. Colecciones], [Cuenta las listas de palabras y las opiniones encontradas], [8],
  [10. Comparación], [Medidas por estrellas, por producto y por aspecto], [10],
  [11. Analizar un producto], [`analizar_producto("P1")`], [---],
)
