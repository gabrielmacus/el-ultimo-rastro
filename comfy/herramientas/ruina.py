"""Termina los dibujos de la ruina: lo que va hundido en el piso queda al ras, y lo que tiene dos estados sale del mismo dibujo.
Va después de `objetos.py --lista herramientas/ruina.json --salida ruina` y de `muros.py`. Ver LEEME.md."""
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

from muros import METRO, cara
from objetos import ESCALA, achicar

sys.stdout.reconfigure(encoding="utf-8")
R = Path(__file__).resolve().parents[1] / "ruina"
HOJARASCA = Path(__file__).resolve().parents[2] / "modules/world/view/undergrowth/leaf_litter.png"
# la boca de cada pozo en su dibujo, en partes del ancho: centro, medio ancho y medio alto; y cuántos píxeles del juego mide de ancho
POZOS = {"spike_pit": ((.508, .300), .375, .202, 82), "hollow_pit": ((.490, .277), .409, .224, 82)}
LOSAS = {"slab_whole": (.05, 74), "slab_broken": (.055, 78)}   # qué parte del ancho es el canto, y el ancho


def abrir(nombre):
    foto = Image.open(R / "grandes" / f"{nombre}.png").convert("RGBA")
    return foto.crop(foto.getchannel("A").getbbox())


def de_a_pocos(foto, n=64):
    alfa = foto.getchannel("A").point(lambda v: 255 if v > 127 else 0)
    sale = foto.convert("RGB").quantize(n, Image.MEDIANCUT, kmeans=2, dither=Image.NONE).convert("RGBA")
    sale.putalpha(alfa)
    limpia = Image.new("RGBA", sale.size)
    limpia.paste(sale, mask=alfa)
    return limpia.crop(limpia.getbbox())


