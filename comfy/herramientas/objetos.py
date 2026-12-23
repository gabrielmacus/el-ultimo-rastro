"""Objetos quietos del mapa (árboles, rocas, plantas, lugares) en el mismo estilo que los personajes. Ver LEEME.md.

La lista es un JSON: {"tree_1": {"pide": "a tall kapok tree…", "alto": 140}}, con el alto (o "ancho") en píxeles del juego.
"""
import argparse
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

import hoja
from cuatro_patas import contornear

sys.stdout.reconfigure(encoding="utf-8")
ESCALA = .34   # píxeles del juego por cada píxel de la imagen: la misma que las personas
ESTILO = Path(__file__).parent.parent / "estilos" / "explorador-pixel-art.png"


def pedir(que, semilla, origen=None, texto=None):
    if origen is not None:
        texto = (f"The exact same pixel art game object from <image1>, with this change: {que}. Same style, camera, colors, dark outline and square pixel size. "
                 "Plain flat light gray background, no ground, no shadow, no text.")
        return hoja.dibujar(texto, {"x": origen}, semilla)
    texto = (f"A pixel art game object for the same video game as the character in <image1>: {que}. The character of <image1> must NOT appear, it only shows the art style. "
             "Same pixel art style: square chunky pixels of the same size, firm near-black outline, few flat color tones per material, light coming from the upper left. "
             "Seen from the slightly raised isometric game camera. The whole object is inside the image with empty space around it. "
             "Only this one object, isolated on a plain flat light gray background: no ground tile, no cast shadow, no people, no text, no frame.")
    return hoja.dibujar(texto, {"x": hoja.recortar(Image.open(ESTILO))}, semilla)


def achicar(imagen, alto=None, ancho=None, motas=.004, apagar=1):
    """Al tamaño del juego, recortado justo y con el contorno firme."""
    a = np.asarray(imagen.crop(imagen.getchannel("A").getbbox()), np.float32) / 255
    f = (alto / a.shape[0] if alto else ancho / a.shape[1]) / ESCALA
    tam = (max(1, round(a.shape[1] * f)), max(1, round(a.shape[0] * f)))
    r, g, b, alfa = [np.asarray(Image.fromarray(k).resize(tam, Image.BOX)) for k in (a[..., 0] * a[..., 3], a[..., 1] * a[..., 3], a[..., 2] * a[..., 3], a[..., 3])]
    c = (np.stack([r, g, b], -1) / np.maximum(alfa, 1e-3)[..., None]).clip(0, 1) * 255
    c = np.dstack([c, (alfa > .5) * 255.]).round().astype(np.uint8)
    zonas, k = ndimage.label(c[..., 3] > 0, np.ones((3, 3)))
    tamanos = ndimage.sum_labels(np.ones_like(zonas), zonas, range(1, k + 1))
    for z in np.nonzero(tamanos < tamanos.max() * motas)[0]:
        c[zonas == z + 1] = 0
    if apagar < 1:   # lo decorativo, con menos color: lo que se junta es lo que resalta
        gris = c[..., :3].mean(-1, keepdims=True)
        c[..., :3] = ((gris + (c[..., :3] - gris) * apagar) * .5 + .5 * apagar * c[..., :3] ).clip(0, 255)
    c = contornear(c)
    c[c[..., 3] == 0] = 0
    rgb = Image.fromarray(c[..., :3]).quantize(96, Image.MEDIANCUT, kmeans=2, dither=Image.NONE).convert("RGB")
    sale = Image.merge("RGBA", (*rgb.split(), Image.fromarray(c[..., 3])))
    sale.paste((0, 0, 0, 0), mask=Image.fromarray(255 - c[..., 3]))
    return sale.crop(sale.getchannel("A").getbbox())


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--lista", type=Path, required=True)
    p.add_argument("--salida", type=Path, required=True, help="los que ya están ahí no se repiten")
    p.add_argument("--solo", default="", help="nombres separados por coma")
    p.add_argument("--semilla", type=int, default=7)
    a = p.parse_args()
    lista = json.loads(a.lista.read_text(encoding="utf-8"))
    grandes = a.salida / "grandes"
    grandes.mkdir(parents=True, exist_ok=True)
    hechos = []
    for nombre, d in lista.items():
        if a.solo and nombre not in a.solo.split(","):
            continue
        ruta = a.salida / f"{nombre}.png"
        if not (grandes / f"{nombre}.png").exists():
            print("dibujando", nombre, flush=True)
            origen = hoja.recortar(Image.open(grandes / f"{d['de']}.png")) if "de" in d else None
            pedir(d["pide"], d.get("semilla", a.semilla), origen).save(grandes / f"{nombre}.png")
        achicar(Image.open(grandes / f"{nombre}.png"), d.get("alto"), d.get("ancho"), apagar=d.get("apagar", 1)).save(ruta)
        hechos.append(nombre)
    # todos juntos y a su tamaño relativo: lo único que hay que mirar
    fotos = [Image.open(a.salida / f"{n}.png") for n in hechos]
    x = y = fila = 0
    lugares, ancho = [], 1600
    for f in fotos:
        if x + f.width > ancho:
            x, y, fila = 0, y + fila + 12, 0
        lugares.append((x, y))
        x, fila = x + f.width + 12, max(fila, f.height)
    hoja_r = Image.new("RGBA", (ancho, y + fila), (86, 122, 74, 255))
    for f, l in zip(fotos, lugares):
        hoja_r.alpha_composite(f, l)
    hoja_r.convert("RGB").save(a.salida / "revision.png")
    print("Listo:", a.salida / "revision.png", hechos)


if __name__ == "__main__":
    main()
