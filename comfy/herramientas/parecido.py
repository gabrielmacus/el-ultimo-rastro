"""Control automático de caras: en cada cuadro busca la cabeza del diseño aprobado. Si no la encuentra (ojos cerrados, hocico
estirado, cara borrada), ese cuadro es flojo, y con muchos flojos la hoja está mal. Vale para cualquiera: no sabe quién es, solo compara con sus cabezas aprobadas.

    parecido.py <personaje> <hoja.png o video.webp>

Las cabezas aprobadas están en parecido.json: de cada personaje, sus dibujos y el recuadro de la cabeza de cada uno, de 0 a 1 sobre
el cuerpo recortado, y cuánto mide ese cuerpo en el juego. `parecido` es el parecido mínimo.
"""
import argparse
import json
import re
from pathlib import Path

import cv2
import numpy as np
from PIL import Image

GIROS = range(-30, 31, 10)
TAMAÑOS = (.95, 1.05)
GRIS = 118
FLOJOS = .2   # qué parte de los cuadros puede no llegar: entre dos poses hay alguno de paso


def recortar(im):
    return im.crop(im.getchannel("A").getbbox())


def plano(im):
    """Sobre gris parejo y en Lab: importan la luz (ojo, boca, manchas) y el color."""
    o = Image.new("RGBA", im.size, (GRIS,) * 3 + (255,))
    o.alpha_composite(im)
    return cv2.cvtColor(np.asarray(o.convert("RGB")), cv2.COLOR_RGB2LAB)


def cabezas(personaje, raiz=Path(__file__).parent):
    d = json.loads((raiz / "parecido.json").read_text(encoding="utf-8"))[personaje]
    salen = []
    for ruta, (x0, y0, x1, y1), largo in d["cabezas"]:
        im = recortar(Image.open(raiz.parent.parent / ruta).convert("RGBA"))
        k = largo / im.width
        im = im.resize([round(v * k) for v in im.size], Image.BOX)
        salen.append(im.crop([round(v) for v in (x0 * im.width, y0 * im.height, x1 * im.width, y1 * im.height)]))
    return salen, d["parecido"]


def cuadros(ruta):
    im = Image.open(ruta)
    if ruta.suffix == ".webp":
        for i in range(im.n_frames):
            im.seek(i)
            c = im.convert("RGBA")
            yield c.resize([round(v * .795) for v in c.size], Image.BOX)
        return
    t = ruta.with_name(ruta.stem + "_action.tres").read_text(encoding="utf-8")
    col, fil = (int(re.search(rf"{x} = (\d+)", t)[1]) for x in ("columns", "rows"))
    n = len(re.search(r"phases = Array\[int\]\(\[(.*?)\]", t)[1].split(","))
    w, h = im.width // col, im.height // fil
    im = im.convert("RGBA")
    for k in range(n):
        yield im.crop((k % col * w, k // col * h, k % col * w + w, k // col * h + h))


def parecido(cuadro, modelos):
    """Lo más que se parece alguna parte del cuadro a alguna de las cabezas, de 0 a 1, y dónde."""
    caja = cuadro.getchannel("A").getbbox()
    if caja is None:
        return 0.0, None
    c = Image.new("RGBA", (caja[2] - caja[0] + 60, caja[3] - caja[1] + 60))
    c.paste(cuadro.crop(caja), (30, 30))
    # la cabeza está adelante
    corte = int(c.width * .4)
    a = cv2.GaussianBlur(plano(c)[:, corte:], (3, 3), 0)
    mejor = (0.0, None)
    for m, mascara in modelos:
        if m.shape[0] >= a.shape[0] or m.shape[1] >= a.shape[1]:
            continue
        r = cv2.matchTemplate(a, m, cv2.TM_CCOEFF_NORMED, mask=mascara)
        r[~np.isfinite(r)] = 0
        r[np.abs(r) > 1] = 0
        _, v, _, (x, y) = cv2.minMaxLoc(r)
        if v > mejor[0]:
            mejor = (float(v), (x + corte + caja[0] - 30, y + caja[1] - 30, m.shape[1], m.shape[0]))
    return mejor


def modelos_de(salen):
    for im in salen:
        for k in TAMAÑOS:
            for g in GIROS:
                x = im.resize([round(v * k) for v in im.size], Image.BOX).rotate(g, Image.BICUBIC, expand=True)
                m = (np.asarray(x.getchannel("A")) > 127).astype(np.float32)
                yield cv2.GaussianBlur(plano(x), (3, 3), 0), np.dstack([m] * 3)


def revisar(personaje, ruta):
    salen, minimo = cabezas(personaje)
    modelos = list(modelos_de(salen))
    cs = list(cuadros(Path(ruta)))
    return [parecido(c, modelos) for c in cs], cs, minimo


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("personaje"), p.add_argument("hojas", nargs="+")
    a = p.parse_args()
    for h in a.hojas:
        r, cs, minimo = revisar(a.personaje, h)
        v = [x[0] for x in r]
        malos = [i for i, x in enumerate(v) if x < minimo]
        print(f"{Path(h).stem}: parecido {min(v):.2f} a {max(v):.2f}; flojos {len(malos)} de {len(v)}", "  <-- MAL" if len(malos) > len(v) * FLOJOS else "  bien")


if __name__ == "__main__":
    main()
