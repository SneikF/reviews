"""Experimento: ¿qué pasa con las medidas de SentiData si se usan más semillas?

Compara tres conjuntos de semillas:
  base_10   : las 10 + 10 semillas del artículo
  doble_20  : las 10 + 10 del artículo más 10 + 10 nuevas (el doble)
  nuevas_10 : sólo las 10 + 10 nuevas (control: separa el efecto de "tener más semillas"
              del efecto de "qué semillas se agregaron")

No vuelve a analizar el texto: usa las opiniones ya guardadas en datos/resenas.db y sólo
recalcula las polaridades con los vectores de spaCy. No modifica la base de datos ni el proyecto.

Uso, desde la carpeta del proyecto y con el mismo Python del cuaderno:
    python experimentos/semillas.py
Los resultados quedan en experimentos/resultados_semillas/.
"""
import json
import sqlite3
import sys
from pathlib import Path

import numpy as np
import pandas as pd

BASE = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(BASE / "src"))
from nucleo import SEMILLAS_POS_BASE, SEMILLAS_NEG_BASE, Polaridad, puntuar, cargar_spacy, comprobar_vectores  # noqa: E402

TAU = 0.15
SALIDA = BASE / "experimentos" / "resultados_semillas"

# 10 + 10 semillas nuevas: adjetivos generales de opinión (ninguno propio de electrodomésticos)
NUEVAS_POS = ["outstanding", "brilliant", "terrific", "fabulous", "marvelous",
              "lovely", "pleasant", "impressive", "exceptional", "incredible"]
NUEVAS_NEG = ["dreadful", "pathetic", "atrocious", "abysmal", "appalling",
              "shoddy", "inferior", "unpleasant", "miserable", "crappy"]

CONJUNTOS = {
    "base_10":   (SEMILLAS_POS_BASE, SEMILLAS_NEG_BASE),
    "doble_20":  (SEMILLAS_POS_BASE + NUEVAS_POS, SEMILLAS_NEG_BASE + NUEVAS_NEG),
    "nuevas_10": (NUEVAS_POS, NUEVAS_NEG),
}

# Las ocho opiniones de la reseña del ejemplo del artículo: (centro, palabra, negada, m)
EJEMPLO = [("taste", "great", False, 1.0), ("quality", "poor", False, 1.0),
           ("installation", "easy", False, 1.5), ("<producto>", "work", False, 1.0),
           ("<producto>", "perfectly", False, 1.0), ("water", "clean", False, 1.0),
           ("water", "fresh", False, 1.0), ("<producto>", "durable", True, 1.0)]
PALABRAS_VER = ["great", "poor", "easy", "work", "perfectly", "clean", "fresh", "durable",
                "cheap", "return", "leak", "broke", "love", "recommend", "expensive", "noisy"]


def auc(pos, neg):
    """Probabilidad de que una palabra positiva tenga mayor polaridad que una negativa."""
    pos, neg = np.asarray(pos), np.asarray(neg)
    if len(pos) == 0 or len(neg) == 0:
        return float("nan")
    todos = np.concatenate([pos, neg])
    rangos = pd.Series(todos).rank().values
    return float((rangos[:len(pos)].sum() - len(pos) * (len(pos) + 1) / 2) / (len(pos) * len(neg)))


def lexico_hu_liu():
    try:
        from nltk.corpus import opinion_lexicon
        return set(opinion_lexicon.positive()), set(opinion_lexicon.negative())
    except Exception:
        try:
            import nltk
            nltk.download("opinion_lexicon", quiet=True)
            from nltk.corpus import opinion_lexicon
            return set(opinion_lexicon.positive()), set(opinion_lexicon.negative())
        except Exception as e:
            print("  (no se pudo cargar el léxico de Hu y Liu:", e, ")")
            return None


