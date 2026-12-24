"""Paredes, puertas y piso de una ruina, dibujados de frente y llevados a las dos caras del mapa isométrico. Así los tramos y la
esquina empalman siempre, y la puerta abierta y la cerrada ocupan el mismo lugar. Ver LEEME.md."""
import argparse
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

import hoja
from pisos import sin_costura

sys.stdout.reconfigure(encoding="utf-8")
R = Path(__file__).resolve().parents[1]
CHICO = .34          # píxeles del juego por cada uno de la imagen: el mismo que los objetos
METRO = (32 / CHICO, 39 / CHICO)   # un metro a lo largo de la pared y uno para arriba, en píxeles de la imagen
PIEDRA = (104, 96, 82)
ESTILO = ("A flat {que} for the same pixel art video game as the character in <image1>. The character must NOT appear, it only shows the art style. "
          "Seen exactly from the front, orthographic, no perspective, filling the whole image edge to edge. Square chunky pixels of the same size, few flat colors, "
          "soft light from the upper left, dim interior. No floor, no sky, no people, no text.")
# lo que se pide, y cuántos metros de largo y de alto mide
MUROS = {
    "wall": ("ancient stone wall texture: worn gray-brown fitted stone blocks in five even rows, one continuous horizontal band of eroded mesoamerican step-fret relief across the middle, "
             "a few thin dark roots hanging from the top, cracks and a little moss", (3, 2.5), None),
    "door_closed": ("closed stone door: a carved stone frame with step-fret relief around one single massive slab with a big worn sun face relief in its center, touching all four edges of the image", (1.5, 2), None),
    "teeth_wall": ("ancient massive dark stone wall block texture: in the exact center one tall vertical column of three big carved triangular stone fangs one above the other, symmetrical, "
                   "worn blocks at both sides, scratches", (1, 1.4), None),
    "door_slab": ("one single massive worn stone slab with a thick carved border and a big eroded jaguar face relief in its center, cracks, a few thin roots", (2, 1.4), None),
    "relief_1": ("square carved stone wall relief panel: a crouching jaguar in mesoamerican style, eroded", (1, 1), None),
    "relief_2": ("square carved stone wall relief panel: one big open flower under a crescent moon in mesoamerican style, eroded", (1, 1), None),
    "relief_3": ("square carved stone wall relief panel: a row of three standing people offering bowls to a big twisted plant in mesoamerican style, eroded", (1, 1), None),
}
PISO = ("ancient worn stone floor texture: medium irregular fitted flagstones of similar size, gray-brown, thin dark joints with dust and tiny bits of moss, very even, seen straight from above")

AGUA = ("shallow still dark greenish water flooding an ancient stone floor: the flagstones and joints are visible underneath, a few thin light ripples and small floating leaves, very even, seen straight from above")

CIMA = ("top of a thick ancient ruined wall seen straight from above: rough broken rubble of small jagged stones packed in dark earth, uneven and bumpy, dry moss clumps and a few thin dark roots, "
        "very even, no flagstones, no paving, no regular joints")
# lo que se repite por todo el lugar, visto desde arriba: hacia qué color va y con cuánto contraste
PISOS = {"ruin_floor": (PISO, PIEDRA, .8), "flooded_floor": (AGUA, (52, 66, 60), .8), "wall_top": (CIMA, (58, 53, 45), .75)}
HUELLA = ("One single boot sole print seen straight from above, the toe pointing up, exactly vertical and centered: a worn explorer leather boot, rounded toe, separate heel, a few simple tread bars. "
          "Solid black ink stamp on a plain white background, crisp chunky pixels. Only one print, no shoe, no shadow, no text.")
LARGO_HUELLA, METRO_PISO = .3, 133   # metros; y píxeles de la imagen del piso por metro


