// =====================================================================
// SentiData — diapositivas de la presentación (basadas en paper/sentiData_projecto.typ)
// Carpeta ignorada por git (ver .gitignore). Compilar:  typst compile presentacion.typ
// Los árboles de figuras/ se generan con figuras/arboles.py
// =====================================================================

#let azul = rgb("#1f4e79")
#let verde = rgb("#2e7d32")
#let rojo = rgb("#b23b2e")
#let naranja = rgb("#b7791f")
#let gris = luma(110)
#let prod = raw("<producto>")

#set document(title: "SentiData: Transformando reseñas en métricas", author: (
  "Juan David Güiza Niño", "Juan Sebastián Ochoa Cicua",
  "Deivy Alejandro Patarroyo Ramos", "Esneider Fabián Sierra Alba"))
#set page(paper: "presentation-16-9", margin: (x: 1.6cm, top: 1.1cm, bottom: 1.3cm),
  footer: context {
    set text(size: 11pt, fill: luma(130))
    if counter(page).get().first() > 1 [
      SentiData · Análisis de Bases de Datos 2026-II #h(1fr) #counter(page).display()
    ]
  })
#set text(font: "New Computer Modern", size: 20pt, lang: "es")
#set par(justify: false, leading: 0.6em)
#set table(stroke: none)

// ---------------------------------------------------------------- utilidades
#let diapo(titulo, cuerpo) = {
  pagebreak(weak: true)
  block(width: 100%, below: 0.8em)[
    #text(size: 26pt, weight: "bold", fill: azul)[#titulo]
    #v(-0.45em)
    #line(length: 100%, stroke: 1.2pt + azul)
  ]
  cuerpo
}
// recuadro de un esquema
#let nodo(cuerpo, color: azul, ancho: auto) = box(width: ancho, fill: color.lighten(87%),
  stroke: 1.3pt + color, radius: 6pt, inset: (x: 12pt, y: 9pt))[#align(center, cuerpo)]
// texto pequeño dentro de un recuadro
#let sub(t) = text(size: 14pt, fill: luma(70), t)
// flechas de los esquemas
#let fd = text(size: 24pt, fill: azul)[$arrow.r$]
#let fb = text(size: 24pt, fill: azul)[$arrow.b$]
// aclaración
#let nota(cuerpo) = block(fill: luma(245), stroke: (left: 2pt + luma(150)), inset: 9pt, radius: 3pt, width: 100%)[
  #set text(size: 15pt)
  *Nota.* #cuerpo
]
// cifra grande
#let cifra(valor, texto, color: azul) = block(fill: color.lighten(88%), radius: 5pt, inset: 12pt, width: 100%)[
  #align(center)[
    #text(size: 36pt, weight: "bold", fill: color)[#valor] \
    #text(size: 15pt)[#texto]
  ]
]
// barra horizontal: valor en [-1, 1]
#let barra(v, escala: 6.5cm) = {
  let color = if v >= 0 { verde } else { rojo }
  box(width: calc.abs(v) * escala, height: 0.62cm, fill: color, radius: 2pt)
}
// fila de una lista de dos columnas: etiqueta en azul y contenido
#let fila(etiqueta, contenido) = (
  text(weight: "bold", fill: azul)[#etiqueta],
  contenido,
)
// diapositiva de un árbol de dependencias
#let arbol(titulo, archivo, texto, regla) = diapo(titulo)[
  #align(center)[#text(size: 22pt, style: "italic")[#texto]]
  #v(0.2cm)
  #align(center + horizon, block(width: 100%, height: 7cm, image(archivo, width: 100%, height: 100%, fit: "contain")))
  #v(0.2cm)
  #align(center)[#text(size: 18pt)[#regla]]
  #align(center)[
    #set text(size: 14pt)
    #text(fill: azul)[■] centro #h(0.8em) #text(fill: verde)[■] palabra de opinión #h(0.8em)
    #text(fill: naranja)[■] intensificador #h(0.8em) #text(fill: rojo)[■] negación
  ]
]

