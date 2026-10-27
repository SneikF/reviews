"""Núcleo del método: semillas (WordNet), ejes semánticos (centroide, PCA, logística),
extracción de adjetivos, verbos y adverbios, y medida S con pesos y contracción.

Es el mismo código de la sección 5 del cuaderno 02_sentimiento_aspectos.ipynb.
"""
import numpy as np
import pandas as pd

# ============================================================ 0. Cargar spaCy
def cargar_spacy(nombre="en_core_web_lg"):
    """Carga el modelo de spaCy; si no está instalado, lo instala en el MISMO Python del cuaderno.

    Se usa el modelo GRANDE (lg): el mediano (md) comprime los vectores y muchas palabras
    comparten el mismo vector (por ejemplo good y bad), lo que hace imposible distinguirlas."""
    import spacy, subprocess, sys, importlib, site
    try:
        return spacy.load(nombre, disable=["ner"])
    except OSError:
        print(f"Instalando {nombre} (una sola vez, ~400 MB; puede tardar unos minutos)...")
    version = ".".join(spacy.__version__.split(".")[:2]) + ".0"
    url = (f"https://github.com/explosion/spacy-models/releases/download/"
           f"{nombre}-{version}/{nombre}-{version}-py3-none-any.whl")
    for extra in ([], ["--user"], ["--break-system-packages"], ["--user", "--break-system-packages"]):
        r = subprocess.run([sys.executable, "-m", "pip", "install", "-q", *extra, url],
                           capture_output=True, text=True)
        if r.returncode == 0:
            break
    importlib.invalidate_caches()
    site.addsitedir(site.getusersitepackages())
    try:
        return spacy.load(nombre, disable=["ner"])
    except OSError:
        raise OSError(f"No se pudo instalar {nombre}. En una terminal ejecute:\n"
                      f"    {sys.executable} -m pip install {url}\n"
                      f"y reinicie el kernel.\nÚltimo error de pip:\n{r.stderr[-800:]}")


def comprobar_vectores(vec):
    """good y bad deben tener vectores distintos; si no, el modelo de spaCy tiene vectores comprimidos."""
    a, b = vec("good"), vec("bad")
    if a is None or b is None or float(unitario(a) @ unitario(b)) > 0.99:
        raise ValueError("good y bad tienen el mismo vector (o no tienen vector): use cargar_spacy('en_core_web_lg').")


# ============================================================ 1. Listas de semillas
SEMILLAS_POS_BASE = ["good", "great", "excellent", "perfect", "amazing", "awesome",
                     "wonderful", "nice", "fantastic", "superb"]
SEMILLAS_NEG_BASE = ["bad", "terrible", "awful", "poor", "horrible", "useless",
                     "worthless", "disappointing", "mediocre", "lousy"]
# Palabras propias del dominio (electrodomésticos)
SEMILLAS_POS_DOMINIO = ["sturdy", "quiet", "reliable", "durable", "efficient", "easy",
                        "convenient", "solid", "powerful", "effective"]
SEMILLAS_NEG_DOMINIO = ["leaky", "noisy", "flimsy", "defective", "broken", "loud",
                        "faulty", "unreliable", "fragile", "useless"]

INTENSIFICADORES = {"very": 1.5, "really": 1.5, "extremely": 2.0, "super": 1.5,
                    "so": 1.3, "incredibly": 2.0, "absolutely": 1.8, "totally": 1.5,
                    "highly": 1.5, "quite": 1.2, "pretty": 1.1, "fairly": 0.8,
                    "somewhat": 0.6, "slightly": 0.5, "barely": 0.3}
