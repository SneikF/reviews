# Genera un árbol de dependencias por archivo (uno por diapositiva) para la reseña del ejemplo.
# Cada palabra va en su orden en la oración (eje x) y a la profundidad de su nivel (eje y).
import html
COL = {"centro": ("#dbe7f3", "#1f4e79", "#1f4e79"), "opinion": ("#e3f1e0", "#2e7d32", "#1b5e20"),
       "neg": ("#fbe3e1", "#b23b2e", "#8e2a20"), "int": ("#fdf0d5", "#b7791f", "#8a5a12"),
       "otro": ("#ffffff", "#9a9a9a", "#444444")}
ARBOLES = {
    "arbol_titulo": [("Great", 1, "amod", "opinion"), ("taste", None, "raíz", "centro"),
                     ("poor", 3, "amod", "opinion"), ("quality", 1, "appos", "centro")],
    "arbol_oracion2": [("The", 1, "det", "otro"), ("installation", 2, "nsubj", "centro"), ("was", None, "raíz", "otro"),
                       ("very", 4, "advmod", "int"), ("easy", 2, "acomp", "opinion"), ("and", 2, "cc", "otro"),
                       ("it", 7, "nsubj", "centro"), ("works", 2, "conj", "opinion"), ("perfectly", 7, "advmod", "opinion")],
    "arbol_oracion3": [("The", 1, "det", "otro"), ("water", 2, "nsubj", "centro"), ("is", None, "raíz", "otro"),
                       ("clean", 2, "acomp", "opinion"), ("and", 3, "cc", "otro"), ("fresh", 3, "conj", "opinion")],
    "arbol_oracion4": [("However", 2, "advmod", "otro"), ("it", 2, "nsubj", "centro"), ("is", None, "raíz", "otro"),
                       ("not", 2, "neg", "neg"), ("durable", 2, "acomp", "opinion")],
}
FS, H, DY, SEP, M = 22, 38, 100, 36, 16
def ancho(t): return 12.6 * len(t) + 26

def dibujar(nodos):
    def prof(i):
        d = 0
        while nodos[i][1] is not None:
            i = nodos[i][1]; d += 1
            assert d < 20
        return d
    p = [prof(i) for i in range(len(nodos))]
    w = [ancho(n[0]) for n in nodos]
    W = sum(w) + SEP * (len(nodos) - 1) + 2 * M
    cx, x = [], M
    for a in w:
        cx.append(x + a / 2); x += a + SEP
    cy = [M + H / 2 + d * DY for d in p]
    out = []
    for i, (pal, padre, etq, rol) in enumerate(nodos):
        if padre is None:
            continue
        x1, y1, x2, y2 = cx[padre], cy[padre] + H / 2, cx[i], cy[i] - H / 2
        color = COL[rol][1] if rol != "otro" else "#9a9a9a"
        out.append(f'<line x1="{x1:.1f}" y1="{y1:.1f}" x2="{x2:.1f}" y2="{y2:.1f}" stroke="{color}" stroke-width="2"/>')
        mx, my = x1 + 0.74 * (x2 - x1), y1 + 0.74 * (y2 - y1)
        a = 10.5 * len(etq) + 12
        out.append(f'<rect x="{mx - a/2:.1f}" y="{my - 11:.1f}" width="{a:.1f}" height="21" rx="4" fill="#ffffff" opacity="0.94"/>')
        out.append(f'<text x="{mx:.1f}" y="{my + 5.5:.1f}" font-size="16" font-family="DejaVu Sans Mono, monospace" '
                   f'text-anchor="middle" fill="#555">{etq}</text>')
    for i, (pal, padre, etq, rol) in enumerate(nodos):
        f, b, t = COL[rol]
        out.append(f'<rect x="{cx[i] - w[i]/2:.1f}" y="{cy[i] - H/2:.1f}" width="{w[i]:.1f}" height="{H}" rx="7" '
                   f'fill="{f}" stroke="{b}" stroke-width="{2.4 if rol != "otro" else 1.4}"/>')
        out.append(f'<text x="{cx[i]:.1f}" y="{cy[i] + 7.5:.1f}" font-size="{FS}" font-style="italic" '
                   f'text-anchor="middle" fill="{t}">{html.escape(pal)}</text>')
    Hs = M + H + max(p) * DY + M
    return W, Hs, out

for nombre, nodos in ARBOLES.items():
    W, Hs, out = dibujar(nodos)
    svg = (f'<svg xmlns="http://www.w3.org/2000/svg" width="{W:.0f}" height="{Hs:.0f}" viewBox="0 0 {W:.0f} {Hs:.0f}" '
           f'font-family="New Computer Modern, Latin Modern Roman, serif">\n' + "\n".join(out) + "\n</svg>\n")
    open(f"{nombre}.svg", "w", encoding="utf-8").write(svg)
    print(nombre, round(W), round(Hs))