// =====================================================================
// Portada
// =====================================================================
#grid(
  columns: (1fr, auto),
  align: (left + horizon, right + horizon),
  text(size: 15pt, fill: luma(90))[Universidad Nacional de Colombia · Análisis de Bases de Datos · 2026-II],
  image("figuras/escudo_unal.jpg", height: 2.4cm),
)
#v(1.2cm)
#text(size: 40pt, weight: "bold", fill: azul)[SentiData]
#v(-0.6em)
#text(size: 24pt)[Transformando reseñas en métricas]
#v(-0.2em)
#line(length: 100%, stroke: 1.2pt + azul)
#v(0.6cm)
#text(size: 16pt)[
  Juan David Güiza Niño · Juan Sebastián Ochoa Cicua \
  Deivy Alejandro Patarroyo Ramos · Esneider Fabián Sierra Alba
]

// =====================================================================
#diapo[Problema][
  #v(1fr)
  #set text(size: 24pt)
  #set par(leading: 0.8em)
  Las estrellas estiman cuánto le gustó un producto a un cliente, pero no reflejan cómo se sintió. Además un producto puede tener miles de reseñas y no hay modo de filtrar por características o atributos (segregación). 

  #v(0.9cm)
  Proponemos dividir el texto en oraciones, encontrar en cada una su #text(fill: azul)[*centro*] y sus #text(fill: verde)[*palabras de opinión*], y darle a cada palabra un valor entre $-1$ y $1$.
  #v(1fr)
]

// =====================================================================
#diapo[Los datos][
  #v(1fr)
  #set text(size: 20pt)
  #grid(columns: (auto, 1fr), column-gutter: 1cm, row-gutter: 0.9cm, align: (right + top, left + top),
    ..fila[Sitio][Amazon Reviews 2023, del McAuley Lab (UC San Diego): \ #text(fill: luma(80))[`amazon-reviews-2023.github.io`]],
    ..fila[Selección][los 5 productos más calificados de la categoría _Appliances_ \ y, de cada uno, 300 reseñas elegidas al azar, \ todas con la misma probabilidad de quedar en la muestra],
    ..fila[Herramientas][Python (`pandas`) para descargar y seleccionar, \ spaCy para analizar el texto y SQLite para guardar los datos],
  )
  #v(1fr)
  #align(center, text(size: 16pt, fill: luma(90))[Resultado: 1 498 reseñas de 5 productos: 3 filtros de agua para nevera, 1 filtro para cafetera y 1 cubierta para estufa.])
]

// =====================================================================

