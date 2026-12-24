"""Lo que va tallado, marcado o roto en la ruina. Casi todo sale por programa de los dibujos que ya están, para que combine; se
dibujan solo los huesos. Va después de `muros.py` y `ruina.py`. Ver LEEME.md."""
import re
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

import hoja
from muros import METRO, cara, con_pinchos, pocos
from ruina import de_a_pocos

sys.stdout.reconfigure(encoding="utf-8")
R = Path(__file__).resolve().parents[1] / "ruina"
JUEGO = Path(__file__).resolve().parents[2]
SURCO, CLARO = (33, 27, 20), (156, 140, 112)
TRAMO, BAJO = 188, 162   # dos metros de pared y 1,4 m de alto
C = 3                    # el cuadradito de los demás dibujos


def guardar(a, nombre):
    foto = a if isinstance(a, Image.Image) else Image.fromarray(np.asarray(a).clip(0, 255).astype(np.uint8))
    foto.save(R / f"{nombre}.png", optimize=True)
    print(nombre, foto.size, flush=True)


def tallar(surco):
    """De una máscara vista desde arriba, el tallado: el hueco oscuro y, del lado de abajo, el canto al que le da la luz."""
    surco = surco.copy()
    surco[-C:] = surco[:, -C:] = False   # lo que se corre no da la vuelta
    luz = (np.roll(surco, (C, 0), (0, 1)) | np.roll(surco, (C, C), (0, 1))) & ~surco
    a = np.zeros((*surco.shape, 4), np.uint8)
    a[luz] = (*CLARO, 190)
    a[surco] = (*SURCO, 185)
    return a


