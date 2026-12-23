"""Texturas del piso, sin costura, en el estilo de los personajes: una por terreno. Las usa ground.gdshader. Ver LEEME.md."""
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

import hoja

R = Path(__file__).resolve().parents[1]
LADO = 512    # píxeles de la textura; en el juego cada uno mide 0,68 × 0,34
# qué se pide y hacia qué color se la lleva: el que ya tenía ese terreno, para que se siga reconociendo
PISOS = {
    "grass": ("damp dark jungle forest floor: short moss and grass with irregular patches of bare dark earth and scattered dry leaves", (62, 88, 48), .85),
    "tall_grass": ("dense tall jungle grass blades, darker green, many soft tufts", (44, 76, 42), .75),
    "dirt": ("a trodden jungle dirt path: plain brown earth with a few tiny pebbles and small cracks", (126, 95, 64), .65),
    "water": ("calm river water: plain deep blue-green with a few short thin lighter horizontal ripples", (36, 86, 110), .7),
    "thicket": ("an impenetrable thicket: overlapping big dark green jungle leaves and ferns with deep shadows between them", (20, 50, 34), .9),
}


def sin_costura(a):
    """Tapa los bordes con el centro de la misma textura, con un corte irregular y sin mezclar colores."""
    n = a.shape[0]
    otra = np.roll(a, (n // 2, n // 2), (0, 1))
    y, x = np.mgrid[:n, :n]
    borde = np.minimum(np.minimum(x, n - 1 - x), np.minimum(y, n - 1 - y)) / n
    ruido = ndimage.gaussian_filter(np.random.default_rng(3).random((n, n)), 5, mode="wrap")
    ruido = (ruido - ruido.mean()) / ruido.std() * .025
    return np.where((borde + ruido < .12)[..., None], otra, a)


def main():
    crudas, sale = R / "pisos" / "crudas", R.parent / "modules" / "world" / "view" / "ground"
    crudas.mkdir(parents=True, exist_ok=True)
    sale.mkdir(exist_ok=True)
    estilo = hoja.recortar(Image.open(R / "estilos" / "explorador-pixel-art.png"))
    for nombre, (pide, color, fuerza) in PISOS.items():
        cruda = crudas / f"{nombre}.png"
        if not cruda.exists():
            print("dibujando", nombre, flush=True)
            texto = (f"A flat ground texture for the same pixel art video game as the character in <image1>: {pide}. The character must NOT appear, it only shows the art style. "
                     "Seen straight from above, filling the whole image edge to edge, evenly spread, uniform lighting, low contrast, square chunky pixels, few flat colors. "
                     "No objects, no border, no perspective, no horizon, no text.")
            hoja.dibujar(texto, {"x": estilo}, 11, recorta=False).save(cruda)
        a = np.asarray(Image.open(cruda).convert("RGB").resize((LADO, LADO), Image.BOX), float)
        a -= ndimage.gaussian_filter(a, (60, 60, 0), mode="reflect")   # sin manchas grandes: se notaría que se repite
        a = sin_costura((a * fuerza + color).clip(0, 255).astype(np.uint8))
        Image.fromarray(a).quantize(24, Image.MEDIANCUT, kmeans=2, dither=Image.NONE).convert("RGB").save(sale / f"{nombre}.png", optimize=True)
        print("listo", nombre, flush=True)


if __name__ == "__main__":
    main()