#diapo[Paso 1: de la reseña a los centros][
  #align(center, text(size: 21pt)[
    Reseña #text(fill: luma(90))[(texto)] #h(0.5em) $arrow.r$ #h(0.5em)
    spaCy #text(fill: luma(90))[(Descomponer)] #h(0.5em) $arrow.r$ #h(0.5em)
    árbol de dependencias
  ])
  #v(0.5cm)
  #line(length: 100%, stroke: 0.5pt + luma(190))
  #v(0.3cm)
  #text(size: 21pt)[El #text(fill: azul)[*centro*] de una opinión es el sustantivo del que habla esa opinión: el aspecto del producto que se evalúa. En el árbol de dependencias se encuentra así:]
  #v(0.35cm)
  #set text(size: 19pt)
  #grid(columns: (1fr, auto), column-gutter: 1.2cm, row-gutter: 0.5cm, align: (left + horizon, left + horizon),
    [si un adjetivo está pegado a un sustantivo, el centro es ese sustantivo], [_great #text(fill: azul)[*taste*]_],
    [si un adjetivo completa al verbo, el centro es el sujeto del verbo], [_the #text(fill: azul)[*installation*] was easy_],
    [si la opinión es un verbo o un adverbio, el centro es el sujeto del verbo], [_#text(fill: azul)[*it*] works perfectly_],
  )
]

// =====================================================================
#diapo[spaCy][
  #v(0.6fr)
  #text(size: 22pt)[Biblioteca de Python, de código abierto, para procesamiento de lenguaje natural. Usamos su modelo de inglés `en_core_web_lg`.]
  #v(0.6fr)
  #set text(size: 21pt)
  #grid(columns: (auto, 1fr), column-gutter: 0.8cm, row-gutter: 0.7cm, align: (right + top, left + top),
    text(weight: "bold", fill: azul)[1], [divide el texto en oraciones],
    text(weight: "bold", fill: azul)[2], [identifica la clase de cada palabra: sustantivo, adjetivo, verbo…],
    text(weight: "bold", fill: azul)[3], [encuentra de qué palabra depende cada una: el árbol de dependencias],
    text(weight: "bold", fill: azul)[4], [le da a cada palabra un vector de 300 números que resume su significado: \ con él se calcula el número de cada palabra (paso 3) \
      #text(size: 16pt, fill: luma(80))[300 lo fija el modelo: es un tamaño usual para vectores de palabras, suficiente para distinguir \ muchos matices de significado sin volver lentos los cálculos.]],
  )
  #v(1fr)
]

// =====================================================================
#diapo[Ejemplo][
  #let unidad(etiqueta, texto) = (
    box(fill: azul, radius: 4pt, inset: (x: 10pt, y: 6pt), text(fill: white, weight: "bold")[#etiqueta]),
    text(size: 22pt, style: "italic")[#texto],
  )
  #v(0.4cm)
  #grid(columns: (auto, 1fr), column-gutter: 16pt, row-gutter: 16pt, align: horizon,
    ..unidad[Título][Great taste, poor quality],
    ..unidad[1][I bought this filter for my fridge.],
    ..unidad[2][The installation was very easy and it works perfectly.],
    ..unidad[3][The water is clean and fresh.],
    ..unidad[4][However, it is not durable.],
  )
  #v(0.6cm)
  #align(center, text(size: 18pt, fill: luma(70))[Cada unidad tiene su propio árbol de dependencias. La oración 1 no tiene opiniones.])
]

// =====================================================================
#arbol([Árbol de dependencias: el título], "figuras/arbol_titulo.svg",
  [Great taste, poor quality],
  [Adjetivo pegado a un sustantivo (`amod`): el centro es el sustantivo.])

#arbol([Árbol de dependencias: oración 2], "figuras/arbol_oracion2.svg",
  [The installation was very easy and it works perfectly.],
  [Adjetivo que completa al verbo (`acomp`) con intensificador; verbo y adverbio de opinión.])

#arbol([Árbol de dependencias: oración 3], "figuras/arbol_oracion3.svg",
  [The water is clean and fresh.],
  [Adjetivos coordinados (`conj`): _fresh_ hereda el centro de _clean_.])

#arbol([Árbol de dependencias: oración 4], "figuras/arbol_oracion4.svg",
  [However, it is not durable.],
  [Negación (`neg`): _not_ cuelga del verbo _is_, igual que _durable_.])

// =====================================================================
#diapo[Paso 2: palabras de opinión][
  #v(1fr)
  #set text(size: 21pt)
  #grid(columns: (auto, 1fr, auto), column-gutter: 1cm, row-gutter: 0.9cm, align: (left + horizon, left + horizon, left + horizon),
    text(weight: "bold", fill: verde)[Adjetivos], [pegados a un sustantivo o completando un verbo], text(style: "italic")[great taste, was easy],
    text(weight: "bold", fill: verde)[Verbos], [que expresan una opinión], text(style: "italic")[it works, I love it],
    text(weight: "bold", fill: verde)[Adverbios], [de modo (en _-ly_), que modifican a un verbo], text(style: "italic")[works perfectly],
  )
  #v(1fr)
  #align(center, text(size: 16pt, fill: luma(90))[Los verbos que sólo describen acciones (_buy, install, use_) no son palabras de opinión.])
]