NEGACIONES = {"not", "n't", "never", "no", "hardly"}
# Verbos demasiado generales para expresar opinión por sí mismos
VERBOS_NEUTROS = {"be", "have", "do", "get", "make", "use", "buy", "go", "say", "take",
                  "come", "need", "want", "put", "see", "try", "give", "order", "purchase",
                  "receive", "install", "instal", "think", "know", "look", "seem", "become", "keep",
                  "fit", "replace", "call", "send", "find", "run", "turn", "hold", "let",
                  # verbos de acción y copulativos (no expresan opinión por sí mismos)
                  "read", "write", "ask", "tell", "pay", "wait", "start", "stop", "change", "remove",
                  "open", "close", "leave", "add", "show", "move", "happen", "mean", "check", "follow",
                  "taste", "smell", "feel", "sound", "appear", "remain", "stay", "ship", "arrive", "deliver"}
# Adverbios en -ly que no expresan opinión
ADVERBIOS_NEUTROS = {"only", "really", "actually", "finally", "hopefully", "definitely", "probably",
                     "usually", "basically", "literally", "exactly", "recently", "nearly", "currently",
                     "previously", "certainly", "simply", "totally", "completely", "likely", "daily",
                     "early", "originally", "initially", "eventually", "apparently", "obviously",
                     "honestly", "personally", "especially", "mostly", "fully", "slightly", "highly",
                     "fairly", "barely", "extremely", "incredibly", "absolutely", "truly", "seriously"}


def normalizar(texto):
    """Apóstrofos y comillas tipográficas -> rectas (así spaCy reconoce I'm, don't, you're)."""
    return (str(texto or "").replace("\u2019", "'").replace("\u2018", "'")
            .replace("\u201c", '"').replace("\u201d", '"'))
PRODUCTO = "<producto>"   # "it is great" -> opinión sobre el producto completo
PRONOMBRES_PRODUCTO = {"it", "this", "that", "they", "these", "those", "one"}
SUSTANTIVOS_PRODUCTO = {"product", "item", "unit", "thing", "purchase", "machine", "appliance"}


def unitario(v):
    n = np.linalg.norm(v)
    return v / n if n > 0 else v


# ============================================================ 2. Expansión con WordNet
def _sinonimos_antonimos(palabra, wn, max_sentidos=2):
    """Sinónimos y antónimos de los `max_sentidos` sentidos adjetivales más frecuentes."""
    sin, ant = set(), set()
    for s in wn.synsets(palabra, pos=wn.ADJ)[:max_sentidos]:
        for lema in s.lemmas():
            n = lema.name().lower()
            if n.isalpha():
                sin.add(n)
            for a in lema.antonyms():
                if a.name().isalpha():
                    ant.add(a.name().lower())
    return sin, ant


def expandir_semillas(pos, neg, wn, vec, iteraciones=1, max_sentidos=2, filtro=None, umbral=0.15):
    """Propagación de Hu y Liu (2004): un sinónimo conserva la orientación y un antónimo la
    invierte. Se descartan palabras sin vector, palabras ambiguas (en ambas listas) y, si se
    da `filtro` (un eje de referencia), las que no tienen en ese eje el signo esperado con
    magnitud de al menos `umbral`."""
    P, N = set(pos), set(neg)
    for _ in range(iteraciones):
        nP, nN = set(), set()
        for w in P:
            s, a = _sinonimos_antonimos(w, wn, max_sentidos); nP |= s; nN |= a
        for w in N:
            s, a = _sinonimos_antonimos(w, wn, max_sentidos); nN |= s; nP |= a
        P |= nP; N |= nN
    ambiguas = P & N
    P = {w for w in P - ambiguas if vec(w) is not None}
    N = {w for w in N - ambiguas if vec(w) is not None}
    if filtro is not None:
        P = {w for w in P if w in pos or (filtro(w) or 0) >= umbral}
        N = {w for w in N if w in neg or (filtro(w) or 0) <= -umbral}
    return sorted(P), sorted(N)