def chata(mascara, ancho):
    """Acostada en el piso: la mitad de alta que de ancha."""
    foto = Image.fromarray((mascara * 255).astype(np.uint8)).resize((ancho // C, ancho // 2 // C + 1), Image.BOX)
    return np.asarray(foto.resize((ancho, (ancho // 2 // C + 1) * C), Image.NEAREST).crop((0, 0, ancho, round(ancho / 2)))) > 100


def signos():
    """El mismo dibujo del recurso, en líneas: su contorno y las sombras fuertes de adentro."""
    ruina = (JUEGO / "modules/ruins/definitions/buried_ruin.tres").read_text(encoding="utf-8")
    for palabra in re.findall(r"definitions/words/(\w+)\.tres", ruina):
        foto = Image.open(JUEGO / f"modules/gathering/view/pictures/{palabra}.png").convert("RGBA")
        foto = foto.crop(foto.getbbox())
        lado = max(foto.size)
        cuadro = Image.new("RGBA", (lado + 8, lado + 8))
        cuadro.paste(foto, ((cuadro.width - foto.width) // 2, (cuadro.height - foto.height) // 2))
        a = np.asarray(cuadro).astype(float)
        hay = ndimage.binary_fill_holes(a[..., 3] > 127)
        luz = a[..., :3] @ (.3, .6, .1)
        luz[~hay] = np.median(luz[hay])
        cambio = np.hypot(ndimage.sobel(ndimage.gaussian_filter(luz, 1.6), 0), ndimage.sobel(ndimage.gaussian_filter(luz, 1.6), 1))
        adentro = ndimage.binary_erosion(hay, iterations=5)
        lineas = adentro & (cambio > np.percentile(cambio[adentro], 86))
        zonas, k = ndimage.label(lineas, np.ones((3, 3)))
        grandes = np.nonzero(np.bincount(zonas.ravel()) > 30)[0]
        lineas = np.isin(zonas, grandes[grandes > 0])
        contorno = ndimage.binary_dilation(hay, iterations=1) & ~ndimage.binary_erosion(hay, iterations=3)
        guardar(tallar(chata(contorno | lineas, 430)), f"floor_sign_{palabra}")


def aro():
    n = 1130
    y, x = np.mgrid[:n, :n] - n / 2 + .5
    lejos, angulo = np.hypot(x, y) / (n / 2), np.arctan2(y, x)
    surco = ((lejos > .955) & (lejos < .985)) | ((lejos > .815) & (lejos < .84))
    vuelta = (angulo / (2 * np.pi) * 24) % 1   # guarda escalonada entre los dos círculos
    surco |= (lejos > .87) & (lejos < .895) & (vuelta < .62)
    surco |= (lejos > .87) & (lejos < .955) & (vuelta > .56) & (vuelta < .66)
    surco |= (lejos > .84) & (lejos < .895) & (vuelta < .1)
    azar = ndimage.gaussian_filter(np.random.default_rng(5).random((n, n)), 14)
    gastado = azar > np.percentile(azar, 7)
    guardar(tallar(chata(surco & gastado, 565)), "floor_ring")


def losa_rajada():
    """La misma losa floja con las rajaduras que salen del medio: es la que se ve con alguien encima."""
    a = np.asarray(Image.open(R / "slab_cover.png").convert("RGBA")).astype(float)
    alto, ancho = a.shape[:2]
    azar = np.random.default_rng(8)
    raja = np.zeros((alto, ancho), bool)
    for rumbo in np.linspace(0, 2 * np.pi, 8)[:-1]:
        px, py, r = ancho * .5, alto * .5, rumbo + azar.normal(0, .2)
        for paso in range(int(ancho * azar.uniform(.27, .42))):
            r += azar.normal(0, .22) + (rumbo - r) * .12
            px, py = px + np.cos(r), py + np.sin(r) * .5
            i, j = int(py), int(px)
            if abs(px - ancho / 2) / ancho * 2 + abs(py - alto / 2) / alto * 2 > .93:
                break
            raja[i:i + (3 if paso < 26 else 2), j:j + 2] = True
    raja &= a[..., 3] > 0
    canto = np.roll(raja, 2, 0) & ~raja & (a[..., 3] > 0)
    a[canto, :3] *= 1.25
    a[raja, :3] = SURCO
    guardar(a, "slab_cracked")


def pared():
    """La pared de frente, tal como quedó en el juego: así empalma."""
    a = np.asarray(Image.open(R / "wall_left.png").convert("RGB"))
    return np.stack([a[x // 2:x // 2 + round(2.5 * METRO[1]), x] for x in range(a.shape[1])], 1)


def dibujada(nombre, texto, origen, semilla=7, recorta=False):
    ruta = R / "grandes" / f"{nombre}.png"
    if not ruta.exists():
        print("dibujando", nombre, flush=True)
        hoja.dibujar(texto, {"x": origen.convert("RGBA")}, semilla, recorta=recorta).save(ruta)
    return Image.open(ruta)


def dos_caras(plana, nombre):
    for lado, derecha in (("left", False), ("right", True)):
        cara(plana, derecha).save(R / f"{nombre}_{lado}.png", optimize=True)
        print(nombre, lado, Image.open(R / f"{nombre}_{lado}.png").size)


def pared_rajada():
    """La misma pared, con una rajadura de abajo a arriba y los ladrillos que toca corridos, uno ya caído: por programa, así empalma."""
    a = pared()[-BAJO:, :TRAMO].astype(float)
    azar = np.random.default_rng(4)
    luz = ndimage.gaussian_filter(a.mean(-1), .7)
    ladrillos, k = ndimage.label(ndimage.binary_erosion(luz > 58, iterations=1))
    # la rajadura
    raja, x = [], TRAMO * .46
    rumbo = 0.
    for y in range(BAJO - 1, 5, -1):
        if y % 11 == 0:
            rumbo = azar.uniform(-1.5, 1.5) - (x - TRAMO * .5) * .02
        x += rumbo
        raja.append((y, x))
    toca = {}
    for y, x in raja:
        for n in np.unique(ladrillos[y, max(int(x) - 9, 0):int(x) + 10]):
            toca[int(n)] = toca.get(int(n), 0) + 1
    medida = np.bincount(ladrillos.ravel())
    sueltos = [n for n in sorted(toca, key=toca.get, reverse=True) if n and 250 < medida[n] < 2600][:6]
    sale = a.copy()
    formas = [ndimage.binary_dilation(ladrillos == n, iterations=1) for n in sueltos]
    for f in formas:   # detrás de cada uno queda el hueco
        sale[ndimage.binary_dilation(f, iterations=2)] = (24, 20, 15)
    for n, f in enumerate(formas):
        if n == 1:
            continue   # este ya se cayó
        giro, corre = azar.uniform(3, 6) * (-1) ** n, (3 + n % 2 * 2, azar.choice([-3, 3]))
        cy, cx = ndimage.center_of_mass(f)
        g = np.radians(giro)
        m = np.array([[np.cos(g), -np.sin(g)], [np.sin(g), np.cos(g)]])
        va = np.array([cy, cx]) - m @ (np.array([cy, cx]) + corre)
        en = ndimage.affine_transform(f.astype(float), m, va, order=0) > .5
        piedra = np.stack([ndimage.affine_transform(a[..., c], m, va, order=0, mode="nearest") for c in range(3)], -1) * (1.12 if n % 2 else .9)
        borde = en & ~ndimage.binary_erosion(en, iterations=1)
        sale[en] = piedra[en]
        sale[borde] *= .6
        sale[en & ~np.roll(en, 2, 0)] = piedra[en & ~np.roll(en, 2, 0)] * 1.3
    for i, (y, x) in enumerate(raja):
        ancho = 2 + 4 * (1 - i / len(raja))
        d, h = int(x - ancho / 2), int(x + ancho / 2) + 1
        sale[y, d:h] = (16, 13, 10)
        sale[y, h:h + 2] *= 1.3
        if i % 23 == 9:   # una rama
            px, py, s = x, y, azar.choice([-1, 1])
            for _ in range(azar.integers(10, 24)):
                px, py = px + s, py - azar.uniform(-.2, .9)
                sale[int(py):int(py) + 2, int(np.clip(px, 0, TRAMO - 1))] = (20, 16, 12)
    dos_caras(pocos(sale), "cracked_wall")


FILAS_BAJAS = (.35, .8, 1.2)


def puas_con_huesos():
    foto = dibujada("hanging_bones", "Pixel art in the same art style as <image1>, but the character of <image1> must NOT appear. One old human skeleton, only the skull, the ribcage with spine and one arm, hanging limp against nothing, "
                    "seen exactly from the front, skull tilted down to one side, yellowish worn bones with thick dark outline, a few torn cloth scraps. Plain flat light gray background, no floor, no shadow, no text.",
                    hoja.recortar(Image.open(R.parent / "estilos" / "explorador-pixel-art.png")), recorta=True).convert("RGBA")
    foto = foto.crop(foto.getbbox())
    alto = round(.95 * METRO[1])
    huesos = de_a_pocos(foto.resize((round(foto.width * alto / foto.height), alto), Image.BOX))
    muro = pared()[-BAJO:, :TRAMO]
    import muros
    muros.FILAS = FILAS_BAJAS
    for lado, derecha in (("left", False), ("right", True)):
        con = con_pinchos(cara(muro, derecha), derecha, 2, 1.4)
        # los huesos cuelgan a media púa: de frente a la sala, y las puntas los atraviesan
        capa = Image.new("RGBA", (TRAMO, BAJO))
        capa.paste(huesos, ((TRAMO - huesos.width) // 2, BAJO - huesos.height - 26))
        colgado = cara(np.asarray(capa), derecha, .85)
        sobra = (con.width - TRAMO) // 2
        medio = (sobra // 2 if derecha else -(sobra // 2), sobra // 4)
        solo = np.asarray(con).copy()
        base = np.asarray(cara(muro, derecha))
        con.alpha_composite(colgado, (sobra + medio[0], medio[1]))
        # tres puntas por encima
        a = np.asarray(con).copy()
        madera = (solo[..., 0].astype(int) - solo[..., 2] > 55) & (solo[..., 0] > 105)
        zonas, k = ndimage.label(madera)
        tapan = np.isin(zonas, [z for z in range(1, k + 1) if z % 3 == 0])
        a[ndimage.binary_dilation(tapan) & (solo[..., 3] > 0)] = solo[ndimage.binary_dilation(tapan) & (solo[..., 3] > 0)]
        guardar(a, f"spike_wall_bones_{lado}")


def pedestal():
    """El de la estatua, sin ella: los costados son los suyos, y la cara de arriba, que tapaban los pies, se completa con su piedra y su musgo."""
    ancho, alto = 119, 75
    a = np.asarray(Image.open(R / "entrance_statue_1.png").convert("RGBA")).astype(float)[-alto:]
    izq, frente, der, fondo = (1, 27), (52, 51), (117, 28), (66, 4)   # las cuatro puntas de la cara de arriba
    tapa = Image.new("L", (ancho, alto))
    ImageDraw.Draw(tapa).polygon([izq, frente, der, fondo], fill=255)
    tapa = np.asarray(tapa) > 0
    y, x = np.mgrid[:alto, :ancho]
    verde = a[..., 1] > a[..., 0] + 14
    hiedra = verde & tapa & (x < 36) & (a[..., 3] > 127)
    lisa = np.asarray(Image.open(R / "ruin_floor.png").convert("RGB")).astype(float)
    grano = lisa[(y * 4) % 512, (x * 2) % 512] @ (.3, .6, .1)
    piedra = np.array((122, 113, 91))
    sale = np.zeros_like(a)
    abajo = (a[..., 3] > 127) & ~tapa & (y > np.where(x < frente[0], 27 + (x - 1) * 24 / 51, 51 - (x - 52) * 23 / 65))
    sale[abajo] = a[abajo]
    sale[tapa, :3] = piedra * (.8 + .2 * np.clip(grano / np.median(grano), .5, 1.3))[tapa][:, None]
    borde = ndimage.distance_transform_edt(tapa)
    azar = ndimage.gaussian_filter(np.random.default_rng(6).random((alto, ancho)), 1.6)
    azar = (azar - azar.min()) / np.ptp(azar)
    musgo = tapa & (azar * 9 > borde)
    sale[musgo, :3] = np.where((azar > .6)[..., None], (98, 108, 48), (72, 80, 38))[musgo]
    for px in (50, 76):   # donde se apoyaban los pies, la piedra quedó más clara
        pie = ((x - px) / 11) ** 2 + ((y - 26 + (px - 63) * .2) / 5) ** 2 < 1
        sale[pie & tapa, :3] *= 1.13
    sale[tapa, 3] = 255
    sale[hiedra] = a[hiedra]
    todo = sale[..., 3] > 127
    contorno = todo & ~ndimage.binary_erosion(todo)
    sale[contorno, :3] = (30, 28, 20)
    sale[..., 3] = todo * 255
    guardar(de_a_pocos(Image.fromarray(sale.clip(0, 255).astype(np.uint8))), "empty_pedestal")


def arrastre():
    """Dos surcos anchos en el polvo, con rayas finas, que se pierden en las puntas."""
    n = 270
    azar = np.random.default_rng(12)
    y, x = np.mgrid[:n, :n]
    a = np.zeros((n, n, 4))
    grano = np.kron(azar.random((n // C, n // C)), np.ones((C, C)))
    for centro, medio in ((n / 2 - 22, 13), (n / 2 + 20, 11)):
        curva = centro + 5 * np.sin(x / 55 + centro)
        cerca = np.abs(y - curva)
        largo = 1 - np.abs(x - n / 2) / (n * .46)
        raya = ndimage.gaussian_filter1d(azar.random(n), 1.2)[np.clip((y - curva + n / 2).astype(int), 0, n - 1)]
        dentro = (cerca < medio) & (grano < largo * 2.4)
        a[dentro] = (*SURCO, 0)
        a[dentro, 3] = np.where(raya > .5, 120, 62)[dentro]
        canto = (cerca >= medio) & (cerca < medio + 5) & (y > curva) & (grano < largo * 1.4)
        a[canto] = (*CLARO, 105)
    plana = Image.fromarray(a.astype(np.uint8))
    for lado, giro in (("down_right", -45), ("down_left", 45)):
        guardar(acostar(plana, giro, 190), f"drag_marks_{lado}")


def acostar(plana, giro, ancho=None):
    """Algo visto desde arriba, puesto en el piso a lo largo de una de las dos diagonales."""
    a = np.asarray(plana).astype(float)
    a[..., :3] *= a[..., 3:] / 255
    foto = Image.fromarray(a.astype(np.uint8)).rotate(giro, Image.BILINEAR, expand=True)
    foto = foto.resize((foto.width, foto.height // 2), Image.BOX)
    b = np.asarray(foto).astype(float)
    b[..., :3] = b[..., :3] * 255 / np.maximum(b[..., 3:], 1)
    b[b[..., 3] < 24] = 0
    foto = Image.fromarray(b.clip(0, 255).astype(np.uint8))
    foto = foto.crop(foto.getbbox())
    if ancho:
        foto = foto.resize((ancho, ancho // 2), Image.NEAREST)
    return foto


def pisadas():
    for pie in ("left", "right"):
        plana = Image.open(R / f"boot_print_{pie}.png").convert("RGBA")
        for lado, giro in (("down_right", -45), ("down_left", -135)):
            guardar(acostar(plana, giro), f"boot_print_{pie}_{lado}")


def chiquitos():
    # las gotas: cuatro cuadros en una fila, cada aro más grande y más flojo
    tira = Image.new("RGBA", (190 * 4, 95))
    for i, (ancho, fuerza) in enumerate(((40, 200), (90, 165), (140, 115), (190, 65))):
        g = Image.new("RGBA", (ancho // 2, ancho // 4))
        ImageDraw.Draw(g).ellipse([0, 0, g.width - 1, g.height - 1], outline=(178, 204, 186, fuerza))
        if i > 1:
            ImageDraw.Draw(g).ellipse([g.width * .28, g.height * .28, g.width * .72, g.height * .72], outline=(150, 180, 164, fuerza // 2))
        g = g.resize((g.width * 2, g.height * 2), Image.NEAREST)
        tira.paste(g, (190 * i + (190 - g.width) // 2, (95 - g.height) // 2))
    guardar(tira, "water_drop")
    hojas = (["..##....", ".#ab##..", "#abbba#.", ".##bba##", "...##.#."], ["...##...", "..#ba#..", ".#bbab#.", "#abb##..", ".##....."], [".##.....", "#ab###..", ".#bbab#.", "..##bba#", "....###."])
    tonos = (((96, 70, 38), (134, 100, 50)), ((88, 84, 40), (122, 116, 56)), ((104, 62, 34), (146, 88, 46)))
    for i, (forma, (a, b)) in enumerate(zip(hojas, tonos), 1):
        guardar(pintar(forma, {"#": (34, 26, 18), "a": a, "b": b}), f"loose_leaf_{i}")
    alas = {"#": (20, 18, 16), "o": (150, 158, 160)}
    moscas = Image.new("RGBA", (18, 6))
    for i, forma in enumerate((["o.o", ".#."], ["...", "o#o"])):
        moscas.paste(pintar(forma, alas).resize((9, 6), Image.NEAREST), (9 * i, 0))
    guardar(moscas, "fly")


def pintar(forma, colores):
    a = np.zeros((len(forma), len(forma[0]), 4), np.uint8)
    for y, fila in enumerate(forma):
        for x, c in enumerate(fila):
            if c in colores:
                a[y, x] = (*colores[c], 255)
    return Image.fromarray(a).resize((a.shape[1] * 2, a.shape[0] * 2), Image.NEAREST)


TODO = {f.__name__: f for f in (signos, aro, losa_rajada, arrastre, pisadas, chiquitos, pared_rajada, puas_con_huesos, pedestal)}

if __name__ == "__main__":
    for nombre in sys.argv[1:] or TODO:
        TODO[nombre]()