def huella(foto):
    """La pisada, del polvo corrido: mira a la derecha, al tamaño del piso. La derecha es la izquierda espejada."""
    a = np.asarray(foto.convert("L"), float) < 110
    ys, xs = np.nonzero(a)
    n = round(LARGO_HUELLA * METRO_PISO)
    a = Image.fromarray((a[ys.min():ys.max() + 1, xs.min():xs.max() + 1] * 255).astype(np.uint8))
    a = a.resize((round(a.width * n / a.height), n), Image.BOX).rotate(-90, expand=True)
    sale = Image.new("L", (64, 64))
    sale.paste(a, ((64 - a.width) // 2, (64 - a.height) // 2))
    dibujo = np.asarray(sale) > 110
    pie = ndimage.binary_fill_holes(ndimage.binary_closing(dibujo, iterations=2))
    # la suela apretó todo el polvo; lo que tiene relieve, más
    return Image.fromarray(np.dstack([np.full((64, 64, 3), (34, 29, 22), np.uint8), np.where(dibujo, 150, np.where(pie, 85, 0)).astype(np.uint8)]))


def cara(plana, derecha, sombra=.78):
    """Inclina el dibujo de frente: la cara izquierda baja hacia la derecha, y la derecha sube y va en sombra."""
    alto, ancho = plana.shape[:2]
    # un metro a lo largo corre 32 y baja 16
    corre = [round((ancho - 1 - x if derecha else x) / 2) for x in range(ancho)]
    sale = np.zeros((alto + max(corre) + 1, ancho, 4), np.uint8)
    for x in range(ancho):
        sale[corre[x]:corre[x] + alto, x, :3] = plana[:, x, :3] * (sombra if derecha else 1)
        sale[corre[x]:corre[x] + alto, x, 3] = plana[:, x, 3] if plana.shape[2] == 4 else 255
    return Image.fromarray(sale)


SALEN = .42                # metros que salen los pinchos de la pared
FILAS = (.45, 1.0, 1.55)   # y a qué alturas están, siempre de a cuatro por tramo


def con_pinchos(pared, derecha, largo, alto):
    """La misma pared con estacas que salen de verdad hacia la sala: apuntan para donde mira la cara, no para arriba."""
    ancho = pared.width
    # un metro hacia afuera de la pared, en pantalla
    afuera = np.array([METRO[0] if derecha else -METRO[0], METRO[0] / 2]) * SALEN
    sobra = round(abs(afuera[0]))
    sale = Image.new("RGBA", (ancho + 2 * sobra, pared.height + round(afuera[1])))
    sale.alpha_composite(pared, (sobra, 0))
    c = 3   # el cuadradito de los demás dibujos
    capa = Image.new("RGBA", (sale.width // c + 1, sale.height // c + 1))
    d = ImageDraw.Draw(capa)
    cuantos = 4
    for n, fila in enumerate(FILAS):
        for i in range(cuantos):
            x = (i + (.25 if n % 2 else .75) ) / cuantos * ancho
            baja = (ancho - 1 - x if derecha else x) / 2
            pie = np.array([sobra + x, baja + (alto - fila) * METRO[1]]) / c
            punta = pie + afuera / c
            g = 5   # medio grueso de la base
            arriba, abajo = pie + (0, -g), pie + (0, g)
            lado = pie + ((-g * .8 if derecha else g * .8), 0)
            d.ellipse([pie[0] - g * .9, pie[1] - g * 1.25, pie[0] + g * .9, pie[1] + g * 1.25], fill=(28, 24, 20, 255))
            d.polygon([tuple(arriba), tuple(punta), tuple(abajo), tuple(lado)], fill=(26, 20, 15, 255), outline=(26, 20, 15, 255), width=2)
            d.polygon([tuple(arriba + (0, 1)), tuple(punta), tuple(pie)], fill=(196, 170, 124, 255))
            d.polygon([tuple(pie), tuple(punta), tuple(abajo - (0, 1))], fill=(112, 88, 60, 255))
            medio = pie + afuera / c * .7
            d.polygon([tuple(medio + (0, -2)), tuple(punta), tuple(medio + (0, 2))], fill=(58, 46, 34, 255))   # la punta, tiznada
    capa = capa.resize((capa.width * c, capa.height * c), Image.NEAREST).crop((0, 0, *sale.size))
    sale.alpha_composite(capa)
    return sale


def pocos(a, n=48):
    return np.asarray(Image.fromarray(a.clip(0, 255).astype(np.uint8)).quantize(n, Image.MEDIANCUT, kmeans=2, dither=Image.NONE).convert("RGB"))


def sin_marco(foto):
    """Saca el papel blanco que a veces queda alrededor. Devuelve el dibujo y su silueta, por si tiene las puntas redondas."""
    a = np.asarray(foto.convert("RGB"))
    blanco = a.min(-1) > 205
    zonas, _ = ndimage.label(blanco)
    borde = np.unique(np.concatenate([zonas[0], zonas[-1], zonas[:, 0], zonas[:, -1]]))
    afuera = ndimage.binary_dilation(np.isin(zonas, borde[borde > 0]), iterations=3)
    if afuera.mean() < .01:
        return foto, Image.new("L", foto.size, 255)
    ys, xs = np.where(ndimage.binary_opening(~afuera, iterations=6))
    caja = xs.min(), ys.min(), xs.max() + 1, ys.max() + 1
    b = a.copy()
    b[afuera] = (34, 28, 21)
    return Image.fromarray(b).crop(caja), Image.fromarray(np.where(afuera, 0, 255).astype(np.uint8)).crop(caja)


def con_dientes(foto, muro, tam):
    """La columna de dientes sobre la piedra de la pared. Los costados son uno el espejo del otro: así empalma sola."""
    ancho, alto = tam
    mitad = muro[-alto:, :ancho - ancho // 2]
    sale = np.concatenate([mitad, mitad[:, ::-1]], 1)[:, :ancho].copy()
    w, h = foto.size
    columna = np.asarray(foto.crop((round(w * .355), 0, round(w * .645), h)).resize((round(ancho * .46), alto), Image.BOX), float)
    columna = (columna * 1.9 + 6).clip(0, 235)
    x = (ancho - columna.shape[1]) // 2
    sale[:, x - 2:x + columna.shape[1] + 2] *= .35   # la junta
    sale[:, x:x + columna.shape[1]] = columna
    return sale


VANO = (.135, .125, .865, .865)   # el hueco de la puerta dentro del marco


def abierta(cerrada):
    """La misma puerta con la losa levantada: el marco no cambia; adentro queda lo oscuro, y arriba asoma el canto de la losa."""
    sale = cerrada.copy().astype(float)
    alto, ancho = sale.shape[:2]
    x0, y0, x1, y1 = [round(v * n) for v, n in zip(VANO, (ancho, alto, ancho, alto))]
    canto = round(alto * .07)
    sale[y0:y1, x0:x1] = (9, 8, 8)
    sale[y0:y0 + canto, x0:x1] = cerrada[round(alto * .75):round(alto * .75) + canto, x0:x1] * .8
    sale[y0 + canto:y0 + canto + 3, x0:x1] = (3, 3, 3)
    hondo = 9   # el grueso del marco, que se ve de un lado y abajo
    for k in range(hondo):
        sale[y0 + canto + 3:y1, x0 + k] = np.array((74, 64, 50)) * (1 - k / hondo * .5)
        sale[y1 - 1 - k // 2, x0 + k:x1] = np.array((86, 75, 58)) * (1 - k / hondo * .5)
    return sale


def seguido(a):
    """Que el final empalme con el principio: el borde se tapa con el centro, con un corte irregular."""
    n = a.shape[1]
    otra = np.roll(a, n // 2, 1)
    x = np.minimum(np.arange(n), n - 1 - np.arange(n)) / n
    ruido = ndimage.gaussian_filter1d(np.random.default_rng(3).random(a.shape[0]), 6)
    ruido = (ruido - ruido.mean()) / ruido.std() * .02
    return np.where((x[None] + ruido[:, None] < .1)[..., None], otra, a)


def pisos(salida, crudo):
    for nombre, (que, color, fuerza) in PISOS.items():
        piso = np.asarray(crudo(nombre, ESTILO.format(que=que)).resize((512, 512), Image.BOX), float)
        piso -= ndimage.gaussian_filter(piso, (60, 60, 0), mode="reflect")
        Image.fromarray(pocos(sin_costura((piso * fuerza + color).clip(0, 255).astype(np.uint8)), 24)).save(salida / f"{nombre}.png", optimize=True)
    pisada = huella(crudo("boot_print", HUELLA))
    pisada.save(salida / "boot_print_left.png", optimize=True)
    pisada.transpose(Image.FLIP_TOP_BOTTOM).save(salida / "boot_print_right.png", optimize=True)


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--salida", type=Path, default=R / "ruina")
    p.add_argument("--semilla", type=int, default=7)
    p.add_argument("--pisos", action="store_true", help="solo lo que se ve desde arriba: piso, agua, lo alto de los muros y las pisadas")
    a = p.parse_args()
    grandes = a.salida / "grandes"
    grandes.mkdir(parents=True, exist_ok=True)
    estilo = hoja.recortar(Image.open(R / "estilos" / "explorador-pixel-art.png"))

    def crudo(nombre, texto, origen=estilo):
        ruta = grandes / f"{nombre}.png"
        if not ruta.exists():
            print("dibujando", nombre, flush=True)
            hoja.dibujar(texto, {"x": origen}, a.semilla, recorta=False).save(ruta)
        return Image.open(ruta).convert("RGB")

    if a.pisos:
        return pisos(a.salida, crudo)
    for nombre, (que, (largo, alto), de) in MUROS.items():
        texto = que if de else ESTILO.format(que=que)
        foto = crudo(nombre, texto, Image.open(grandes / f"{de}.png").convert("RGBA") if de else estilo)
        tam = round(largo * METRO[0]), round(alto * METRO[1])
        foto, silueta = sin_marco(foto)
        chica = np.asarray(foto.resize(tam, Image.BOX), float)
        if nombre == "teeth_wall":
            chica = con_dientes(foto, muro, tam)
        elif "wall" in nombre:
            chica = seguido(chica)
            muro = chica
        elif nombre != "door_closed":   # del tono de la pared, apenas más clara: es la misma piedra, tallada
            chica = chica * (.6 + .4 * muro.mean((0, 1)) * 1.25 / chica.mean((0, 1)))
        chica = pocos(chica)
        silueta = np.asarray(silueta.resize(tam, Image.BOX))
        if silueta.min() < 128:
            chica = np.dstack([chica, np.where(silueta > 127, 255, 0).astype(np.uint8)])
        if nombre == "door_closed":
            for lado, derecha in (("left", False), ("right", True)):
                cara(pocos(abierta(chica)), derecha).save(a.salida / f"door_open_{lado}.png", optimize=True)
        for lado, derecha in (("left", False), ("right", True)):
            pared = cara(chica, derecha)
            pared.save(a.salida / f"{nombre}_{lado}.png", optimize=True)
            if nombre == "wall":
                con_pinchos(pared, derecha, largo, alto).save(a.salida / f"spike_wall_{lado}.png", optimize=True)
    pisos(a.salida, crudo)
    print("Listo", a.salida)


if __name__ == "__main__":
    main()
