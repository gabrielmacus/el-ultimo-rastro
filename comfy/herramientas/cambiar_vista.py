"""Cambia una sola dirección de un animal que ya está en el juego, con el color de las otras, y vuelve a emparejar tamaños.

    cambiar_vista.py <ficha _sheet.tres> <vista: S, SE, E, NE o N> <dibujo quieto> <caminar/hoja.png> <correr/hoja.png> [--sin-blanco]

Las hojas son de una sola fila. Las direcciones que salen espejadas cambian igual. Después, zancada.py.
--sin-blanco: corriendo, las patas que el video dejó blancas pasan al tono claro de su pelaje.
"""
import sys

import numpy as np
from PIL import Image

import cuatro_patas
import tamano
import tramo

CELDA = 256


def ajuste(tira, modelo):
    """Cuánto cambiar cada canal para tener el promedio y el contraste de una dirección que ya estaba."""
    a, b = (np.array(k).astype(float) for k in (tira, modelo))
    x, y = a[a[..., 3] > 0][:, :3], b[b[..., 3] > 0][:, :3]
    k = y.std(0) / np.maximum(x.std(0), 1)
    return k, y.mean(0) - x.mean(0) * k


def con_ajuste(tira, k, mas):
    a = np.array(tira).astype(float)
    ropa = a[..., 3] > 0
    a[ropa, :3] = np.clip(a[ropa, :3] * k + mas, 0, 255)
    return Image.fromarray(a.astype(np.uint8))


def sin_blanco(tira):
    a = np.array(tira).astype(float)
    rgb = a[..., :3]
    claro, oscuro = rgb.max(2), rgb.min(2)
    ropa = a[..., 3] > 0
    pelo = np.median(rgb[ropa & (claro > 130) & (claro - oscuro > .6 * claro)], 0)   # el color más común de lo no blanco
    tono = pelo / pelo.max() * .8 + .2
    palido = ropa & (claro > 95) & (claro - oscuro < .5 * claro)
    a[palido, :3] = (tono * np.clip(claro[palido], 0, 225)[:, None])
    return Image.fromarray(a.astype(np.uint8))


def main():
    ficha, vista, quieto, camina, corre = [x for x in sys.argv[1:] if not x.startswith("--")]
    f = tamano.Ficha(ficha)
    r = tamano.Ficha(f.correr)
    fila, vecina = tamano.VISTAS.index(vista), 3 if vista in ("N", "E") else 1
    tramo.sin_magenta = lambda c: c   # ya viene recortado
    cuatro_patas.ESCALA = 1 / 4       # y mide 1024
    parado = cuatro_patas.a_celdas([Image.open(quieto).convert("RGBA")], [0], vista)[0][0]
    for g, pasos, achica in ((f, camina, 1), (r, corre, cuatro_patas.AL_CORRER)):
        tira = Image.new("RGBA", (11 * CELDA, CELDA))
        tira.paste(tamano.escalar(parado, achica, f.pies) if achica != 1 else parado, (0, 0))
        tira.paste(Image.open(pasos).convert("RGBA"), (CELDA, 0))
        if g is f:   # el mismo para correr: ahí se ven más las patas claras, y el promedio engaña
            cambio = ajuste(tira, g.hoja.crop((0, vecina * CELDA, 11 * CELDA, (vecina + 1) * CELDA)))
        tira = con_ajuste(tira, *cambio)
        if g is r and "--sin-blanco" in sys.argv:
            tira = sin_blanco(tira)
        for otra in {fila, (8 - fila) % 8}:
            hoja = tira
            if otra != fila:   # espejada, y medio ciclo después: la izquierda pasa a ser la derecha
                hoja = Image.new("RGBA", tira.size)
                for c in range(11):
                    de = c if c == 0 else (c + 4) % 10 + 1
                    hoja.paste(tira.crop((de * CELDA, 0, (de + 1) * CELDA, CELDA)).transpose(Image.FLIP_LEFT_RIGHT), (c * CELDA, 0))
            g.hoja.paste(hoja, (0, otra * CELDA))
        g.hoja.save(g.imagen, optimize=True)
    tamano.corregir(ficha)


main()
