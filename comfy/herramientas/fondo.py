"""Un fondo de pelea: 1344 x 768, con el horizonte a 318 y dos lugares claros donde paran los que pelean, que se copian de una guía.

    fondo.py <guía.png> <estilo.png> <salida.png> <semilla> "<qué lugar es, en inglés>" [--gastar]
"""
import sys

import numpy as np
from PIL import Image
from scipy import ndimage

from comfy import correr, nodo


# Dónde paran: centro, medio ancho y medio alto. El modelo los dibuja como óvalos calcados
CLAROS = ((979, 417, 226, 62, -500), (343, 540, 211, 56, 500))   # el último: a cuántos píxeles hay piso igual, sin claro


def gastar(im, cuanto=1.3):
    """Cambia cada óvalo por piso de al lado, que se aclara de a poco hacia el medio: gastado de tanto pisarlo, sin borde."""
    a = np.asarray(im).astype(float)
    sale = a.copy()
    y, x = np.mgrid[:a.shape[0], :a.shape[1]]
    azar = np.kron(np.random.default_rng(2).random((a.shape[0] // 4 + 1, a.shape[1] // 4 + 1)), np.ones((4, 4)))[:a.shape[0], :a.shape[1]]
    azar = ndimage.gaussian_filter(azar, 8)
    azar = (azar - azar.mean()) / azar.std()
    for cx, cy, rx, ry, corre in CLAROS:
        lejos = np.hypot((x - cx) / rx, (y - cy) / ry)
        sale = np.where((lejos < 1.12)[..., None], np.roll(a, -corre, 1), sale)
        luz = np.clip((1.3 + .1 * azar - lejos) / .8, 0, 1)
        sale *= (1 + (cuanto - 1) * (np.floor(luz * 8) / 8))[..., None]
    return Image.fromarray(sale.clip(0, 255).astype(np.uint8))


def main():
    guia, estilo = (Image.open(r).convert("RGB") for r in sys.argv[1:3])
    guia = guia.resize((1344, 768))
    texto = ("Redraw the scene of <image1> as finished detailed pixel art for an adventure game battle background, in the exact art style, colors and square pixels of <image2>. Keep the layout of <image1>: straight horizon line where the "
             f"floor meets the wall at the same height, camera low and from the front. {sys.argv[5]} "
             "The floor in the middle is empty, flat and calm so that characters can stand on it. No characters, no animals, no people, no text, no user interface.")

    def armar(n):
        g = {"u": nodo("UNETLoader", unet_name="qwen_image_2.1_int8_convrot.safetensors", weight_dtype="default"), "k": nodo("QwenImage21Cache", model=["u", 0], device="auto", dtype="default"),
             "c": nodo("CLIPLoader", clip_name="qwen3vl_8b_int8_convrot.safetensors", type="qwen_image", device="default"), "v": nodo("VAELoader", vae_name="qwen_image_2.1_vae_bf16.safetensors"),
             "a": nodo("LoadImage", image=n["a"]), "b": nodo("LoadImage", image=n["b"])}
        g["t"] = nodo("TextEncodeQwenImage21", clip=["c", 0], vae=["v", 0], prompt=texto, negative_prompt="", resolution=1024, **{"images.image_1": ["a", 0], "images.image_2": ["b", 0]})
        g["m"] = nodo("KSampler", model=["k", 0], positive=["t", 0], negative=["t", 1], latent_image=["t", 2], seed=int(sys.argv[4]), steps=40, cfg=1, sampler_name="euler", scheduler="simple", denoise=1)
        g["d"] = nodo("VAEDecode", samples=["m", 0], vae=["v", 0])
        g["s"] = nodo("SaveImageWebsocket", images=["d", 0])
        return g

    im = correr(armar, a=guia, b=estilo)[0]["s"][0].convert("RGB")
    if "--gastar" in sys.argv:
        im = gastar(im)
    im.save(sys.argv[3])
    print(sys.argv[3], im.size)


if __name__ == "__main__":
    main()
