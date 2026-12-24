"""Lleva cada cuadro de una hoja de caminar o correr a los colores de su dibujo quieto: el video los corre a rosado o a verde.

    tono.py <ficha _sheet.tres> [...] [--patas-traseras]

--patas-traseras: además, de espaldas, lo blanco de las patas pasa al color del pelo, para que no quede una franja que salta de
una pata a la otra. Solo cambia colores: la silueta, el tranco y el tamaño quedan iguales. Después, correr `tamano.py`.
"""
import re
import sys
from pathlib import Path

import numpy as np
from PIL import Image

import paleta

CELDA, DE_FRENTE, DE_ESPALDAS = 256, (0, 1, 2), (3, 4, 5)
CUANTOS = 110
RAIZ = Path(__file__).resolve().parents[2]


def celda(h, r, c):
    return h[r * CELDA:(r + 1) * CELDA, c * CELDA:(c + 1) * CELDA]


def arreglar(hoja, buena, patas, un_pelaje):
    """`buena`: la hoja de caminar, de donde salen los colores. Si es todo de un pelaje se corrige el tono entero; si va vestido, solo
    los colores que no tiene, como un verde en la suela."""
    a = np.array(hoja)
    muestra = [Image.fromarray(celda(buena, r, k)) for r in DE_FRENTE for k in (range(0, 11, 2) if un_pelaje else range(11))]
    todo = np.concatenate([np.asarray(m)[np.asarray(m)[..., 3] > 200][:, :3] for m in muestra])
    cajas, n = np.unique(todo // 8, axis=0, return_inverse=True)
    cuenta = np.bincount(n.ravel())
    colores = np.stack([np.bincount(n.ravel(), todo[:, k]) / cuenta for k in range(3)], 1)[np.argsort(-cuenta)[:CUANTOS]].round().astype(np.uint8)
    L = paleta.lab(colores)
    pelo = ~((L[:, 0] > 150 * paleta.LUZ) & (np.hypot(L[:, 1] - 128, L[:, 2] - 128) < 26))   # sin los blancos
    meta = paleta.lab(todo)
    niveles = np.linspace(0, 255 * paleta.LUZ, 9)
    def curva(x):   # el tono medio en cada nivel de luz
        k = np.digitize(x[:, 0], niveles)
        return np.array([np.median(x[k == i, 1:], 0) if (k == i).sum() > 25 else [np.nan] * 2 for i in range(1, 10)])
    ideal = curva(meta)
    for r in range(a.shape[0] // CELDA):
        for c in range(a.shape[1] // CELDA):
            z = celda(a, r, c)
            m = z[..., 3] > 0
            if not m.any():
                continue
            x = paleta.lab(z[m][:, :3])
            if un_pelaje:
                x[:, 1:] += np.nan_to_num(ideal - curva(x))[np.clip(np.digitize(x[:, 0], niveles) - 1, 0, 8)]
            lejos, cual = paleta.cKDTree(L).query(x)
            van = colores[cual]
            if not un_pelaje:
                verde = (x[:, 1] < 126) & (x[:, 2] > 132)
                pocos = L[:, 1] >= 128   # a un color cálido
                van = np.where(verde[:, None], colores[pocos][paleta.cKDTree(L[pocos]).query(x)[1]], z[m][:, :3])
            if patas and r in DE_ESPALDAS:
                ys = np.nonzero(m)[0]
                abajo = ys > ys.min() + (ys.max() - ys.min()) * .42
                van[abajo] = colores[pelo][paleta.cKDTree(L[pelo]).query(x[abajo] * (.86, 1, 1))[1]]
            z[m, :3] = van
    return Image.fromarray(a)


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    patas = "--patas-traseras" in sys.argv
    for ficha in (f for f in sys.argv[1:] if not f.startswith("--")):
        f = Path(ficha)
        png = f.with_name(f.name.replace("_sheet.tres", ".png"))
        quieta = png.with_name(png.name.replace("_run", ""))
        arreglar(Image.open(png).convert("RGBA"), np.array(Image.open(quieta).convert("RGBA")), patas, "is_long = true" in f.with_name(quieta.stem + "_sheet.tres").read_text(encoding="utf-8")).save(png, optimize=True)
        print(png.name, "listo")