// =====================================================================
#diapo[Paso 3: palabras como vectores][
  #grid(columns: (1fr, 1fr), column-gutter: 1.2cm,
    [
      #set text(size: 20pt)
      spaCy representa cada palabra $a$ con un vector
      $ bold(a) = (x_1, x_2, dots, x_300) in RR^300 $
      #v(0.1cm)
      La cercanía entre dos palabras $a$ y $s$ está dada por:
      $ cos(a, s) = (bold(a) dot bold(s)) / (norm(bold(a)) thin norm(bold(s))) $
      Vale $1$ si los vectores apuntan en la misma dirección y $0$ si no tienen relación.
    ],
    [
      #set text(size: 20pt)
      *La idea*
      #v(0.15cm)
      - Los vectores se aprendieron de grandes cantidades de texto: palabras que se usan en contextos parecidos tienen vectores parecidos (_great_ y _excellent_ quedan cerca).
      - Así, el número de cualquier palabra se obtiene comparándola con unas pocas palabras de signo conocido, sin un diccionario anotado a mano.
    ],
  )
]

// =====================================================================
#diapo[Paso 3: de la palabra a un número][
  #set text(size: 19pt)
  Dos listas de *semillas*, palabras de signo conocido: $P$, 20 positivas (_good, great, excellent…_), y $N$, 20 negativas (_bad, terrible, poor…_).
  #v(0.3cm)
  // etiqueta | lado izquierdo | = | lado derecho | explicación: los signos = quedan en la misma columna
  #let expl(cuerpo) = text(size: 15pt, fill: luma(80), cuerpo)
  #grid(columns: (auto, auto, auto, auto, 1fr), column-gutter: (0.7cm, 0.25em, 0.25em, 0.8cm),
    row-gutter: 0.6cm, align: (right + horizon, right + horizon, center + horizon, left + horizon, left + horizon),
    text(weight: "bold", fill: azul)[Diferencia],
    $D(a)$, $=$, $display(1/abs(P) sum_(s in P) cos(a, s) - 1/abs(N) sum_(s in N) cos(a, s))$,
    expl[cuánto más se parece $a$ a las positivas que a las negativas],
    text(weight: "bold", fill: azul)[Escala],
    $c$, $=$, $display(1/40 sum_(s in P union N) abs(D(s)))$,
    expl[la misma diferencia calculada para cada semilla: cuánto se separan, en promedio, las propias semillas],
    text(weight: "bold", fill: azul)[Polaridad],
    $p(a)$, $=$, $display(D(a) / c)$,
    expl[dividir por $c$ hace que una semilla típica valga $plus.minus 1$; el resultado se deja entre $-1$ y $1$],
  )
  #v(0.35cm)
  #align(center)[
    _easy_: #h(0.3em) $p = "0,641"$ #text(size: 16pt, fill: verde)[(se parece más a las positivas)] #h(1.5em)
    _cheap_: #h(0.3em) $p = "0,055"$ #text(size: 16pt, fill: luma(90))[($abs(p) < "0,15"$: no cuenta)]
  ]
]

// =====================================================================
#diapo[Paso 4: negación][
  #v(1fr)
  #set text(size: 21pt)
  Una palabra de opinión está *negada* si de ella, o del verbo del que depende, cuelga una negación: #text(fill: rojo)[_not, n't, never, no, hardly_].

  #v(0.4cm)
  Una palabra negada cambia de signo.
  #v(0.9cm)
  #align(center)[
    #text(size: 24pt, style: "italic")[it is #text(fill: rojo)[not] durable] \
    #v(0.2cm)
    #text(size: 18pt, fill: luma(80))[_not_ cuelga del verbo _is_, igual que _durable_] \
    #v(0.3cm)
    #text(size: 24pt)[$p("durable") = +"0,536" quad arrow.r quad$ #text(fill: rojo)[$-"0,536"$]]
  ]//En toda la presentación no se entiende cómo a una palabra se le asocia un número
  #v(1fr)
]