def medidas(opiniones, resenas, productos, polaridad):
    """Las medidas de la sección 10 del artículo para una función de polaridad."""
    ids = resenas.resena_id.values
    P = puntuar(opiniones, polaridad, ids, tau=TAU)
    r = resenas.assign(S=P["S"].values).dropna(subset=["S"])
    por_estrellas = r.groupby("estrellas").S.agg(resenas="size", mediana="median",
                                                 con_S_negativa=lambda s: (s < 0).mean())
    por_producto = (r.groupby("parent_asin").agg(estrellas=("estrellas", "mean"), S_media=("S", "mean"))
                    .join(productos.set_index("parent_asin")["id_corto"]).set_index("id_corto").sort_index())
    por_producto["estrellas_estimadas"] = 3 + 2 * por_producto["S_media"]
    resumen = {
        "cobertura": float(P["S"].notna().mean()),
        "resenas_con_opiniones": int(P["S"].notna().sum()),
        "correlacion_S_estrellas": float(r.S.corr(r.estrellas)),
        "acierto_positivas_4_5": float((r[r.estrellas >= 4].S > 0).mean()),
        "acierto_negativas_1_2": float((r[r.estrellas <= 2].S < 0).mean()),
        "orden_productos_por_S": list(por_producto.sort_values("S_media", ascending=False).index),
        "orden_productos_por_estrellas": list(por_producto.sort_values("estrellas", ascending=False).index),
    }
    # valor medio de filter y price por producto
    d = opiniones.copy()
    d["p"] = d["palabra"].map(polaridad).astype(float)
    d = d[d["p"].abs() >= TAU]
    d["v"] = (np.where(d["negada"], -1.0, 1.0) * d["intensidad"] * d["p"]).clip(-1, 1)
    d = d.merge(resenas[["resena_id", "parent_asin"]], on="resena_id").merge(
        productos[["parent_asin", "id_corto"]], on="parent_asin")
    aspectos = (d[d.aspecto.isin(["filter", "price"])].groupby(["id_corto", "aspecto"])
                .agg(menciones=("v", "size"), positivas=("v", lambda x: int((x > 0).sum())),
                     negativas=("v", lambda x: int((x < 0).sum())), valor_medio=("v", "mean")))
    return resumen, por_estrellas, por_producto, aspectos


