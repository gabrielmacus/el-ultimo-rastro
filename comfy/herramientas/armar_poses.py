"""Arma un gesto corto con poses fijas, sin filmar: las pone una detrás de otra, con los pies en el mismo lugar y el cuerpo del
mismo tamaño. Después pasa al juego con accion_al_juego.py, igual que un video.

    armar_poses.py <salida.webp> <pose.png:cuadros[@medida][+corrido]> [...]

La primera pose es la de parado: las demás se apoyan en su piso y se corren hasta que las botas coinciden. Con @1.1 se agranda
una pose que salió más chica que las otras, y con +60 se la corre: por si lo que tiene en la mano toca el piso más adelante que el pie.
"""
import sys

import numpy as np
from PIL import Image

LADO, PISO = 1024, 940


def main():
    cuadros, pie = [], None
    for pedazo in sys.argv[2:]:
        ruta, veces = pedazo.rsplit(":", 1)
        veces, _, corrido = veces.partition("+")
        veces, _, medida = veces.partition("@")
        im = Image.open(ruta).convert("RGBA")
        im = im.crop(im.getchannel("A").getbbox())
        m = float(medida or 1)
        im = im.resize((round(im.width * m), round(im.height * m)), Image.LANCZOS)
        a = np.asarray(im.getchannel("A")) > 127
        # el pie de adelante no se mueve: es el que queda más hacia donde mira
        planta = np.nonzero(a[-max(8, im.height // 20):].any(0))[0]
        adelante = int(planta.max())
        pie = LADO // 2 + adelante - im.width // 2 if pie is None else pie
        c = Image.new("RGBA", (LADO, LADO), (255, 0, 255, 0))
        c.paste(im, (pie - adelante + int(corrido or 0), PISO - im.height))
        cuadros += [c] * int(veces)
    # dos cuadros iguales seguidos se funden al guardar: un punto casi invisible en la esquina los distingue
    for i, c in enumerate(cuadros):
        cuadros[i] = c.copy()
        cuadros[i].putpixel((i, 0), (0, 0, 0, 1))
    cuadros[0].save(sys.argv[1], save_all=True, append_images=cuadros[1:], duration=42, lossless=True, exact=True)
    print(f"{sys.argv[1]}: {len(cuadros)} cuadros")


if __name__ == "__main__":
    main()
