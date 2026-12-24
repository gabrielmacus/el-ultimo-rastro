"""Une pedazos de videos filmados entre poses clave en uno solo, para pasarlo después por accion_al_juego.py.

    empalmar.py <salida.webp> <video:desde-hasta> [<video:desde-hasta> …]

El primer cuadro de cada pedazo es la misma pose que el último del anterior: se busca el corrimiento en que las dos siluetas
coinciden, así el cuerpo no salta. Avisa si no se parecen. Con hasta menor que desde, el pedazo va al revés.
Si el video agrandó o achicó el cuerpo, `video:desde-hasta@.83` lo lleva a la medida de los demás, sin moverlo del piso.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

import hoja

ANCHO = 1900
IGUALES = .75   # cuánto tienen que coincidir


def silueta(c):
    return np.asarray(c.getchannel("A")) > 127


def coincidir(a, b):
    """Cuánto correr b para que quede sobre a, y qué parte coincide."""
    fa, fb = np.fft.rfft2(a.astype(np.float32)), np.fft.rfft2(b.astype(np.float32))
    r = np.fft.irfft2(fa * np.conj(fb), a.shape)
    dy, dx = np.unravel_index(r.argmax(), r.shape)
    juntos = r.max()
    dy, dx = (int(d) - (n if d > n / 2 else 0) for d, n in zip((dy, dx), a.shape))
    return dx, dy, float(juntos / (a.sum() + b.sum() - juntos))


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    van, x, y = [], 0, 0
    for pedazo in sys.argv[2:]:
        ruta, tramo = pedazo.rsplit(":", 1)
        tramo, _, medida = tramo.partition("@")
        de, a = (int(v) for v in tramo.split("-"))
        cs = hoja.leer_video(ruta)
        cs = [cs[i].convert("RGBA") for i in (range(de, a + 1) if a >= de else range(de, a - 1, -1))]
        if medida:
            m, piso = float(medida), cs[-1].getbbox()[3]
            cs = [c.transform(c.size, Image.AFFINE, (1 / m, 0, 0, 0, 1 / m, piso - piso / m), Image.BICUBIC) for c in cs]
        grandes = []
        for c in cs:
            g = Image.new("RGBA", (ANCHO, c.height))
            g.paste(c, (200, 0))
            grandes.append(g)
        if van:
            dx, dy, igual = coincidir(silueta(van[-1]), silueta(grandes[0]))
            print(f"{Path(ruta).stem} {tramo}: corrido {dx},{dy}, coincide {igual:.0%}", "" if igual >= IGUALES else "  <-- NO COINCIDE")
            for i, g in enumerate(grandes):
                # lo que cambia de alto en el corte se deshace de a poco
                o = Image.new("RGBA", g.size)
                o.paste(g, (dx, round(dy * max(0, 1 - i / 6))))
                grandes[i] = o
            grandes = grandes[1:]
        van += grandes
    caja = [f(c.getbbox()[k] for c in van) for k, f in enumerate((min, min, max, max))]
    corte = (max(caja[0] - 40, 0), 0, min(caja[2] + 40, ANCHO), van[0].height)
    van = [c.crop(corte) for c in van]
    van[0].save(sys.argv[1], save_all=True, append_images=van[1:], duration=42, lossless=True, quality=0, method=0)
    print(f"{sys.argv[1]}: {len(van)} cuadros de {van[0].size}")


if __name__ == "__main__":
    main()
