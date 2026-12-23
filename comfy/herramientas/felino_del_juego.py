"""Pasa un animal de cuatro patas al juego: junta los dibujos quietos con la hoja caminando, y copia la de correr.

    felino_del_juego.py <carpeta de vistas> <caminar/hoja.png> <correr/hoja.png> <destino sin extensión> [--sin-blanco] [--color 1.8]

--sin-blanco: al que no tiene pelo blanco, los blancos y grises de más en las patas, de espalda, se le pasan a crema.
--color: cuánto se le refuerza el tono, al que con la luz del mapa se ve gris.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

import cuatro_patas
import tramo

CELDA, CREMA, ESPALDA = 256, np.array([214, 172, 122]), 4


def sin_blanco(hoja):
    a = np.array(hoja)
    f = a[ESPALDA * CELDA:(ESPALDA + 1) * CELDA]
    rgb = f[..., :3].astype(float)
    claro, oscuro = rgb.max(2), rgb.min(2)
    gris = (f[..., 3] > 0) & (claro > 105) & (claro - oscuro < .32 * claro)
    f[gris, :3] = (CREMA * np.clip(claro[gris] / 235, .55, 1)[:, None]).astype(np.uint8)
    return Image.fromarray(a)


def del_mismo_color(quieto, pasos):
    """Los dibujos quietos salen con otro tono que los filmados: se los lleva al de la caminata, para que no cambie al frenar."""
    a, b = np.array(quieto).astype(float), np.array(pasos).astype(float)
    ropa, otra = a[..., 3] > 0, b[..., 3] > 0
    for c in range(3):
        x, y = a[ropa, c], b[otra, c]
        a[ropa, c] = np.clip((x - x.mean()) * y.std() / max(x.std(), 1) + y.mean(), 0, 255)
    return Image.fromarray(a.astype(np.uint8))


def con_color(hoja, cuanto):
    a = np.array(hoja).astype(float)
    gris = a[..., :3] @ np.array([.3, .59, .11])
    a[..., :3] = np.clip(gris[..., None] + (a[..., :3] - gris[..., None]) * cuanto, 0, 255)
    return Image.fromarray(a.astype(np.uint8))


def main():
    vistas, camina, corre, destino = Path(sys.argv[1]), Image.open(sys.argv[2]).convert("RGBA"), Image.open(sys.argv[3]).convert("RGBA"), sys.argv[4]
    tramo.sin_magenta = lambda c: c   # los dibujos ya vienen recortados
    cuatro_patas.ESCALA = 1 / 4       # y miden 1024
    quietos = {v: cuatro_patas.a_celdas([Image.open(vistas / f"vista-{v}.png").convert("RGBA")], [0], v)[0][0] for v in ("S", "SE", "E", "NE", "N")}
    for v, o in (("NW", "NE"), ("W", "E"), ("SW", "SE")):
        quietos[v] = quietos[o].transpose(Image.FLIP_LEFT_RIGHT)
    hoja = Image.new("RGBA", (CELDA + camina.width, CELDA * 8))
    for i, v in enumerate(("S", "SE", "E", "NE", "N", "NW", "W", "SW")):
        hoja.paste(del_mismo_color(quietos[v], camina.crop((0, i * CELDA, camina.width, (i + 1) * CELDA))), (0, i * CELDA))
    hoja.paste(camina, (CELDA, 0))
    # La de correr lleva la misma primera columna, achicada como se la filmó
    n = round(CELDA * cuatro_patas.AL_CORRER)
    x, y = round(CELDA / 2 * (1 - cuatro_patas.AL_CORRER)), round(cuatro_patas.PISO_CENTRO * (1 - cuatro_patas.AL_CORRER))
    lista_run = Image.new("RGBA", (CELDA + corre.width, CELDA * 8))
    lista_run.paste(corre, (CELDA, 0))
    for i in range(8):
        lista_run.paste(hoja.crop((0, i * CELDA, CELDA, (i + 1) * CELDA)).resize((n, n), Image.NEAREST), (x, i * CELDA + y))
    if "--sin-blanco" in sys.argv:
        hoja, lista_run = sin_blanco(hoja), sin_blanco(lista_run)
    if "--color" in sys.argv:
        cuanto = float(sys.argv[sys.argv.index("--color") + 1])
        hoja, lista_run = con_color(hoja, cuanto), con_color(lista_run, cuanto)
    hoja.save(destino + ".png", optimize=True)
    lista_run.save(destino + "_run.png", optimize=True)
    print(hoja.size, lista_run.size)
    ficha = Path(destino + "_sheet.tres")
    if ficha.exists():
        import tamano
        tamano.corregir(ficha, trancos=False)
        print("Medí de nuevo el tranco con zancada.py, y pasá tamano.py")


main()