# ============================================================ 3. Ejes semánticos
class EjeSemantico:
    """polaridad(w) = cos(w, d) / escala, recortada a [-1, 1].
    `escala` = proyección media (en valor absoluto) de las semillas base, para que todos los
    ejes queden en la misma unidad: una semilla típica vale +-1."""

    def __init__(self, nombre, d, vec, calibrar_pos=SEMILLAS_POS_BASE,
                 calibrar_neg=SEMILLAS_NEG_BASE, info=None):
        self.nombre, self.vec, self.info = nombre, vec, info or {}
        self.d = unitario(np.asarray(d, dtype=float))
        P = [vec(w) for w in calibrar_pos if vec(w) is not None]
        N = [vec(w) for w in calibrar_neg if vec(w) is not None]
        if np.mean([unitario(v) @ self.d for v in P]) < np.mean([unitario(v) @ self.d for v in N]):
            self.d = -self.d                        # orientar: positivo hacia las semillas positivas
        self.escala = float(np.mean([abs(unitario(v) @ self.d) for v in P + N]))
        self._cache = {}

    def __call__(self, palabra):
        if palabra not in self._cache:
            v = self.vec(palabra)
            self._cache[palabra] = (None if v is None else
                                    float(np.clip((unitario(v) @ self.d) / self.escala, -1, 1)))
        return self._cache[palabra]


def eje_centroide(nombre, vec, pos, neg):
    """d = media(P) - media(N).  Equivale a la idea original: similitud media con los
    sinónimos positivos menos similitud media con los negativos."""
    P = np.array([unitario(vec(w)) for w in pos if vec(w) is not None])
    N = np.array([unitario(vec(w)) for w in neg if vec(w) is not None])
    return EjeSemantico(nombre, P.mean(0) - N.mean(0), vec,
                        info={"n_pos": len(P), "n_neg": len(N)})


def eje_pca(nombre, vec, pos, neg, max_pares=5000, semilla=0):
    """Primera componente principal de las diferencias p - n (todas las parejas posibles).
    Se calcula con la SVD de la matriz de diferencias D (sin centrar): el primer vector
    singular derecho es la dirección que mejor explica cómo cambia un vector al pasar de
    una palabra negativa a una positiva."""
    P = np.array([unitario(vec(w)) for w in pos if vec(w) is not None])
    N = np.array([unitario(vec(w)) for w in neg if vec(w) is not None])
    i, j = np.meshgrid(np.arange(len(P)), np.arange(len(N)), indexing="ij")
    i, j = i.ravel(), j.ravel()
    if len(i) > max_pares:
        k = np.random.default_rng(semilla).choice(len(i), max_pares, replace=False)
        i, j = i[k], j[k]
    D = P[i] - N[j]
    _, s, Vt = np.linalg.svd(D, full_matrices=False)
    var1 = float(s[0] ** 2 / np.sum(s ** 2))
    return EjeSemantico(nombre, Vt[0], vec,
                        info={"n_pos": len(P), "n_neg": len(N), "n_pares": len(D),
                              "varianza_pc1": var1})


def eje_logistico(nombre, vec, palabras, etiquetas, C=1.0):
    """Eje aprendido: regresión logística sobre los vectores de las palabras de opinión.
    Etiqueta = 1 si la reseña tiene 4-5 estrellas y 0 si tiene 1-2 (invertida si la opinión
    está negada). La dirección del eje es el vector de coeficientes w."""
    from sklearn.linear_model import LogisticRegression
    X, y = [], []
    for w, e in zip(palabras, etiquetas):
        v = vec(w)
        if v is not None:
            X.append(unitario(v)); y.append(e)
    X, y = np.array(X), np.array(y)
    modelo = LogisticRegression(C=C, class_weight="balanced", max_iter=2000).fit(X, y)
    return EjeSemantico(nombre, modelo.coef_[0], vec,
                        info={"n_entrenamiento": len(y), "exactitud_entrenamiento":
                              float(modelo.score(X, y))})


# ============================================================ 4. Extracción de opiniones
def _sujeto(verbo):
    for c in verbo.children:
        if c.dep_ in ("nsubj", "nsubjpass"):
            return c
    return None


