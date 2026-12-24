"""Borra de un video algo que el modelo inventó, como una piedra en el piso o una enredadera. Solo toca los píxeles de ese color en
esa zona, así no se lleva una bota ni la punta de la herramienta. Mejor es no nombrar en el pedido lo que se golpea: lo dibuja.

    sacar_ajeno.py <video.webp> <x0,y0,x1,y1> <gris|verde>
"""
import sys

import numpy as np
from PIL import Image


def main():
    ruta, zona = sys.argv[1], [int(v) for v in sys.argv[2].split(",")]
    video = Image.open(ruta)
    cuadros = []
    for i in range(video.n_frames):
        video.seek(i)
        a = np.asarray(video.convert("RGBA")).copy()
        z = a[zona[1]:zona[3], zona[0]:zona[2]]
        rojo, verde, azul = (z[..., k].astype(int) for k in range(3))
        es = np.ptp(z[..., :3].astype(int), axis=-1) <= 60 if sys.argv[3] == "gris" else (verde > rojo + 12) & (verde > azul + 12)
        z[es] = 0
        cuadros.append(Image.fromarray(a))
    cuadros[0].save(ruta, save_all=True, append_images=cuadros[1:], duration=42, lossless=True, exact=True)


if __name__ == "__main__":
    main()
