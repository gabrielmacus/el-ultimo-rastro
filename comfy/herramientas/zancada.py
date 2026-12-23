"""El largo de paso de cada fila de una hoja del juego, en metros: cuánto retrocede el pie apoyado en una vuelta entera. Si el juego
avanza otra cosa, patina.

El pie que pisa va para atrás, parejo: se busca el corrimiento hacia atrás con que mejor coinciden los pies de un cuadro con los del
siguiente. Lo que está quieto (la punta de la lanza) no cuenta. De espalda el pie que pisa queda tapado y casi no se mide: ahí se usa
el de la diagonal de al lado.
"""
import re
from pathlib import Path

import numpy as np
from PIL import Image

CELDA, FILAS = 256, "S SE E NE N NW W SW".split()
# hacia dónde se va en pantalla en cada fila, y cuántos píxeles del juego es un metro para ese lado (un metro cuadrado es un rombo de 64 x 32)
AVANCE = np.array([(0, 1), (2, 1), (1, 0), (2, -1), (0, -1)], float)
AVANCE /= np.linalg.norm(AVANCE, axis=1)[:, None]
POR_METRO = [1 / np.hypot((x / 32 + y / 16) / 2, (y / 16 - x / 32) / 2) for x, y in AVANCE]
VECINA = {0: 1, 4: 3}


def retroceso(celdas, fila, franja, largo=31):
    """Píxeles de la hoja que retrocede el pie entre un cuadro y el siguiente, o None si no se distingue."""
    d = AVANCE[fila]
    lado = np.array([-d[1], d[0]])
    m = [np.asarray(c, float) for c in celdas]
    alturas = [np.nonzero(c[..., 3].any(1))[0] for c in m]
    piso, tope = np.median([y.max() for y in alturas]), np.median([y.min() for y in alturas])
    y0 = int(piso - (piso - tope) * franja)
    curva = np.zeros(largo)
    for salto in (1, 2):
        for i, a in enumerate(m):
            b = m[(i + salto) % len(m)]
            quieto = (b[..., 3] > 0) & (np.abs(a[..., :3] - b[..., :3]).mean(2) < 20)
            pa = np.argwhere((a[..., 3] > 0) & ~quieto)
            pa = pa[pa[:, 0] >= y0]
            for s in range(largo):
                mejor = 0
                for t in (-3, 0, 3):
                    x, y = np.round(-d * s * salto + lado * t).astype(int)
                    q = pa + (y, x)
                    ok = ((q >= 0) & (q < CELDA)).all(1)
                    p, q = pa[ok], q[ok]
                    A, B = a[p[:, 0], p[:, 1]], b[q[:, 0], q[:, 1]]
                    mejor = max(mejor, ((B[:, 3] > 0) & (np.abs(A[:, :3] - B[:, :3]).mean(1) < 28)).sum())
                curva[s] += mejor / max(1, len(pa))
    curva = np.convolve(np.pad(curva, 1, "edge"), [.25, .5, .25], "valid")
    s = int(curva.argmax())
    if s < 4 or s > 20:
        return None
    cerca = np.nonzero(curva > curva[s] * .96)[0]
    return float(cerca.mean())


def zancadas(hoja, tamano, patas=2):
    """Los metros por vuelta de las 8 filas. La primera columna es quieto."""
    n = hoja.shape[1] // CELDA
    medidas = [retroceso([hoja[f * CELDA:(f + 1) * CELDA, c * CELDA:(c + 1) * CELDA] for c in range(1, n)], f, .16 if patas == 2 else .22) for f in range(5)]
    metros = [None if p is None else p * (n - 1) * tamano / POR_METRO[f] for f, p in enumerate(medidas)]
    for f in (0, 4):   # de frente y de espalda se confunde fácil: si da mucho más que la diagonal, vale la diagonal
        if metros[f] and metros[VECINA[f]] and metros[f] > 1.5 * metros[VECINA[f]]:
            metros[f] = None
    todas = [m or metros[VECINA[f]] for f, m in enumerate(metros)]
    return [round(m, 2) for m in todas + todas[3:0:-1]], [FILAS[f] for f, m in enumerate(metros) if m is None]


def corriendo(carpeta, tamano):
    """Metros por vuelta al correr. En la hoja el pie da saltos demasiado grandes: se lo sigue en el video, cuadro por cuadro.
    De frente y de espalda no se distingue, y la zancada es la misma para todos lados: vale la mediana de las otras tres vistas."""
    import json

    import hoja
    informe = json.loads((Path(carpeta) / "informe.json").read_text(encoding="utf-8"))["direcciones"]
    metros = {}
    for v in ("SE", "E", "NE"):
        if v not in informe or not informe[v]["medidas"].get("largo"):
            continue
        m, d = informe[v]["medidas"], AVANCE[FILAS.index(v)]
        cuadros = hoja.leer_video(hoja.elegido(Path(carpeta) / "intermedios", v))
        filas = np.nonzero((np.asarray(cuadros[0].getchannel("A")) > 127).any(1))[0]
        alto, lugares = np.ptp(filas), []
        for c in cuadros[m["inicio"]:m["inicio"] + m["largo"] + 1]:
            a = np.asarray(c.getchannel("A")) > 127
            y1 = np.nonzero(a.any(1))[0].max()
            lugares.append((np.nonzero(a[y1 - int(alto * .04):y1 + 1])[1].mean(), y1))
        atras = -np.diff(np.array(lugares) @ d)
        pisa = atras[(atras > 0) & (atras < alto * .25)]   # lo demás es el cambio de pie
        pisa = pisa[pisa > pisa.max() / 2]   # con todo el peso encima: al apoyar y al despegar va más despacio
        metros[v] = float(np.median(pisa)) * m.get("escala", 1) / 3 * m["largo"] * tamano / POR_METRO[FILAS.index(v)]
    print("corriendo", {v: round(x, 2) for v, x in metros.items()})
    return round(float(np.median(list(metros.values()))), 2)


def anotar(ficha, video=None):
    """Mide la hoja de una ficha WalkSheet del juego y le escribe el resultado. Con `video`, la carpeta de una corrida de correr."""
    ficha = Path(ficha)
    t = ficha.read_text(encoding="utf-8")
    tamano = float((re.search(r"^size = (.+)$", t, re.M) or [0, .34])[1])
    if video:
        v, sin_medir = [corriendo(video, tamano)], []
    else:
        dibujo = ficha.parent / re.search(r'Texture2D" path="[^"]*/([^"/]+)"', t)[1]
        v, sin_medir = zancadas(np.asarray(Image.open(dibujo).convert("RGBA")), tamano, 4 if "falls_on_back = true" in t else 2)
    linea = f"strides = PackedFloat32Array({', '.join(map(str, v))})"
    ficha.write_text(re.sub(r"^strides? = .*$", linea, t, flags=re.M), encoding="utf-8", newline="\n")
    print(ficha.stem, [float(x) for x in v], "sin medir:", sin_medir)


if __name__ == "__main__":
    import sys
    for f in sys.argv[1:]:
        anotar(f)