// =====================================================================

#diapo[Paso 5: intensificadores][
  #v(0.5fr)
  #set text(size: 20pt)
  Cada palabra de opinión $a$ tiene su número, la polaridad $p(a) in [-1, 1]$ (paso 3).

  #v(0.3cm)
  Un *intensificador* es un adverbio (`advmod`) que cuelga de una palabra de opinión ---un adjetivo, un verbo o un adverbio--- y multiplica su polaridad por un factor $m$:
  $ m dot p(a) $
  #v(0.5fr)
  #align(center)[
    #text(size: 22pt, style: "italic")[The installation was #text(fill: naranja)[very] #text(fill: verde)[easy]] \
    #v(0.25cm)
    #text(size: 20pt)[$p("easy") = "0,641"$ #h(1.2em) #text(fill: naranja)[_very_]: $m = "1,5"$ #h(1.2em) $"1,5" times "0,641" = "0,962"$]
  ]
  #v(0.5fr)
]

// =====================================================================
#diapo[Intensificadores: el factor $m$][
  #grid(columns: (1fr, 1fr), column-gutter: 1.4cm, align: horizon,
    [
      #set text(size: 20pt)
      - $m > 1$ refuerza la opinión; $m < 1$ la atenúa; sin intensificador, $m = 1$.
      - El resultado nunca pasa de $1$ ni baja de $-1$: _very nice_ daría $"1,5" times "0,99" approx "1,49"$ y queda en $1$.
      - Los valores de $m$ son fijos y se asignaron a mano, ordenando los adverbios por la fuerza que expresan en inglés. Son un parámetro del modelo, como las semillas.
    ],
    [
      #set text(size: 17pt)
      #table(columns: (1fr, auto), align: (left, right), inset: (x: 8pt, y: 4pt),
        table.hline(stroke: 0.8pt),
        table.header([*Intensificador*], [$m$]),
        table.hline(stroke: 0.5pt),
        [_extremely, incredibly_], [2],
        [_absolutely_], [1,8],
        [_very, really, highly, super, totally_], [1,5],
        [_so_], [1,3],
        [_quite_], [1,2],
        [_pretty_], [1,1],
        [_fairly_], [0,8],
        [_somewhat_], [0,6],
        [_slightly_], [0,5],
        [_barely_], [0,3],
        table.hline(stroke: 0.8pt),
      )
    ],
  )
]

// =====================================================================
#diapo[Paso 6: las medidas][
  #v(1fr)
  // etiqueta | lado izquierdo | = | lado derecho | explicación: los signos = quedan en la misma columna
  #let medida(nombre, izq, der, nota) = (
    text(size: 21pt, weight: "bold", fill: azul)[#nombre],
    text(size: 22pt, izq), text(size: 22pt, $=$), text(size: 22pt, der),
    text(size: 15pt, fill: luma(90))[#nota],
  )
  #grid(columns: (auto, auto, auto, auto, 1fr), column-gutter: (0.8cm, 0.25em, 0.25em, 0.8cm),
    row-gutter: 0.75cm, align: (left + horizon, right + horizon, center + horizon, left + horizon, left + horizon),
    ..medida([Opinión], $v_i$, $max(-1, min(1, (-1)^("neg"_i) dot m_i dot p(a_i)))$, [signo por la negación, factor $m_i$ por la intensidad, polaridad $p(a_i)$; $max$ y $min$ dejan el valor entre $-1$ y $1$]),
    ..medida([Reseña], $S$, $1/n sum_(i=1)^n v_i$, [promedio de los valores de sus $n$ opiniones]),
    ..medida([Producto], $overline(S)$, $1/k sum_(j=1)^k S_j$, [promedio de sus $k$ reseñas: cada cliente cuenta una vez]),
    ..medida([Estrellas], $hat(r)$, $3 + 2 overline(S)$, [lleva $-1$, $0$ y $1$ a 1, 3 y 5 estrellas]),
  )
  #v(1fr)
]

