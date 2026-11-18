# Genera paper/figuras/arbol_ejemplo.svg: árboles de dependencias (esquema) de la reseña del ejemplo.
# Cada palabra va en su orden en la oración (eje x) y a la profundidad de su nivel en el árbol (eje y).
import html
COL = {  # relleno, borde, texto
    "centro":  ("#dbe7f3", "#1f4e79", "#1f4e79"),
    "opinion": ("#e3f1e0", "#2e7d32", "#1b5e20"),
    "neg":     ("#fbe3e1", "#b23b2e", "#8e2a20"),
    "int":     ("#fdf0d5", "#b7791f", "#8a5a12"),
    "otro":    ("#ffffff", "#9a9a9a", "#444444"),
}
# (palabra, índice del padre o None, etiqueta, rol)
PANELES = [
    ("(a) Título", [
        ("Great", 1, "amod", "opinion"), ("taste", None, "raíz", "centro"),
        ("poor", 3, "amod", "opinion"), ("quality", 1, "appos", "centro")]),
    ("(b) Oración 2", [
        ("The", 1, "det", "otro"), ("installation", 2, "nsubj", "centro"), ("was", None, "raíz", "otro"),
        ("very", 4, "advmod", "int"), ("easy", 2, "acomp", "opinion"), ("and", 2, "cc", "otro"),
        ("it", 7, "nsubj", "centro"), ("works", 2, "conj", "opinion"), ("perfectly", 7, "advmod", "opinion")]),
    ("(c) Oración 3", [
        ("The", 1, "det", "otro"), ("water", 2, "nsubj", "centro"), ("is", None, "raíz", "otro"),
        ("clean", 2, "acomp", "opinion"), ("and", 3, "cc", "otro"), ("fresh", 3, "conj", "opinion")]),
    ("(d) Oración 4", [
        ("However", 2, "advmod", "otro"), ("it", 2, "nsubj", "centro"), ("is", None, "raíz", "otro"),
        ("not", 2, "neg", "neg"), ("durable", 2, "acomp", "opinion")]),
]
TEXTOS = {"(a) Título": "Great taste, poor quality", "(b) Oración 2": "The installation was very easy and it works perfectly.",
          "(c) Oración 3": "The water is clean and fresh.", "(d) Oración 4": "However, it is not durable."}
ANCHO, FS, H_NODO, DY, MARGEN = 760, 13, 24, 54, 14
out = []
y0 = 10
def ancho_txt(t): return 7.4 * len(t) + 16

def profundidad(nodos, i):
    d = 0
    while nodos[i][1] is not None:
        i = nodos[i][1]; d += 1
        assert d < 20, 'ciclo en el árbol'
    return d

for titulo, nodos in PANELES:
    prof = [profundidad(nodos, i) for i in range(len(nodos))]
    alto = 44 + max(prof) * DY + H_NODO / 2
    out.append(f'<text x="{MARGEN}" y="{y0 + 16}" font-size="13" font-weight="bold" fill="#1f4e79">{titulo}: '
               f'<tspan font-weight="normal" font-style="italic" fill="#222">'
               f'{html.escape(TEXTOS[titulo])}</tspan></text>')
    anchos = [ancho_txt(n[0]) for n in nodos]
    sep = 30
    total = sum(anchos) + sep * (len(nodos) - 1)
    x = (ANCHO - total) / 2
    cx = []
    for w in anchos:
        cx.append(x + w / 2); x += w + sep
    cy = [y0 + 44 + p * DY for p in prof]
    # aristas
    for i, (pal, padre, etq, rol) in enumerate(nodos):
        if padre is None:
            continue
        x1, y1 = cx[padre], cy[padre] + H_NODO / 2
        x2, y2 = cx[i], cy[i] - H_NODO / 2
        color = COL[rol][1] if rol != "otro" else "#9a9a9a"
        out.append(f'<line x1="{x1:.1f}" y1="{y1:.1f}" x2="{x2:.1f}" y2="{y2:.1f}" stroke="{color}" stroke-width="1.2"/>')
        mx, my = x1 + 0.62 * (x2 - x1), y1 + 0.62 * (y2 - y1)
        w = 7 * len(etq) + 8
        out.append(f'<rect x="{mx - w/2:.1f}" y="{my - 8:.1f}" width="{w:.1f}" height="15" rx="3" fill="#ffffff" opacity="0.92"/>')
        out.append(f'<text x="{mx:.1f}" y="{my + 4:.1f}" font-size="11" font-family="DejaVu Sans Mono, monospace" '
                   f'text-anchor="middle" fill="#555">{etq}</text>')
    # nodos
    for i, (pal, padre, etq, rol) in enumerate(nodos):
        f, b, t = COL[rol]
        w = anchos[i]
        out.append(f'<rect x="{cx[i] - w/2:.1f}" y="{cy[i] - H_NODO/2:.1f}" width="{w:.1f}" height="{H_NODO}" rx="5" '
                   f'fill="{f}" stroke="{b}" stroke-width="{1.6 if rol != "otro" else 1}"/>')
        out.append(f'<text x="{cx[i]:.1f}" y="{cy[i] + 4.5:.1f}" font-size="{FS}" font-style="italic" '
                   f'text-anchor="middle" fill="{t}">{html.escape(pal)}</text>')
    y0 += alto + 26
    out.append(f'<line x1="{MARGEN}" y1="{y0 - 12}" x2="{ANCHO - MARGEN}" y2="{y0 - 12}" stroke="#e2e2e2" stroke-width="1"/>')

# leyenda
x = MARGEN
for rol, nombre in [("centro", "centro"), ("opinion", "palabra de opinión"), ("int", "intensificador"),
                    ("neg", "negación"), ("otro", "otras palabras")]:
    f, b, t = COL[rol]
    out.append(f'<rect x="{x}" y="{y0 + 2}" width="16" height="13" rx="3" fill="{f}" stroke="{b}" stroke-width="1.4"/>')
    out.append(f'<text x="{x + 22}" y="{y0 + 13}" font-size="12" fill="#333">{nombre}</text>')
    x += 22 + 7 * len(nombre) + 26
alto_total = y0 + 24
svg = (f'<svg xmlns="http://www.w3.org/2000/svg" width="{ANCHO}" height="{alto_total}" viewBox="0 0 {ANCHO} {alto_total}" '
       f'font-family="New Computer Modern, Latin Modern Roman, serif">\n'
       f'<rect width="100%" height="100%" fill="#ffffff"/>\n' + "\n".join(out) + "\n</svg>\n")
open("arbol_ejemplo.svg", "w", encoding="utf-8").write(svg)
print("alto", alto_total)
