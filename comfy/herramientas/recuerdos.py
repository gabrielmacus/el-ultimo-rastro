"""Los recuerdos de la planta: dibujos a tinta en una hoja del cuaderno, como los haría el explorador. Van en modules/journey/view/memories/.

    recuerdos.py <carpeta> [semilla] [cuál]...
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

from comfy import correr, nodo

ANCHO, ALTO = 1344, 640
PLANTA = "one same strange plant: a round glowing bulb with a small slit like a closed eye, held up by thick twisted dark roots"
GENTE = "small simple human silhouettes in plain long tunics, faces not visible, no feathers, no weapons"
CUALES = {
    "the_seed": "a dark cave drawn with dense hatching; in the middle, on the ground, one tiny glowing seed with a single small sprout, and one kneeling person in a plain long tunic, bareheaded, long dark hair, pouring water on it from cupped hands; no hat, no backpack.",
    "the_voice": f"in the middle, {PLANTA}, as tall as a child; around it six {GENTE}, dancing in a circle with raised arms; baskets of fruit on the ground.",
    "the_hunger": f"in the middle, {PLANTA}, twice as tall as a person, its roots spreading wide; at its foot one kneeling person offering an open hand, with a thin root wrapped around the arm; far away on the right, two people walking away with their backs turned.",
    "the_search": f"a huge dark chamber of stone blocks drawn with dense hatching; in the middle, {PLANTA}, very large, completely alone; its long roots go through the cracks of the walls towards both sides of the page. No people at all.",
    "the_call": f"{PLANTA}, enormous, filling the center of the page, its bulb smooth, with one single slit in the very middle, now half open like one eye that looks at the viewer, and nothing else on it; in front of it, very small and seen from behind, one lone traveler with a wide-brimmed hat and a backpack.",
}


def hoja():
    """El papel: del color del cuaderno, con sus manchas."""
    azar = np.random.default_rng(9)
    grano = ndimage.gaussian_filter(azar.random((ALTO // 4, ANCHO // 4)), 9)
    grano = (grano - grano.mean()) / grano.std()
    a = np.array((214, 190, 146)) + np.kron(grano, np.ones((4, 4)))[..., None] * 5
    return Image.fromarray(a.clip(0, 255).astype(np.uint8))


def dibujar(que, semilla, color="The only other color: a faint green tint in the glowing parts of the plant."):
    texto = (f"On the exact old paper sheet of <image1>, a finished drawing from an explorer's field notebook: {que} "
             f"Only dark brown ink and thin sepia wash on the paper, fine hatching, loose confident hand-drawn lines, in chunky pixel art with visible square pixels. {color} "
             "Wide horizontal composition, centered, with empty paper around it. No text, no letters, no numbers, no frame, no page border, no hands holding the sheet.")

    def armar(n):
        g = {"u": nodo("UNETLoader", unet_name="qwen_image_2.1_int8_convrot.safetensors", weight_dtype="default"), "k": nodo("QwenImage21Cache", model=["u", 0], device="auto", dtype="default"),
             "c": nodo("CLIPLoader", clip_name="qwen3vl_8b_int8_convrot.safetensors", type="qwen_image", device="default"), "v": nodo("VAELoader", vae_name="qwen_image_2.1_vae_bf16.safetensors"),
             "a": nodo("LoadImage", image=n["a"])}
        g["t"] = nodo("TextEncodeQwenImage21", clip=["c", 0], vae=["v", 0], prompt=texto, negative_prompt="", resolution=1024, **{"images.image_1": ["a", 0]})
        g["m"] = nodo("KSampler", model=["k", 0], positive=["t", 0], negative=["t", 1], latent_image=["t", 2], seed=semilla, steps=40, cfg=1, sampler_name="euler", scheduler="simple", denoise=1)
        g["d"] = nodo("VAEDecode", samples=["m", 0], vae=["v", 0])
        g["s"] = nodo("SaveImageWebsocket", images=["d", 0])
        return g
    return correr(armar, a=hoja())[0]["s"][0].convert("RGB")


if __name__ == "__main__":
    carpeta, semilla = Path(sys.argv[1]), int(sys.argv[2]) if len(sys.argv) > 2 else 7
    carpeta.mkdir(parents=True, exist_ok=True)
    for cual in sys.argv[3:] or CUALES:
        dibujar(CUALES[cual], semilla).save(carpeta / f"{cual}-{semilla}.png")
        print(cual, flush=True)