// =====================================================================
#diapo[Ejemplo][
  #grid(columns: (1.35fr, 1fr), column-gutter: 1cm, align: horizon,
    [
      #set text(size: 16.5pt)
      #table(columns: (auto, auto, auto, auto, auto, auto), align: (left, left, right, right, center, right), inset: (x: 7pt, y: 4.2pt),
        table.hline(stroke: 0.8pt),
        table.header([*Centro*], [*Palabra*], [$p$], [$m$], [*Neg.*], [$v$]),
        table.hline(stroke: 0.5pt),
        [_taste_], [_great_], [1,000], [1], [no], [1,000],
        [_quality_], [_poor_], [$-$0,713], [1], [no], text(fill: rojo)[$-$0,713],
        [_installation_], [_easy_], [0,641], text(fill: naranja)[1,5], [no], [0,962],
        prod, [_work_], [0,467], [1], [no], [0,467],
        prod, [_perfectly_], [0,655], [1], [no], [0,655],
        [_water_], [_clean_], [0,453], [1], [no], [0,453],
        [_water_], [_fresh_], [0,700], [1], [no], [0,700],
        prod, [_durable_], [0,536], [1], text(fill: rojo)[sí], text(fill: rojo)[$-$0,536],
        table.hline(stroke: 0.8pt),
      )
    ],
    [
      #set text(size: 19pt)
      Cada fila es una opinión de la reseña: $v = plus.minus m dot p$, con signo $-$ si está negada.
      #v(0.6cm)
      *Reseña:* \
      $S = ("1,000" - "0,713" + dots - "0,536") / 8 = "2,988" / 8 = "0,374"$
      #v(0.6cm)
      *Estrellas estimadas:* \
      $hat(r) = 3 + 2 dot "0,374" approx "3,7"$
    ],
  )
]
// =====================================================================
#diapo[Resultados: comparación con las estrellas][
  #v(1fr)
  #grid(columns: (1fr, 1fr, 1fr, 1fr), column-gutter: 0.5cm,
    cifra[81 %][reseñas con al menos una opinión],
    cifra[0,54][correlación entre $S$ y las estrellas],
    cifra(color: verde)[96 %][reseñas de 4–5 estrellas con $S > 0$],
    cifra(color: rojo)[47 %][reseñas de 1–2 estrellas con $S < 0$],
  )
  
  #v(1fr)
]

// =====================================================================
#diapo[Referencias][
  #v(0.4cm)
  #set text(size: 18pt)
  #set par(hanging-indent: 1.2em)
  M. Hu y B. Liu. Mining and summarizing customer reviews. _Proceedings of ACM SIGKDD_, 2004, pp. 168--177.

  #v(0.35cm)
  P. D. Turney. Thumbs up or thumbs down? Semantic orientation applied to unsupervised classification of reviews. _Proceedings of ACL_, 2002.

  #v(0.35cm)
  Y. Hou, J. Li, Z. He, A. Yan, X. Chen y J. McAuley. Bridging language and items for retrieval and recommendation. _arXiv:2403.03952_, 2024 (Amazon Reviews 2023).

  #v(0.35cm)
  M. Honnibal, I. Montani, S. Van Landeghem y A. Boyd. spaCy: Industrial-strength natural language processing in Python, 2020. `doi:10.5281/zenodo.1212303`.
]

// =====================================================================
#pagebreak()
#v(1fr)
#align(center)[
  #text(size: 44pt, weight: "bold", fill: azul)[Gracias]
  #v(0.4cm)
  #text(size: 18pt, fill: luma(90))[SentiData · Análisis de Bases de Datos · 2026-II]
]
#v(1fr)
