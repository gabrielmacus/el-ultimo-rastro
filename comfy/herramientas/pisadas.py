"""En qué pasos de una hoja del juego se apoya un pie, para que suene ahí: lo escribe en `footfalls` de la ficha.

    pisadas.py <ficha _sheet.tres> ...

Se mira de costado, que es donde se separan las piernas. Caminando, el pie se apoya cuando están más abiertas; corriendo, cuando el
cuerpo vuelve a tocar el piso. En cuatro patas se mira por separado adelante y atrás.
Quien arrastra un pie (`drags_a_foot`) pisa solo con el otro, el izquierdo, que es el que va adelante en el primer paso.
"""
import re
import sys
from pathlib import Path

import numpy as np
from PIL import Image

CELDA, COSTADO = 256, 2


def abiertas(mitad):
    """Ancho entre los pies."""
    ys, xs = np.nonzero(mitad)
    pies = xs[ys > ys.max() - np.ptp(ys) * .15]
    return np.ptp(pies)


def pisadas(hoja, corre, patas):
    pasos = [hoja[COSTADO * CELDA:(COSTADO + 1) * CELDA, c * CELDA:(c + 1) * CELDA, 3] > 127 for c in range(1, hoja.shape[1] // CELDA)]
    n, todas = len(pasos), set()
    xs = np.nonzero(np.any(pasos, axis=0))[1]
    medio = int((xs.min() + xs.max()) / 2)
    for parte in ([slice(None)] if patas == 2 else [slice(0, medio), slice(medio, None)]):
        mitades = [p[:, parte] for p in pasos]
        if corre:
            bajo = np.array([np.nonzero(m)[0].max() for m in mitades], float)
            sube = bajo - np.roll(bajo, 1)   # cuánto bajó desde el paso anterior
            vueltas = 2 if patas == 2 else 1   # al galope, las dos de adelante caen casi juntas, y las dos de atrás también
        else:
            sube, vueltas = np.array([abiertas(m) for m in mitades], float), 2
        largo = n // vueltas
        k = int(sube.reshape(vueltas, largo).sum(0).argmax())
        todas |= {k + i * largo + 1 for i in range(vueltas)}
        print("  ", np.round(sube).astype(int))
    return sorted(todas)


if __name__ == "__main__":
    for f in map(Path, sys.argv[1:]):
        t = f.read_text(encoding="utf-8")
        dibujo = f.parent / re.search(r'Texture2D" path="[^"]*/([^"/]+)"', t)[1]
        v = pisadas(np.asarray(Image.open(dibujo).convert("RGBA")), "_run_" in f.name, 4 if "falls_on_back = true" in t else 2)
        v = v[:1] if "drags_a_foot = true" in t else v
        linea = f"footfalls = PackedInt32Array({', '.join(map(str, v))})\n"
        t = re.sub(r"^footfalls = .*\n", "", t, flags=re.M)
        f.write_text(re.sub(r"^(strides = .*\n)", lambda m: m[1] + linea, t, flags=re.M), encoding="utf-8", newline="\n")
        print(f.stem, v)