def pozo(nombre):
    """Solo la boca y un poco de tierra revuelta, que se deshace hacia afuera: sin canto no parece apoyado encima."""
    (cx, cy), rx, ry, ancho = POZOS[nombre]
    foto = abrir(nombre)
    w = foto.width
    f = ancho / ESCALA / (2 * rx * w)
    fy = f * rx / ry * .5   # la boca, el doble de ancha que de alta
    foto = foto.resize((round(w * f), round(foto.height * fy)), Image.BOX)
    a = np.asarray(foto).copy()
    y, x = np.mgrid[:a.shape[0], :a.shape[1]]
    lejos = np.hypot((x - cx * w * f) / (rx * w * f), (y - cy * w * fy) / (ry * w * fy))
    azar = np.random.default_rng(4)
    c = 3
    bulto = ndimage.zoom(ndimage.gaussian_filter(azar.random((a.shape[0] // c + 2, a.shape[1] // c + 2)), 3), c, order=0)[:a.shape[0], :a.shape[1]]
    grano = np.kron(azar.random((a.shape[0] // c + 1, a.shape[1] // c + 1)), np.ones((c, c)))[:a.shape[0], :a.shape[1]]
    borde = 1.13 + (bulto - bulto.mean()) / bulto.std() * .03 + (grano - .5) * .16
    a[..., 3] = np.where(lejos < borde, a[..., 3], 0)
    de_a_pocos(Image.fromarray(a)).save(R / f"{nombre}.png", optimize=True)


def losa(nombre):
    canto, ancho = LOSAS[nombre]
    foto = abrir(nombre)
    n = round(ancho / ESCALA)
    alto = foto.height - round(canto * foto.width)   # sin el canto
    foto = foto.crop((0, 0, foto.width, alto)).resize((n, n // 2), Image.BOX)
    a = np.asarray(foto).copy()
    y, x = np.mgrid[:n // 2, :n]
    dentro = 1 - np.abs(x - n / 2) / (n / 2) - np.abs(y - n / 4) / (n / 4)
    a[dentro < .02] = 0
    # del color del piso de la ruina, apenas más oscura: hundida, no iluminada
    visto = a[..., 3] > 0
    claro = a[..., :3].astype(float)
    piso = np.asarray(Image.open(R / "ruin_floor.png").convert("RGB"), float).reshape(-1, 3).mean(0) * .9
    boca = claro.mean(-1) > 60
    a[..., :3] = np.where(boca[..., None], (claro * (piso / claro[visto & boca].mean(0)) * 1.0), claro).clip(0, 255).astype(np.uint8)
    junta = (dentro >= .02) & (dentro < .055)
    a[junta] = (38, 32, 25, 255)
    de_a_pocos(Image.fromarray(a)).save(R / f"{nombre}.png", optimize=True)


def losa_floja():
    """Un pedazo del mismo piso, que casi no se distingue: la delatan la junta seguida, una rajadura y que está apenas hundida."""
    n = round(74 / ESCALA)
    piso = Image.open(R / "ruin_floor.png").convert("RGB").resize((512, 256), Image.BOX)
    a = np.dstack([np.asarray(piso.crop((150, 70, 150 + n, 70 + n // 2)), float), np.full((n // 2, n), 255.)])
    y, x = np.mgrid[:n // 2, :n]
    dentro = 1 - np.abs(x - n / 2) / (n / 2) - np.abs(y - n / 4) / (n / 4)
    a[..., :3] *= .93
    arriba = y < n / 4
    a[(dentro < .06) & arriba, :3] *= .62        # el canto de la losa de al lado le hace sombra
    a[(dentro < .045) & ~arriba, :3] *= 1.12     # y abajo le da la luz
    azar = np.random.default_rng(3)
    centro = n * .30, n * .21                    # la rajadura, de lado a lado y con una rama
    for rumbo, largo in ((.12, .47), (-.75, .16), (3.6, .17)):
        px, py = centro
        for _ in range(int(largo * n)):
            rumbo += azar.normal(0, .16)
            rumbo *= .985 if abs(rumbo) < 2 else 1
            px, py = px + np.cos(rumbo), py + np.sin(rumbo) * .6
            i, j = int(py), int(px)
            if 0 <= i < n // 2 - 1 and 0 <= j < n and dentro[i, j] > .05:
                a[i, j, :3] = 40, 35, 28
                a[i + 1, j, :3] = np.minimum(a[i + 1, j, :3] * 1.15, 255)
    a[dentro < .015] = 0
    a[(dentro >= .015) & (dentro < .032)] = 44, 38, 30, 255
    de_a_pocos(Image.fromarray(a.clip(0, 255).astype(np.uint8))).save(R / "slab_cover.png", optimize=True)


def tapa(nombre):
    """Las hojas que tapan un pozo, ralas y del color de la hojarasca del suelo: hay muchas iguales, y estas solo están demasiado juntas."""
    foto = abrir(nombre)
    n = Image.open(R / f"{nombre.removesuffix('_cover')}.png").width
    a = np.asarray(foto.resize((n, n // 2), Image.BOX)).astype(float)
    comun = np.asarray(Image.open(HOJARASCA).convert("RGBA")).astype(float)
    comun = comun[comun[..., 3] > 0][:, :3]
    visto = a[..., 3] > 127
    a[..., :3] = a[..., :3] * (.35 + .65 * comun.mean(0) / a[visto][:, :3].mean(0))
    y, x = np.mgrid[:n // 2, :n]
    lejos = np.hypot((x - n / 2) / (n / 2), (y - n / 4) / (n / 4))
    azar = np.random.default_rng(6)
    hojas = ndimage.gaussian_filter(azar.random(lejos.shape), (1.6, 2.6))     # del tamaño de una hoja
    grupos = ndimage.gaussian_filter(azar.random(lejos.shape), (9, 16))       # y juntas de a manchones
    junto = (hojas - hojas.mean()) / hojas.std() + .9 * (grupos - grupos.mean()) / grupos.std()
    queda = visto & (junto > 3.6 * lejos - 2.1)
    a[..., 3] = queda * 255
    borde = queda & ~ndimage.binary_erosion(queda)
    a[borde, :3] *= .5
    de_a_pocos(Image.fromarray(a.clip(0, 255).astype(np.uint8))).save(R / f"{nombre}.png", optimize=True)


def tramo(a, desde, hasta, ancho, tonos):
    """Un palo redondo: claro del lado de la luz, con veta y contorno. Escribe sobre `a`."""
    y, x = np.mgrid[:a.shape[0], :a.shape[1]]
    d = np.subtract(hasta, desde).astype(float)
    largo = np.hypot(*d)
    d /= largo
    va = (x - desde[0]) * d[0] + (y - desde[1]) * d[1]
    al_lado = -(x - desde[0]) * d[1] + (y - desde[1]) * d[0]
    if d[0] < 0:
        al_lado = -al_lado
    dentro = (va >= 0) & (va <= largo)
    a[dentro & (np.abs(al_lado) <= ancho / 2 + 1)] = (26, 19, 14, 255)
    veta = np.sin(va * .9 + al_lado * 2.1) > .75
    tono = np.clip((al_lado / ancho + .5) * len(tonos), 0, len(tonos) - 1).astype(int)
    adentro = dentro & (np.abs(al_lado) <= ancho / 2) & (va >= 1) & (va <= largo - 1)
    for n, color in enumerate(tonos):
        a[adentro & (tono == n)] = (*color, 255)
    a[adentro & veta & (tono > 0)] = (*(np.array(tonos[-1]) * .85).astype(int), 255)


def palancas():
    """La misma piedra dos veces: solo cambia el brazo, que sale de la ranura. El lugar del signo queda liso."""
    piedra = Image.open(R / "sign_stone.png").convert("RGBA")
    madera = [(158, 113, 68), (128, 86, 50), (98, 63, 37), (72, 46, 28)]
    cuero = [(190, 156, 108), (160, 124, 80), (126, 94, 60), (96, 70, 46)]
    for estado, baja in {"up": -1, "down": 1}.items():
        a = np.zeros((piedra.height, piedra.width + 26, 4), np.uint8)
        a[:, :piedra.width] = np.asarray(piedra)
        eje = np.array([piedra.width - 13, round(piedra.height * .41)])
        rumbo = np.array([.62, .785 * baja])
        a[eje[1] - 9:eje[1] + 10, eje[0] - 3:eje[0] + 3] = (20, 15, 12, 255)   # la ranura
        tramo(a, eje, eje + rumbo * 40, 6, madera)
        tramo(a, eje + rumbo * 27, eje + rumbo * 42, 8, cuero)   # el mango, envuelto
        Image.fromarray(a).save(R / f"sign_lever_{estado}.png", optimize=True)


def piedra_ancha():
    """La misma piedra, sin la ranura de la palanca (la mitad izquierda, espejada) y de 1,2 m: lo que se estira es el medio, que es liso."""
    a = np.asarray(Image.open(R / "sign_stone.png").convert("RGBA"))
    mitad = a[:, :a.shape[1] // 2]
    falta = max(0, round(1.2 * METRO[0] * 2 ** .5) - 2 * mitad.shape[1])
    medio = np.repeat(mitad[:, -1:], falta, 1)
    Image.fromarray(np.concatenate([mitad, medio, mitad[:, ::-1]], 1)).save(R / "sign_stone_wide.png", optimize=True)


def sobre_la_pared(nombre, metros, sombra=True):
    """Algo plano, visto de frente, puesto en las dos caras de la pared."""
    foto = abrir(nombre)
    ancho, alto = round(metros[0] * METRO[0]), round(metros[1] * METRO[1])
    if foto.width / foto.height < ancho / alto / 1.5:   # muy angosto: dos, uno espejado, en lugar de estirarlo
        dos = Image.new("RGBA", (foto.width * 2, foto.height))
        dos.paste(foto, (0, 0))
        dos.paste(foto.transpose(Image.FLIP_LEFT_RIGHT), (foto.width, 0))
        foto = dos
    plano = de_a_pocos(foto.resize((ancho, alto), Image.BOX))
    for lado, derecha in (("left", False), ("right", True)):
        cara(np.asarray(plano), derecha, .78 if sombra else 1).save(R / f"{nombre}_{lado}.png", optimize=True)


def main():
    for n in POZOS:
        pozo(n)
    for n in LOSAS:
        losa(n)
    losa_floja()
    for n in POZOS:
        tapa(f"{n}_cover")
    palancas()
    piedra_ancha()
    sobre_la_pared("wall_roots", (2, 1.4))
    sobre_la_pared("lying_column", (4.4, .5), False)   # acostada a lo largo de un lado de la sala o del otro
    mascara = abrir("stone_mask")
    chica = achicar(mascara, alto=26)
    altar = Image.open(R / "altar.png").convert("RGBA")
    # parada en el medio de la tapa
    con = Image.new("RGBA", (altar.width, altar.height + chica.height))
    con.alpha_composite(altar, (0, chica.height))
    pie = chica.height + round(altar.width * .29)
    con.alpha_composite(chica, ((altar.width - chica.width) // 2, pie - chica.height))
    con.crop(con.getbbox()).save(R / "altar_mask.png", optimize=True)
    chica.save(R / "stone_mask.png", optimize=True)
    carta = Image.new("RGBA", (144, 144))
    grande = mascara.copy()
    grande.thumbnail((132, 132), Image.BOX)
    grande = de_a_pocos(grande)
    carta.alpha_composite(grande, ((144 - grande.width) // 2, (144 - grande.height) // 2))
    carta.save(R / "stone_mask_card.png", optimize=True)


if __name__ == "__main__":
    main()
