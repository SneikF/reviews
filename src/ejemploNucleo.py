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
nlp = cargar_spacy()              # modelo grande: un vector distinto para cada palabra
def vec(palabra):
    return nlp.vocab[palabra].vector if nlp.vocab.has_vector(palabra) else None

print(vec("good"))