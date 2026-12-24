"""Una acción con desplazamiento, filmada de verdad: empieza parado en un lugar del cuadro y termina parado en otro. Así cada
apoyo cae donde corresponde. Después, accion.py la mide.

    filmar_accion.py <dibujo quieto, de costado> <salida.webp> "<qué hace, en inglés>" [--quien "young explorer man"]
        [--desde .27] [--hasta .66] [--cuerpo 400] [--semilla 7] [--largo 73] [--libre] [--final <dibujo>]

--desde y --hasta: dónde está parado al empezar y al terminar, de 0 (izquierda) a 1 (derecha). Si son iguales, no se traslada.
--cuerpo: su lado más largo, en píxeles del video.
--libre: no vuelve a la pose del principio.
--vista: cómo se lo ve, si no es de costado hacia la derecha. --agrandar: cuánto agrandar el dibujo final, si salió más chico.
--final: termina en este otro dibujo, hecho al mismo tamaño que el primero (tirado en el piso).
"""
import argparse
import time

from PIL import Image

import hoja
from comfy import correr, nodo

ALTO, PISO = 768, 640


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("dibujo"), p.add_argument("salida"), p.add_argument("accion")
    p.add_argument("--desde", type=float, default=.27), p.add_argument("--hasta", type=float, default=.66)
    p.add_argument("--semilla", type=int, default=7), p.add_argument("--largo", type=int, default=73)
    p.add_argument("--quien", default="animal"), p.add_argument("--cuerpo", type=int, default=400), p.add_argument("--libre", action="store_true"), p.add_argument("--final"), p.add_argument("--agrandar", type=float, default=1), p.add_argument("--vista", default="pure side view facing right")
    a = p.parse_args()
    ancho = 1344 if a.desde != a.hasta else 768
    pies = "Paws" if a.quien == "animal" else "Feet"
    recorte = lambda ruta: (i := Image.open(ruta).convert("RGBA")).crop(i.getchannel("A").getbbox())
    d = recorte(a.dibujo)
    escala = a.cuerpo / max(d.size)

    def al_tamano(i, por=1):
        i = i.resize([round(v * escala * por) for v in i.size], Image.BOX)
        i.putalpha(i.getchannel("A").point(lambda v: 255 if v > 127 else 0))
        return i
    d = al_tamano(d)
    ultimo = al_tamano(recorte(a.final), a.agrandar) if a.final else d

    def en(x, d):
        c = Image.new("RGBA", (ancho, ALTO), hoja.MAGENTA)
        c.alpha_composite(d, (round(ancho * x - d.width / 2), PISO - d.height))
        return c.convert("RGB")
    texto = (f"The exact pixel art {a.quien} from the reference image, seen in {a.vista}. {a.accion} {pies} on the ground never slide: the body only moves across the image while it is in the air or stepping. "
             "Always facing the same way, never turning around. " + ("Always exactly four legs. Same head, fur, markings and size" if a.quien == "animal" else "Always exactly two arms and two legs. Same face, clothes, hands, weapon and size")
             + " as the reference in every frame, same crisp square pixels and thick dark outline, no motion blur. "
             "Flat solid pure magenta background, no ground, no shadow, no effects, no dust, no light trails. Fixed camera, no zoom, no pan, no rotation.")

    def armar(n):
        return {"u": nodo("UNETLoader", unet_name="minimax_h3_fl2va_pruned_int8_convrot.safetensors", weight_dtype="default"),
                "c": nodo("CLIPLoader", clip_name="qwen3vl_32b_minimax_h3_nvfp4_awq.safetensors", type="minimax", device="default"), "v": nodo("VAELoader", vae_name="minimax_h3_video_vae_int8_convrot.safetensors"),
                "b": nodo("LoadBackgroundRemovalModel", bg_removal_name="birefnet.safetensors"), "i": nodo("LoadImage", image=n["x"]), "j": nodo("LoadImage", image=n["y"]),
                "h": nodo("MiniMaxH3ImageToVideo", clip=["c", 0], vae=["v", 0], prompt=texto, width=ancho, height=ALTO, length=a.largo, first_frame=["i", 0], **({} if a.libre else {"last_frame": ["j", 0]})),
                "n": nodo("RandomNoise", noise_seed=a.semilla), "g": nodo("BasicGuider", model=["u", 0], conditioning=["h", 0]), "k": nodo("KSamplerSelect", sampler_name="res_multistep"),
                "e": nodo("BasicScheduler", model=["u", 0], scheduler="simple", steps=20, denoise=1),
                "s": nodo("SamplerCustomAdvanced", noise=["n", 0], guider=["g", 0], sampler=["k", 0], sigmas=["e", 0], latent_image=["h", 1]), "d": nodo("VAEDecode", samples=["s", 0], vae=["v", 0]),
                "r": nodo("RemoveBackground", bg_removal_model=["b", 0], image=["d", 0], resolution=1024), "z": nodo("InvertMask", mask=["r", 0]), "w": nodo("GrowMask", mask=["z", 0], expand=2, tapered_corners=True),
                "a": nodo("MaskToImage", mask=["w", 0]), "color": nodo("SaveImageWebsocket", images=["d", 0]), "fondo": nodo("SaveImageWebsocket", images=["a", 0])}
    t = time.time()
    fotos, _ = correr(armar, x=en(a.desde, d), y=en(a.hasta, ultimo))
    cuadros = []
    for color, fondo in zip(fotos["color"], fotos["fondo"], strict=True):
        c = color.convert("RGB")
        c.putalpha(fondo.convert("L").point(lambda v: 255 - v))
        cuadros.append(c)
    hoja.guardar_video(cuadros, a.salida)
    print(f"{a.salida}: {time.time() - t:.0f} s de placa, {len(cuadros)} cuadros", flush=True)


if __name__ == "__main__":
    main()
