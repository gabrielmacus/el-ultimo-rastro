"""De un video de una acción con desplazamiento: qué pies apoyan en cada cuadro, sus fases, y si alguno patina.

    accion.py <video.webp> [--rival 1.3]   mide, propone las fases y las anota en <video>.json, que se puede corregir a mano

La regla vale para cualquiera: un pie apoyado no se mueve. El cuerpo avanza solo en el aire o dando pasos, que es lo que trae el
video. Si el rival está más lejos o más cerca, lo que falta se reparte únicamente entre los cuadros de aire (`corrimientos`).
"""
import json
import sys
from pathlib import Path

import numpy as np
from scipy import ndimage

FASES = ("quieto", "aviso", "impulso", "aire", "impacto", "recuperación")
MARGEN = .04     # largos de cuerpo que puede correrse un apoyo mientras está en el piso
MAS_DE_UN_SALTO = 1.8   # largos de cuerpo: más lejos, primero se acerca corriendo


def figura(cuadro):
    a = np.asarray(cuadro)[..., 3] > 127
    zonas, k = ndimage.label(a)
    return zonas == np.bincount(zonas.ravel())[1:].argmax() + 1 if k else a


def apoyos(m, piso, franja):
    """Los tramos que tocan el piso, de izquierda a derecha."""
    toca = ndimage.binary_closing(np.pad(m[piso - franja:piso + franja].any(0), 12), iterations=4)[12:-12]
    zonas, k = ndimage.label(toca)
    return [(int(x.min()), int(x.max())) for i in range(1, k + 1) if len(x := np.nonzero(zonas == i)[0]) >= franja]


def medir(cuadros):
    ms = [figura(c) for c in cuadros]
    abajo = np.array([np.nonzero(m.any(1))[0].max() for m in ms])
    xs = np.nonzero(ms[0].any(0))[0]
    largo, piso = max(int(np.ptp(xs)), int(np.ptp(np.nonzero(ms[0].any(1))[0]))) + 1, int(np.median(abajo[:5]))
    franja = max(3, round(largo * .02))
    pies = [apoyos(m, piso, franja) if b > piso - franja else [] for m, b in zip(ms, abajo)]
    centro = np.array([np.nonzero(m)[1].mean() for m in ms])
    return {"largo": largo, "piso": piso, "pies": pies, "centro": centro, "alto": piso - abajo, "ms": ms}


def patinadas(m, corrimiento=None):
    """Cuánto se corre cada apoyo desde que toca hasta que se levanta, en largos de cuerpo. `corrimiento`: lo que lo mueve la escena."""
    mueve = np.zeros(len(m["pies"])) if corrimiento is None else np.asarray(corrimiento, float)
    abiertos, todas = [], []
    for i, pies in enumerate(m["pies"]):
        siguen = []
        for a, b in pies:
            # el mismo pie: se pisa con el de antes. Vale el borde que menos se movió
            antes = next((p for p in abiertos if min(b, p["b"]) - max(a, p["a"]) > .4 * min(b - a, p["b"] - p["a"])), None)
            p = {"desde": i, "va": 0.} if antes is None else antes
            if antes is not None:
                # si cambió de ancho, se juntaron dos pies o uno rueda: ahí solo cuenta lo que lo mueve la escena
                mismo = abs((b - a) - (p["b"] - p["a"])) <= .12 * (p["b"] - p["a"])
                p["va"] += (min(a - p["a"], b - p["b"], key=abs) if mismo else 0) + mueve[i] - mueve[i - 1]
                abiertos.remove(p)
            p.update(a=a, b=b, hasta=i)
            siguen.append(p)
        todas += abiertos
        abiertos = siguen
    return [{"desde": p["desde"], "hasta": p["hasta"], "corre": round(float(p["va"] / m["largo"]), 3)} for p in todas + abiertos if p["hasta"] - p["desde"] >= 2]


