"""El dibujo de la raíz que guía: un tramo de raíces trenzadas que se repite sin costura, y la raicita del costado. No usa la placa."""
from pathlib import Path

import numpy as np
from PIL import Image

SALE = Path(__file__).resolve().parents[2] / "modules" / "journey" / "view"
LARGO, ANCHO = 256, 48
TONOS = np.array([(26, 34, 20), (52, 72, 34), (78, 106, 46), (112, 146, 62)])   # contorno, sombra, medio, luz


def tramo():
    a = np.zeros((ANCHO, LARGO, 4), np.uint8)
    x = np.arange(LARGO) * 2 * np.pi / LARGO
    hebras = [(1, 0, 11, 6.5), (2, 2.1, 9, 5), (1, 3.6, 12, 5.5), (3, 1.2, 6, 3.5)]   # vueltas, fase, cuánto se aparta, grosor
    # cada una pasa por arriba y por abajo de las otras
    for paso in range(LARGO):
        for v, f, lejos, grosor in sorted(hebras, key=lambda h: np.cos(h[0] * x[paso] + h[1])):
            medio = ANCHO / 2 + lejos * np.sin(v * x[paso] + f)
            g = grosor + 1.1 * np.sin(5 * x[paso] + f)
            for y in range(ANCHO):
                d = (y + .5 - medio) / g
                if abs(d) < 1.35:
                    veta = np.sin(9 * x[paso] + y * .9 + f) > .75
                    tono = 0 if abs(d) > 1 else 1 if d > .35 or veta else 3 if d < -.45 else 2
                    a[y, paso] = (*TONOS[tono], 255)
    return Image.fromarray(a)


if __name__ == "__main__":
    tramo().save(SALE / "guide_root.png")
    # la del costado: la raíz fina del sotobosque, con los tonos de esta
    r = np.asarray(Image.open(SALE.parents[1] / "world" / "view" / "undergrowth" / "low_roots.png").convert("RGBA")).copy()
    luz = r[..., :3].mean(-1)
    r[..., :3] = TONOS[np.digitize(luz, np.percentile(luz[r[..., 3] > 0], (30, 60, 88)))]
    Image.fromarray(r).save(SALE / "guide_branch.png")
