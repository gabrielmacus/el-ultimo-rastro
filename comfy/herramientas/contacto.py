"""Dónde pega y hasta dónde llega el cuerpo en cada cuadro de una acción, medido en el dibujo. Con eso el juego calcula a qué
distancia queda quien ataca, para que la garra o el arma caiga encima del otro. Lo corre solo accion_al_juego.py.

    contacto.py <ficha _action.tres> [...]

El cuadro del golpe es `hit` de la ficha: el primero en que la garra o el arma ya está casi donde termina.
"""
import re
import sys
from pathlib import Path

import numpy as np
from PIL import Image

RENGLON = 12   # píxeles de alto de cada medida: igual que ActionSheet.LEVEL
NADA = -999    # a esa altura no hay cuerpo
PUNTA = 30     # píxeles: en qué parte del final se busca lo que pega: donde es más grueso
FINO = 22      # píxeles: más fino que esto es un arma o la cola, no el cuerpo


def medir(ficha):
    ficha = Path(ficha)
    t = ficha.read_text(encoding="utf-8")
    dato = lambda k: re.search(rf"^{k} = (.+)$", t, re.M).group(1)
    x0, piso = (int(float(v)) for v in re.findall(r"[\d.]+", dato("foot")[7:]))
    columnas, filas, golpe = int(dato("columns")), int(dato("rows")), int(dato("hit"))
    cuadros = len(re.findall(r"\d", dato("phases").split("(")[1]))
    hoja = np.asarray(Image.open(ficha.with_name(ficha.name.replace("_action.tres", ".png"))).convert("RGBA"))[..., 3] > 60
    alto, ancho = hoja.shape[0] // filas, hoja.shape[1] // columnas
    cuadro = lambda k: hoja[k // columnas * alto:(k // columnas + 1) * alto, k % columnas * ancho:(k % columnas + 1) * ancho]
    def cuerpo(k):
        """El cuadro sin lo fino: donde de arriba a abajo hay menos que FINO seguido."""
        c, corre = cuadro(k), np.zeros((alto, ancho), int)
        for y in range(alto):
            corre[y] = (corre[y - 1] + 1) * c[y] if y else c[y]
        for y in range(alto - 2, -1, -1):
            corre[y] = np.where(c[y] & c[y + 1], corre[y + 1], corre[y])
        return corre >= FINO
    niveles = -(-piso // RENGLON)
    frentes = []
    for k in range(cuadros):
        entero = cuerpo(k)
        for n in range(niveles):
            xs = np.nonzero(entero[max(piso - (n + 1) * RENGLON, 0):piso - n * RENGLON].any(0))[0]
            frentes.append(int(xs.max()) - x0 if len(xs) else NADA)
    nuevos = {"levels": niveles, "fronts": f"PackedInt32Array({', '.join(map(str, frentes))})"}
    if golpe >= 0:
        xs = np.nonzero(cuadro(golpe).any(0))[0]
        punta = max(range(xs.max() - PUNTA, xs.max() + 1), key=lambda x: (cuadro(golpe)[:, x].sum(), x))
        ys = np.nonzero(cuadro(golpe)[:, punta])[0]
        nuevos |= {"reach": float(punta - x0), "strikes_from": float(piso - ys.max()), "strikes_to": float(piso - ys.min())}
    for k, v in nuevos.items():
        t = re.sub(rf"^{k} = .+$", f"{k} = {v}", t, flags=re.M) if re.search(rf"^{k} = ", t, re.M) else t.rstrip("\n") + f"\n{k} = {v}\n"
    ficha.write_text(t, encoding="utf-8", newline="\n")
    print(ficha.name, {k: v for k, v in nuevos.items() if k != "fronts"})


if __name__ == "__main__":
    for ficha in sys.argv[1:]:
        medir(ficha)