def fases(m):
    """Propone una fase por cuadro, mirando los apoyos. Sin un cuadro en el aire no hay salto."""
    n, aire = len(m["pies"]), np.array([not p for p in m["pies"]])
    if not aire.any():
        return ["quieto"] * n
    zonas, k = ndimage.label(aire)
    vuelo = np.nonzero(zonas == np.bincount(zonas)[1:].argmax() + 1)[0]
    sale, cae = int(vuelo.min()), int(vuelo.max()) + 1
    # el que quedó quieto a ras del piso ya cayó, aunque pise un poco más atrás que al principio
    clavado = lambda i: m["alto"][i] < .06 * m["largo"] and all(abs(m[k][i + 1] - m[k][i]) <= 1 for k in ("alto", "centro"))
    cae = next((i for i in range(sale + 2, cae - 1) if clavado(i)), cae)
    dif = lambda i, j: np.logical_xor(m["ms"][i], m["ms"][j]).sum() / m["ms"][0].sum()
    empieza = next((i for i in range(sale) if dif(i, 0) > .06), 0)
    v = np.gradient(m["centro"])
    arranca = next((i for i in range(sale, 0, -1) if abs(v[i]) < .25 * abs(v[vuelo]).mean()), sale)
    frena = next((i for i in range(cae, n) if abs(v[i]) < .15 * abs(v[vuelo]).mean()), n - 1)
    termina = next((i for i in range(n - 1, frena, -1) if dif(i, n - 1) > .06), frena)
    return ["quieto" if i < empieza or i > termina else "aviso" if i < arranca else "impulso" if i < sale else "aire" if i < cae
            else "impacto" if i <= frena else "recuperación" for i in range(n)]


def corrimientos(fs, falta):
    """Cuánto correr cada cuadro para que llegue a otra distancia: solo avanza en el aire."""
    aire = np.array([f == "aire" for f in fs], float)
    return np.cumsum(aire) / max(1, aire.sum()) * falta


def empalme(m, fs, n, gs):
    """Por dónde pasar de una acción a la que sigue sin pararse en el medio: los dos cuadros más parecidos con los pies en el piso,
    y cuánto correr la segunda para que esos pies queden en el mismo lugar."""
    mejor = None
    for i in [i for i, f in enumerate(fs) if f in ("impacto", "recuperación") and len(m["pies"][i]) > 1]:
        for j in [j for j, g in enumerate(gs) if g in ("quieto", "aviso") and len(n["pies"][j]) == len(m["pies"][i]) and j < gs.index("aire")]:
            corre = [k[e] - h[e] for h, k in zip(n["pies"][j], m["pies"][i]) for e in (0, 1)]
            dx = round(float(np.median(corre)))
            pies = float(np.abs(np.array(corre) - dx).max() / m["largo"])
            otra = np.roll(n["ms"][j], dx, 1)
            distinto = np.logical_xor(m["ms"][i], otra).sum() / m["ms"][0].sum() + 4 * pies
            distinto += .02 * (i - fs.index("impacto") + gs.index("aire") - j)   # y cuanto menos se demore, mejor
            if mejor is None or distinto < mejor[0]:
                mejor = distinto, i, j, dx, pies
    return mejor


def controlar(m, fs, falta=0):
    malos = [] if "aire" in fs or abs(falta) < MARGEN * m["largo"] else ["nunca está en el aire: no puede avanzar sin deslizarse"]
    if abs(m["centro"][-1] - m["centro"][0] + falta) > MAS_DE_UN_SALTO * m["largo"]:
        malos.append("es más lejos que un salto creíble: primero tiene que acercarse corriendo")
    return malos + [f"un apoyo se corre {p['corre']:+.2f} largos entre los cuadros {p['desde']} y {p['hasta']}"
                    for p in patinadas(m, corrimientos(fs, falta) if "aire" in fs else np.linspace(0, falta, len(fs))) if abs(p["corre"]) > MARGEN]


def main():
    import hoja
    sys.stdout.reconfigure(encoding="utf-8")
    ruta = Path(sys.argv[1])
    m = medir(hoja.leer_video(ruta))
    fs = fases(m)
    avanza = float(m["centro"][-1] - m["centro"][0]) / m["largo"]
    pide = float(sys.argv[sys.argv.index("--rival") + 1]) if "--rival" in sys.argv else avanza
    print(f"avanza {avanza:.2f} largos;", ", ".join(f"{f} {fs.count(f)}" for f in FASES if f in fs), "cuadros; sube", round(max(m["alto"]) / m["largo"], 2))
    print("; ".join(controlar(m, fs, (pide - avanza) * m["largo"])) or "ningún apoyo patina")
    ruta.with_suffix(".json").write_text(json.dumps({"fases": fs, "avanza": avanza, "largo": m["largo"], "piso": m["piso"]}, ensure_ascii=False), encoding="utf-8")


if __name__ == "__main__":
    main()
