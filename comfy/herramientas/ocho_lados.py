"""Arma la hoja de caminar del juego (quieto y 10 pasos por fila, 8 direcciones) con lo que filmó hoja.py.

    ocho_lados.py <salida.png> <vista quieto con {v}> <carpeta S SE E NE N> [<carpeta SE E NE filmada con --zurdo>]

Sin la segunda carpeta, los lados de la izquierda son los de la derecha espejados: solo si es igual de los dos lados. Todas las
filas quedan del mismo alto que la de frente. El quieto es el dibujo aprobado, al alto de sus pasos. Después van zancada.py,
pisadas.py y tamano.py.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

import objetos
import tamano

FILAS = "S SE E NE N NW W SW".split()
PAR = {"NW": "NE", "W": "E", "SW": "SE"}
PISO = (128, 228)


def alto(celda):
    return tamano.medir(celda, False)[0]


def espejo(foto):
    return foto.transpose(Image.FLIP_LEFT_RIGHT)


def pasos(carpeta, orden, v):
    hoja = Image.open(Path(carpeta) / "hoja.png").convert("RGBA")
    k = orden.index(v)
    return [hoja.crop((c * 256, k * 256, c * 256 + 256, k * 256 + 256)) for c in range(10)]


def quieto(vista, cs):
    """El dibujo aprobado, tan alto como cuando camina y con los pies en el medio."""
    meta = np.median([alto(c) for c in cs])
    vista = vista.crop(vista.getbbox())
    im = objetos.achicar(vista, alto=meta * objetos.ESCALA)
    for _ in range(3):   # se mide el cuerpo, no el cuadro: lo que sobresale no cuenta
        q = Image.new("RGBA", (256, 256))
        q.paste(im, (0, 0))
        k = meta / alto(q)
        if abs(k - 1) < .008:
            break
        im = objetos.achicar(vista, alto=im.height * k * objetos.ESCALA)
    a = np.asarray(im)[..., 3] > 0
    pie = np.nonzero(a[int(a.shape[0] * .9):].any(0))[0]
    piso = int(np.median([np.nonzero(np.asarray(c)[..., 3].max(1))[0].max() for c in cs]))
    q = Image.new("RGBA", (256, 256))
    q.paste(im, (round(PISO[0] - (pie.min() + pie.max()) / 2), piso + 1 - im.height))
    return q


if __name__ == "__main__":
    salida, vista, derecha, *zurda = sys.argv[1:]
    hoja, meta = Image.new("RGBA", (11 * 256, 8 * 256)), None
    for r, v in enumerate(FILAS):
        if v not in PAR:
            cs = pasos(derecha, "S SE E NE N".split(), v)
        elif zurda:
            cs = [espejo(c) for c in pasos(zurda[0], "SE E NE".split(), PAR[v])]
        else:
            cs = [espejo(c) for c in pasos(derecha, "S SE E NE N".split(), PAR[v])]
        h = np.median([alto(c) for c in cs])
        meta = meta or h
        if abs(meta / h - 1) > .012:
            cs = [tamano.escalar(c, meta / h, PISO) for c in cs]
        ruta = Path(vista.format(v=v))
        foto = Image.open(ruta if ruta.exists() else vista.format(v=PAR[v])).convert("RGBA")
        cs = [quieto(foto if ruta.exists() else espejo(foto), cs)] + cs
        for c, x in enumerate(cs):
            hoja.paste(x, (c * 256, r * 256))
        print(v, "escala", round(meta / h, 3), flush=True)
    hoja.save(salida, optimize=True)