def main():
    print("Cargando spaCy (en_core_web_lg)...")
    nlp = cargar_spacy()

    def vec(palabra):
        return nlp.vocab[palabra].vector if nlp.vocab.has_vector(palabra) else None
    comprobar_vectores(vec)

    for nombre, (pos, neg) in CONJUNTOS.items():
        faltan = [w for w in pos + neg if vec(w) is None]
        if faltan:
            print(f"  aviso: en {nombre} no tienen vector: {faltan}")

    con = sqlite3.connect(f"file:{BASE / 'datos' / 'resenas.db'}?mode=ro", uri=True)   # sólo lectura
    opiniones = pd.read_sql("SELECT resena_id, aspecto, palabra, tipo, negada, intensidad FROM opiniones", con)
    resenas = pd.read_sql("SELECT resena_id, parent_asin, estrellas FROM resenas ORDER BY resena_id", con)
    productos = pd.read_sql("SELECT parent_asin, id_corto FROM productos", con)
    con.close()
    print(f"{len(opiniones)} opiniones de {len(resenas)} reseñas leídas de la base de datos")

    SALIDA.mkdir(parents=True, exist_ok=True)
    vocabulario = sorted(set(opiniones.palabra))
    lex = lexico_hu_liu()
    todas_semillas = set().union(*[set(p) | set(n) for p, n in CONJUNTOS.values()])

    polaridades = pd.DataFrame({"palabra": vocabulario})
    resultados, tablas_estrellas, tablas_producto, tablas_aspectos = {}, [], [], []
    for nombre, (pos, neg) in CONJUNTOS.items():
        pol = Polaridad(vec, pos=pos, neg=neg)
        polaridades[nombre] = polaridades.palabra.map(pol)
        resumen, por_estrellas, por_producto, aspectos = medidas(opiniones, resenas, productos, pol)

        # el ejemplo del artículo
        v = [float(np.clip((-1 if neg_ else 1) * m * (pol(w) or 0.0), -1, 1)) for _, w, neg_, m in EJEMPLO]
        resumen["ejemplo_S"] = float(np.mean(v))
        resumen["ejemplo_valores"] = {w: round(x, 3) for (_, w, _, _), x in zip(EJEMPLO, v)}
        resumen["polaridad_palabras"] = {w: (None if pol(w) is None else round(pol(w), 3)) for w in PALABRAS_VER}
        resumen["semillas_pos"], resumen["semillas_neg"] = list(pos), list(neg)

        # validación externa: léxico de Hu y Liu, sin contar ninguna semilla de ningún conjunto
        if lex is not None:
            lp, ln = lex
            p_pos = [pol(w) for w in vocabulario if w in lp and w not in todas_semillas and pol(w) is not None]
            p_neg = [pol(w) for w in vocabulario if w in ln and w not in todas_semillas and pol(w) is not None]
            resumen["lexico_n_pos"], resumen["lexico_n_neg"] = len(p_pos), len(p_neg)
            resumen["lexico_acuerdo_signo"] = float((sum(x > 0 for x in p_pos) + sum(x < 0 for x in p_neg))
                                                     / max(1, len(p_pos) + len(p_neg)))
            resumen["lexico_auc"] = auc(p_pos, p_neg)

        resultados[nombre] = resumen
        tablas_estrellas.append(por_estrellas.assign(conjunto=nombre))
        tablas_producto.append(por_producto.assign(conjunto=nombre))
        tablas_aspectos.append(aspectos.assign(conjunto=nombre))

    # cómo cambian las polaridades del vocabulario respecto a base_10
    cambios = {}
    for nombre in ["doble_20", "nuevas_10"]:
        a, b = polaridades["base_10"], polaridades[nombre]
        ok = a.notna() & b.notna()
        cuenta_a, cuenta_b = a.abs() >= TAU, b.abs() >= TAU
        cambios[nombre] = {
            "correlacion_con_base": float(a[ok].corr(b[ok])),
            "cambio_medio_absoluto": float((a[ok] - b[ok]).abs().mean()),
            "palabras_que_cambian_de_signo": int(((a[ok] > 0) != (b[ok] > 0)).sum()),
            "palabras_que_dejan_de_contar": int((cuenta_a & ~cuenta_b & ok).sum()),
            "palabras_que_empiezan_a_contar": int((~cuenta_a & cuenta_b & ok).sum()),
        }
    resultados["cambios_respecto_a_base"] = cambios

    # frecuencia de cada palabra, para ver qué cambios importan más
    frec = opiniones.palabra.value_counts().rename("veces")
    polaridades = polaridades.join(frec, on="palabra")
    polaridades["dif_doble_menos_base"] = polaridades["doble_20"] - polaridades["base_10"]

    polaridades.round(4).to_csv(SALIDA / "polaridades.csv", index=False)
    pd.concat(tablas_estrellas).round(4).to_csv(SALIDA / "por_estrellas.csv")
    pd.concat(tablas_producto).round(4).to_csv(SALIDA / "por_producto.csv")
    pd.concat(tablas_aspectos).round(4).to_csv(SALIDA / "aspectos_filter_price.csv")
    with open(SALIDA / "resumen.json", "w", encoding="utf-8") as f:
        json.dump(resultados, f, ensure_ascii=False, indent=2)

    # resumen en pantalla
    filas = ["cobertura", "correlacion_S_estrellas", "acierto_positivas_4_5", "acierto_negativas_1_2",
             "ejemplo_S", "lexico_acuerdo_signo", "lexico_auc"]
    tabla = pd.DataFrame({n: {k: resultados[n].get(k) for k in filas} for n in CONJUNTOS})
    print("\n", tabla.round(3).to_string())
    print("\nCambios respecto a base_10:\n", pd.DataFrame(cambios).round(3).to_string())
    print(f"\nResultados guardados en {SALIDA}")


if __name__ == "__main__":
    main()
