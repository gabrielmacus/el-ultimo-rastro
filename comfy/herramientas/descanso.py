"""La hoja de alguien durmiendo y levantándose: una fila, una pose por cuadro (`RestSheet`), al tamaño con que camina.

    descanso.py <salida.png> <celda ancho x alto> <pose.png>:<alto> ...      el alto, en píxeles de la hoja

Todas se apoyan en el mismo lugar: abajo, al medio de lo que toca el piso.
"""
import sys

import numpy as np
from PIL import Image

import objetos

ABAJO = 10   # margen hasta el borde de la celda

if __name__ == "__main__":
    salida, celda, *poses = sys.argv[1:]
    ancho, alto = map(int, celda.split("x"))
    hoja = Image.new("RGBA", (ancho * len(poses), alto))
    for i, p in enumerate(poses):
        ruta, mide = p.rsplit(":", 1)
        foto = Image.open(ruta).convert("RGBA")
        im = objetos.achicar(foto.crop(foto.getbbox()), alto=int(mide) * objetos.ESCALA)
        toca = np.nonzero((np.asarray(im)[..., 3] > 0).any(0))[0]
        x, y = ancho // 2 - (toca.min() + toca.max()) // 2, alto - ABAJO - im.height
        assert x >= 0 and y >= 0 and x + im.width <= ancho, f"{ruta} no entra: {im.size}"
        hoja.paste(im, (i * ancho + x, y))
        print(ruta, im.size)
    hoja.save(salida, optimize=True)
    print(salida, hoja.size, "pie", (ancho // 2, alto - ABAJO))