def _aspecto_de_adjetivo(adj, prof=0):
    if prof > 5:
        return None
    if adj.dep_ == "amod" and adj.head.pos_ in ("NOUN", "PROPN"):
        return adj.head                                    # "great battery"
    if adj.dep_ == "conj" and adj.head.pos_ == "ADJ":
        return _aspecto_de_adjetivo(adj.head, prof + 1)    # "light and cheap"
    if adj.dep_ in ("acomp", "attr", "xcomp", "oprd"):
        return _sujeto(adj.head)                           # "the battery is great"
    return _sujeto(adj)                                    # adjetivo como raíz


def _nombre_aspecto(tok):
    if tok is None:
        return None
    if tok.pos_ == "PRON":       # "it/this/they" = el producto; "I/you/we" = la persona (no es aspecto)
        return PRODUCTO if tok.text.lower() in PRONOMBRES_PRODUCTO else None
    if tok.pos_ in ("NOUN", "PROPN"):
        lema = tok.lemma_.lower()
        return PRODUCTO if lema in SUSTANTIVOS_PRODUCTO else lema
    return None


def _modificadores(tok, lugares):
    """Negación (en la palabra o en su verbo) e intensificadores (sólo en la palabra)."""
    negada, intensidad = False, 1.0
    for p in lugares:
        for c in p.children:
            low = c.text.lower()
            if c.dep_ == "neg" or (low in NEGACIONES and c.dep_ in ("advmod", "det")):
                negada = True
            elif c.dep_ == "advmod" and low in INTENSIFICADORES and p is tok:
                intensidad *= INTENSIFICADORES[low]
    return negada, intensidad


def extraer_opiniones(doc, fuente="texto"):
    """Devuelve una lista de diccionarios, uno por palabra de opinión conectada a un centro.
    tipo = 'adjetivo' | 'verbo' | 'adverbio'."""
    salida = []
    for i_or, oracion in enumerate(doc.sents):
        for tok in oracion:
            low = tok.text.lower()
            if low in NEGACIONES or low in INTENSIFICADORES:
                continue
            tipo = centro = None
            lugares = [tok]
            # (a) adverbio/adjetivo que modifica a un verbo: "it works great", "works perfectly"
            #     sólo adverbios de modo (-ly) o adjetivos usados como adverbio; no "just", "always"...
            es_modo = (tok.pos_ == "ADJ" or (low.endswith("ly") and low not in ADVERBIOS_NEUTROS))
            if (tok.pos_ in ("ADV", "ADJ") and tok.dep_ == "advmod" and tok.head.pos_ == "VERB"
                    and tok.head.lemma_.lower() != "be"):
                if not es_modo:
                    continue
                tipo, lugares = "adverbio", [tok, tok.head]
                centro = _sujeto(tok.head)
                aspecto = _nombre_aspecto(centro) or PRODUCTO
            # (b) adjetivo conectado a un sustantivo
            elif tok.pos_ == "ADJ":
                centro = _aspecto_de_adjetivo(tok)
                aspecto = _nombre_aspecto(centro)
                if aspecto is None:
                    continue
                tipo = "adjetivo"
                if tok.dep_ in ("acomp", "attr", "xcomp", "oprd", "conj"):
                    lugares = [tok, tok.head]
            # (c) verbo de opinión: "I love it", "don't recommend this filter"
            elif tok.pos_ == "VERB" and tok.lemma_.lower() not in VERBOS_NEUTROS:
                tipo = "verbo"
                objeto = next((c for c in tok.children if c.dep_ in ("dobj", "obj")), None)
                suj = _sujeto(tok)
                if objeto is not None:
                    aspecto = _nombre_aspecto(objeto) or PRODUCTO
                elif suj is not None and suj.pos_ != "PRON":
                    aspecto = _nombre_aspecto(suj) or PRODUCTO     # "the filter broke"
                else:
                    aspecto = PRODUCTO
            else:
                continue
            negada, intensidad = _modificadores(tok, lugares)
            salida.append({"fuente": fuente, "oracion": i_or, "aspecto": aspecto,
                           "palabra": tok.lemma_.lower(), "tipo": tipo,
                           "negada": negada, "intensidad": intensidad})
    return salida


