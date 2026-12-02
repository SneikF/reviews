"""Núcleo de SentiData: colecciones de palabras, polaridad por semillas, extracción de pares
(centro, palabra de opinión) y medidas. Lo usa el cuaderno notebooks/02_sentimiento_aspectos.ipynb
y corresponde a las secciones 3 a 8 del artículo paper/sentiData_projecto.typ.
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



# ============================================================ 1. Colecciones de palabras
# Semillas: veinte palabras positivas y veinte negativas de signo conocido (sección 6 del artículo)
# Adjetivos generales de opinión, ninguno propio de electrodomésticos. El número es arbitrario:
# agregar o quitar semillas sólo cambia los valores de las polaridades, no el método.
SEMILLAS_POS = ["good", "great", "excellent", "perfect", "amazing", "awesome",
                "wonderful", "nice", "fantastic", "superb",
                "outstanding", "brilliant", "terrific", "fabulous", "marvelous",
                "lovely", "pleasant", "impressive", "exceptional", "incredible"]
SEMILLAS_NEG = ["bad", "terrible", "awful", "poor", "horrible", "useless",
                "worthless", "disappointing", "mediocre", "lousy",
                "dreadful", "pathetic", "atrocious", "abysmal", "appalling",
                "shoddy", "inferior", "unpleasant", "miserable", "crappy"]
# Intensificadores y su factor m (sección 5)
INTENSIFICADORES = {"very": 1.5, "really": 1.5, "extremely": 2.0, "super": 1.5,
                    "so": 1.3, "incredibly": 2.0, "absolutely": 1.8, "totally": 1.5,
                    "highly": 1.5, "quite": 1.2, "pretty": 1.1, "fairly": 0.8,
                    "somewhat": 0.6, "slightly": 0.5, "barely": 0.3}
# Negaciones: cambian el signo (sección 4.2)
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



# ============================================================ 2. Polaridad de cada palabra
class Polaridad:
    """p(w) = cos(w, d) / escala, recortada a [-1, 1], con d = media(P) - media(N).

    cos(w, d) es proporcional a la similaridad media de w con las semillas positivas menos su
    similaridad media con las negativas. `escala` = valor absoluto medio de las semillas, para
    que una semilla típica valga +-1."""

    def __init__(self, vec, pos=SEMILLAS_POS, neg=SEMILLAS_NEG):
        self.vec = vec
        P = [unitario(vec(w)) for w in pos if vec(w) is not None]
        N = [unitario(vec(w)) for w in neg if vec(w) is not None]
        self.d = unitario(np.mean(P, axis=0) - np.mean(N, axis=0))
        self.escala = float(np.mean([abs(v @ self.d) for v in P + N]))
        self._cache = {}

    def __call__(self, palabra):
        if palabra not in self._cache:
            v = self.vec(palabra)
            self._cache[palabra] = (None if v is None else
                                    float(np.clip((unitario(v) @ self.d) / self.escala, -1, 1)))
        return self._cache[palabra]


# ============================================================ 3. Extracción de pares (centro, palabra de opinión)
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


# ============================================================ 4. Medidas
def valores(opiniones, polaridad, tau=0.15):
    """Añade p (polaridad), cuenta (|p| >= tau) y v = recorte((-1)^neg * m * p) a cada opinión."""
    d = opiniones.copy()
    d["p"] = d["palabra"].map(polaridad).astype(float)
    d["cuenta"] = d["p"].abs() >= tau
    d["v"] = (np.where(d["negada"], -1.0, 1.0) * d["intensidad"] * d["p"]).clip(-1, 1)
    d.loc[~d["cuenta"], "v"] = np.nan
    return d


def puntuar(opiniones, polaridad, ids, tau=0.15):
    """Puntuación de cada reseña: S = promedio de los valores v de sus opiniones (sólo |p| >= tau).
    Devuelve un DataFrame indexado por resena_id con S y n (número de opiniones);
    S es NaN si la reseña no tiene opiniones."""
    d = valores(opiniones, polaridad, tau)
    d = d[d["cuenta"]]
    g = d.groupby("resena_id").agg(S=("v", "mean"), n=("v", "size"))
    return g.reindex(ids).assign(n=lambda x: x["n"].fillna(0).astype(int))


def explicar_resena(titulo, texto, nlp, polaridad, tau=0.15):
    """Desglose de una reseña cualquiera: cada opinión con su centro, p, m, v, y la puntuación S.

    Ejemplo:
        tabla, S = explicar_resena("Great taste, poor quality", "The water is clean.", nlp, polaridad)
    """
    filas = []
    for fuente, t in (("titulo", titulo), ("texto", texto)):
        if t:
            filas += extraer_opiniones(nlp(normalizar(t)), fuente)
    columnas = ["fuente", "oracion", "aspecto", "palabra", "tipo", "negada", "intensidad", "p", "cuenta", "v"]
    if not filas:
        return pd.DataFrame(columns=columnas), np.nan
    d = valores(pd.DataFrame(filas), polaridad, tau)
    S = d.loc[d["cuenta"], "v"].mean() if d["cuenta"].any() else np.nan
    return d[columnas], float(S)