# ============================================================ 5. La medida
def puntuar(opiniones, polaridad, ids, tipos=("adjetivo",), peso_titulo=1.0,
            peso_producto=1.0, alfa=0.0, tau=0.15):
    """Puntuación por reseña.
        v_i = (-1 si negada) * m_i * p(palabra_i)            recortado a [-1, 1]
        S   = sum_i w_i v_i / (sum_i w_i + alfa)
    w_i = peso_titulo (si viene del título) * peso_producto (si el aspecto es el producto).
    Sólo cuentan palabras con |p| >= tau. Devuelve un DataFrame indexado por resena_id con
    columnas S y n (número de opiniones); S es NaN si la reseña no tiene opiniones."""
    d = opiniones[opiniones["tipo"].isin(tipos)]
    p = d["palabra"].map(polaridad).astype(float)
    ok = p.abs() >= tau
    d, p = d[ok], p[ok]
    v = (np.where(d["negada"], -1.0, 1.0) * d["intensidad"] * p).clip(-1, 1)
    w = (np.where(d["fuente"] == "titulo", peso_titulo, 1.0) *
         np.where(d["aspecto"] == PRODUCTO, peso_producto, 1.0))
    g = (pd.DataFrame({"resena_id": d["resena_id"], "wv": w * v, "w": w})
         .groupby("resena_id").agg(wv=("wv", "sum"), w=("w", "sum"), n=("w", "size")))
    g["S"] = g["wv"] / (g["w"] + alfa)
    return g[["S", "n"]].reindex(ids).assign(n=lambda x: x["n"].fillna(0).astype(int))


# ============================================================ 6. Explicar una reseña
def explicar_resena(titulo, texto, nlp, eje, tau=0.15, peso_titulo=2.0, peso_producto=1.5, alfa=1.0):
    """Desglose completo de una reseña: cada opinión con p, v, w y la puntuación S en las
    configuraciones A (adjetivos, promedio), B (+ verbos y adverbios) y C (+ pesos y contracción).

    Ejemplo:
        tabla, S = explicar_resena("Great machine", "The machine is quiet. I love it.", nlp, eje)
    """
    filas = []
    for fuente, t in (("titulo", titulo), ("texto", texto)):
        if t:
            filas += extraer_opiniones(nlp(normalizar(t)), fuente)
    if not filas:
        columnas = ["fuente", "oracion", "aspecto", "palabra", "tipo", "negada", "intensidad", "p", "cuenta", "v", "w"]
        return pd.DataFrame(columns=columnas), {"A": np.nan, "B": np.nan, "C": np.nan}
    d = pd.DataFrame(filas)
    d["p"] = d["palabra"].map(eje).astype(float)
    d["cuenta"] = d["p"].abs() >= tau
    d["v"] = (np.where(d["negada"], -1.0, 1.0) * d["intensidad"] * d["p"]).clip(-1, 1)
    d["w"] = (np.where(d["fuente"] == "titulo", peso_titulo, 1.0) *
              np.where(d["aspecto"] == PRODUCTO, peso_producto, 1.0))
    d.loc[~d["cuenta"], "v"] = np.nan
    d["resena_id"] = 0
    S = {}
    for c, cfg in {"A": dict(tipos=("adjetivo",)),
                   "B": dict(tipos=("adjetivo", "verbo", "adverbio")),
                   "C": dict(tipos=("adjetivo", "verbo", "adverbio"), peso_titulo=peso_titulo,
                             peso_producto=peso_producto, alfa=alfa)}.items():
        S[c] = float(puntuar(d, eje, [0], tau=tau, **cfg)["S"].iloc[0])
    return d.drop(columns="resena_id"), S
