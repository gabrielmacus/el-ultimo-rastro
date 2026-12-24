"""De la imagen de un personaje a su hoja de sprites animada en 8 direcciones, sin intervención. Ver LEEME.md."""
import argparse
import json
import shutil
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import numpy as np
from PIL import Image

import caras
import cuatro_patas
import tamano
import tramo
from comfy import correr, nodo

sys.stdout.reconfigure(encoding="utf-8")
VISTAS = ["S", "SE", "E", "NE", "N"]
FILAS = ["S", "SE", "E", "NE", "N", "NW", "W", "SW"]
ESPEJO = {"SW": "SE", "W": "E", "NW": "NE"}
NOMBRE = {"S": "sur (frente)", "SE": "sureste (frente-costado)", "E": "este (costado)", "NE": "noreste (espalda-costado)",
          "N": "norte (espalda)", "NW": "noroeste, espejo de NE", "W": "oeste, espejo de E", "SW": "suroeste, espejo de SE"}
ARCHIVO = {"sur": "S", "sureste": "SE", "este": "E", "noreste": "NE", "norte": "N"}
GUIAS = Path(__file__).parent / "guias"  # el explorador en cada dirección: muestra la pose, no la ropa
INTENTOS = 3  # el primero y hasta 2 más, con otra semilla
ZURDO = False    # lleva el arma en la izquierda: dado vuelta, es el lado izquierdo de un diestro
ANIMAL = False   # cuatro patas: cambian los pedidos y los controles
MAGENTA = (255, 0, 255, 255)

CAMARA = {"S": "straight front view facing the viewer, face and both open eyes clearly drawn", "SE": "three-quarter front view facing down-right, face clearly drawn",
          "E": "side view facing right, side-profile face with one open eye clearly drawn", "NE": "three-quarter back view facing up-right, face hidden",
          "N": "straight back view facing away from the viewer, face hidden"}
MOVIMIENTOS = {"caminar": ("walks in place, like a video game walk cycle on a treadmill. The walk starts immediately and stays steady, continuous and evenly timed for the whole clip: "
                           "left leg forward, then right leg forward, over and over, knees bending clearly, feet lifting off the ground, arms swinging opposite to the legs"),
               "correr": ("runs in place, like a video game run cycle on a treadmill. A real athletic run with very long strides that starts immediately and stays steady, continuous and evenly timed for the whole clip: "
                          "the front leg reaches far forward, the back leg stretches far behind, the knees rise high, both feet are off the ground for a moment between steps, "
                          "torso leaning slightly forward, elbows bent, arms pumping opposite to the legs, everything worn on the head and back stays firmly in place"),
               "quieto": "stands in place in a calm idle loop, breathing slowly, chest and shoulders rising and falling, feet planted"}
# de qué vista sale cada una: las dos de atrás salen de la diagonal de atrás, que ya tiene la cámara buscada
# dónde se ve en pantalla la mano derecha
MANO = {"S": "left", "SE": "left", "E": "near", "NE": "right", "N": "right"}
ORIGEN = {"NE": ["SE"], "S": ["SE"], "E": ["NE", "SE"], "N": ["NE"]}


def con_arma(vista, arma):
    if not arma:
        return ""
    lado = {"left": "right", "right": "left", "near": "far"}[MANO[vista]] if ZURDO else MANO[vista]
    donde = f"the hand {'nearest to' if lado == 'near' else 'farthest from'} the viewer" if vista == "E" else f"the hand on the {lado} side of the image"
    return f" The character always holds one {arma} upright in the {'left' if ZURDO else 'right'} hand, which is {donde}; the other hand is empty."


def recortar(imagen):
    """Le saca el fondo a una imagen, si no viene ya transparente."""
    if imagen.mode == "RGBA" and imagen.getchannel("A").getextrema()[0] == 0:
        return imagen
    imagen = imagen.convert("RGB")
    def armar(n):
        return {"m": nodo("LoadBackgroundRemovalModel", bg_removal_name="birefnet.safetensors"), "i": nodo("LoadImage", image=n["x"]),
                "r": nodo("RemoveBackground", bg_removal_model=["m", 0], image=["i", 0], resolution=1024),
                "a": nodo("MaskToImage", mask=["r", 0]), "s": nodo("SaveImageWebsocket", images=["a", 0])}
    fotos, _ = correr(armar, x=imagen)
    alfa = fotos["s"][0].convert("L").resize(imagen.size).point(lambda v: 255 if v > 127 else 0)
    imagen.putalpha(alfa)
    return imagen


def girar(vista, vistas, semilla, arma, con_guia=False):
    """Dibuja al personaje desde otra dirección. Con guía, copia la pose y la cámara de un dibujo que ya está bien."""
    origenes = {o: vistas[o] for o in (cuatro_patas.ORIGEN if ANIMAL else ORIGEN)[vista]}
    texto = (f"Show the exact same pixel art character from <image1> in a new orientation, as another frame of the same game sprite sheet. New orientation: {CAMARA[vista]}. "
             "Keep identical: clothes, hair, everything worn or carried, body proportions, height and size in the image, colors, dark outline, lighting and square pixel size. "
             "The camera is only slightly raised, exactly the same mild camera height as <image1>. Neutral standing pose, feet at the same height as <image1>. "
             "Plain flat light gray background, no shadow, no text, only one character.")
    texto += con_arma(vista, arma) or " Arms at the sides."
    if ANIMAL:
        texto = cuatro_patas.texto_vista(vista) + (" The head and face are those of <image2>." if len(origenes) > 1 else "")
    elif con_guia:
        # el diseño sale de la vista que muestra lo mismo que se pide: la espalda o el frente
        origenes = {"diseño": vistas["NE" if vista == "N" and "NE" in vistas else "SE"], "guia": Image.open(GUIAS / f"{vista}.png").convert("RGBA")}
        texto = (f"Redraw the pixel art character of <image1> seen from the exact direction of the character in <image2>: {CAMARA[vista]}. Use <image2> only as a guide for body orientation, "
                 "camera angle, leg position and size; do not copy its clothes, hat, hair, skin, backpack or boots. Everything about the person comes from <image1>: same face, hair, skin tone, "
                 "clothes, ornaments, colors, brightness, dark outline and square pixel size. Neutral standing pose. Plain flat light gray background, no shadow, no text, only one character.")
        texto += con_arma(vista, arma) or " Arms at the sides."
    elif len(origenes) > 1:
        texto += " The face must match the face of <image2>."
    return dibujar(texto, origenes, semilla)


def dibujar(texto, origenes, semilla, recorta=True):
    """Un dibujo nuevo a partir de otros, que en el texto son <image1>, <image2>…"""
    refs = {}
    for o, dibujo in origenes.items():
        fondo = Image.new("RGBA", dibujo.size, (238, 238, 238, 255))
        fondo.alpha_composite(dibujo)
        refs[o] = fondo.convert("RGB").resize((1024, 1024), Image.NEAREST)
    def armar(n):
        g = {"u": nodo("UNETLoader", unet_name="qwen_image_2.1_int8_convrot.safetensors", weight_dtype="default"), "k": nodo("QwenImage21Cache", model=["u", 0], device="auto", dtype="default"),
             "c": nodo("CLIPLoader", clip_name="qwen3vl_8b_int8_convrot.safetensors", type="qwen_image", device="default"), "v": nodo("VAELoader", vae_name="qwen_image_2.1_vae_bf16.safetensors")}
        entradas = {}
        for i, o in enumerate(refs, 1):
            g[f"i{i}"] = nodo("LoadImage", image=n[o])
            entradas[f"images.image_{i}"] = [f"i{i}", 0]
        g["t"] = nodo("TextEncodeQwenImage21", clip=["c", 0], vae=["v", 0], prompt=texto, negative_prompt="", resolution=1024, **entradas)
        g["m"] = nodo("KSampler", model=["k", 0], positive=["t", 0], negative=["t", 1], latent_image=["t", 2], seed=semilla, steps=40, cfg=1, sampler_name="euler", scheduler="simple", denoise=1)
        g["d"] = nodo("VAEDecode", samples=["m", 0], vae=["v", 0])
        g["s"] = nodo("SaveImageWebsocket", images=["d", 0])
        return g
    fotos, _ = correr(armar, **refs)
    return recortar(fotos["s"][0]) if recorta else fotos["s"][0]


def filmar(vista, parado, accion, bucle, semilla, largo, pasos, lado, arma):
    """Hace el video y devuelve sus cuadros ya sin fondo."""
    base = Image.new("RGBA", parado.size, MAGENTA)
    if ANIMAL and tramo.CORRE:   # estirado ocupa más: se lo filma más chico, y en el juego se agranda lo mismo
        chico = parado.resize([round(k * cuatro_patas.AL_CORRER) for k in parado.size], Image.NEAREST)
        base.alpha_composite(chico, tuple((g - k) // 2 for g, k in zip(parado.size, chico.size)))
    else:
        base.alpha_composite(parado)
    texto = (f"The exact pixel art character from the reference image, in {CAMARA[vista]}, {accion}. The character never turns and never changes direction. "
             + ("The motion repeats without stopping. " if bucle else "The action happens once, starting right away, and ends in a still pose. ")
             + "The body stays centered in the frame and the same size. Same face, hair, clothes and carried things as the reference in every frame, same crisp square pixels and dark outline. "
             "Flat solid pure magenta background, no ground, no shadow, no effects. Fixed camera, no zoom, no pan, no rotation.")
    if ANIMAL:
        texto = cuatro_patas.texto_video(vista, accion, bucle)
    if arma:
        texto += con_arma(vista, arma) + f" The {arma} stays close to the body, keeps its length and never changes hands; that arm barely swings."
    def armar(n):
        return {"u0": nodo("UNETLoader", unet_name="minimax_h3_fl2va_pruned_int8_convrot.safetensors", weight_dtype="default"),
                # con su LoRA, 8 pasos se ven igual que 20
                "u": nodo("LoraLoaderModelOnly", lora_name="minimax_h3_fl2v_turbo_8step_v1.0_comfyui_bf16.safetensors", strength_model=1 if pasos < 20 else 0, model=["u0", 0]),
                "c": nodo("CLIPLoader", clip_name="qwen3vl_32b_minimax_h3_nvfp4_awq.safetensors", type="minimax", device="default"), "v": nodo("VAELoader", vae_name="minimax_h3_video_vae_int8_convrot.safetensors"),
                "b": nodo("LoadBackgroundRemovalModel", bg_removal_name="birefnet.safetensors"), "i": nodo("LoadImage", image=n["x"]),
                "h": nodo("MiniMaxH3ImageToVideo", clip=["c", 0], vae=["v", 0], prompt=texto, width=lado, height=lado, length=largo, first_frame=["i", 0]),
                "n": nodo("RandomNoise", noise_seed=semilla), "g": nodo("BasicGuider", model=["u", 0], conditioning=["h", 0]), "k": nodo("KSamplerSelect", sampler_name="res_multistep"),
                "e": nodo("BasicScheduler", model=["u", 0], scheduler="simple", steps=pasos, denoise=1),
                "s": nodo("SamplerCustomAdvanced", noise=["n", 0], guider=["g", 0], sampler=["k", 0], sigmas=["e", 0], latent_image=["h", 1]), "d": nodo("VAEDecode", samples=["s", 0], vae=["v", 0]),
                "r": nodo("RemoveBackground", bg_removal_model=["b", 0], image=["d", 0], resolution=1024), "z": nodo("InvertMask", mask=["r", 0]), "w": nodo("GrowMask", mask=["z", 0], expand=2, tapered_corners=True),
                "a": nodo("MaskToImage", mask=["w", 0]), "color": nodo("SaveImageWebsocket", images=["d", 0]), "fondo": nodo("SaveImageWebsocket", images=["a", 0])}
    fotos, _ = correr(armar, x=base.convert("RGB").resize((lado, lado), Image.NEAREST))
    cuadros = []
    for color, fondo in zip(fotos["color"], fotos["fondo"], strict=True):
        c = color.convert("RGB")
        c.putalpha(fondo.convert("L").point(lambda v: 255 - v))
        cuadros.append(c)
    return cuadros


def guardar_video(cuadros, ruta):
    cuadros[0].save(ruta, save_all=True, append_images=cuadros[1:], lossless=True, quality=0, method=0, duration=42, loop=0)


def leer_video(ruta):
    im = Image.open(ruta)
    cuadros = []
    for i in range(im.n_frames):
        im.seek(i)
        cuadros.append(im.convert("RGBA"))
    return cuadros


def elegido(carpeta, vista):
    """El video del intento que quedó en la hoja, según el informe de esa corrida."""
    informe = carpeta.parent / "informe.json"
    n = 1
    if informe.exists():
        n = json.loads(informe.read_text(encoding="utf-8"))["direcciones"].get(vista, {}).get("intento", 1)
    otro = carpeta / f"{vista}-intento{n}.webp"
    return otro if otro.exists() else carpeta / f"{vista}.webp"


def queja(problemas):
    """De qué se queja, sin los números: para saber si dos intentos tienen lo mismo."""
    return {"".join(x for x in p.split("(")[0].split("[")[0] if not x.isdigit()).strip() for p in problemas}


def animar(cuadros, vista, bucle, n, arma=""):
    """Del video a las celdas, con la lista de problemas."""
    idx, medidas = (cuatro_patas if ANIMAL else tramo).elegir(cuadros, vista, n, bucle)
    if idx is None:
        return None, medidas, [medidas["error"]]
    if ANIMAL:
        celdas, mas = cuatro_patas.a_celdas(cuadros, idx, vista)
        medidas |= mas
        return celdas, medidas, cuatro_patas.problemas(celdas, medidas, bucle)
    celdas, mas = tramo.a_celdas(cuadros, idx, cuadros[0], bucle)
    medidas |= mas
    return celdas, medidas, tramo.problemas(celdas, medidas, bucle, bool(arma))


def erguido(celda):
    """Agachado o caído la cara queda tapada: ahí no se la puede juzgar."""
    _, y0, _, y1 = tramo.caja_cuerpo(celda)
    return y1 - y0 > tramo.ALTO * .88


def revisar_caras(hechas):
    """Agrega como problema las caras mal dibujadas. De espalda no hay cara que mirar."""
    casos = [(v, i, c) for v, h in hechas.items() if v in caras.PREGUNTA and h["celdas"] for i, c in enumerate(h["celdas"]) if erguido(c)]
    if casos:
        dicho = caras.preguntar([(v, c) for v, _, c in casos])
        for (v, i, _), r in zip(casos, dicho):
            if not caras.bien(v, r) and not caras.blanco_del_ojo(hechas[v]["celdas"][i]).any():   # tienen que coincidir los dos
                hechas[v]["caras_mal"].append(i + 1)
        for v, h in hechas.items():
            if h["caras_mal"]:
                h["problemas"].append(f"cara mal dibujada en los cuadros {h['caras_mal']}")


def bucle_webp(filas, columnas, ruta, fps):
    """Animación con varias direcciones lado a lado, al doble de tamaño."""
    n, alto = len(filas[0]), -(-len(filas) // columnas)
    salida = []
    for i in range(n):
        lienzo = Image.new("RGBA", (columnas * tramo.CELDA, alto * tramo.CELDA))
        for k, f in enumerate(filas):
            lienzo.paste(f[i], (k % columnas * tramo.CELDA, k // columnas * tramo.CELDA))
        salida.append(lienzo if len(filas) > 1 else lienzo.resize((512, 512), Image.NEAREST))
    salida[0].save(ruta, save_all=True, append_images=salida[1:], lossless=True, duration=round(1000 / fps), loop=0, disposal=2)


def armar_hoja(hechas, bucle, n, carpeta, fps):
    vistas = [v for v in VISTAS if hechas.get(v, {}).get("celdas")]
    todas = np.concatenate([np.asarray(c).reshape(-1, 4) for v in vistas for c in hechas[v]["celdas"]])
    opacos = todas[todas[:, 3] > 0][:, :3]
    # los colores raros (el blanco de los ojos) pesan más de lo que ocupan, o la paleta los promedia
    colores, veces = np.unique(opacos // 4 * 4 + 2, axis=0, return_counts=True)
    muestra = np.repeat(colores, np.ceil(veces ** .4).astype(int), axis=0).astype(np.uint8)
    paleta = Image.fromarray(muestra[None]).quantize(255, Image.MEDIANCUT, kmeans=3)
    filas = {}
    for v in vistas:  # una sola paleta para todas: los colores no cambian al girar
        filas[v] = []
        for c in hechas[v]["celdas"]:
            q = c.convert("RGB").quantize(palette=paleta, dither=Image.NONE).convert("RGB")
            q.putalpha(c.getchannel("A"))
            filas[v].append(Image.composite(q, Image.new("RGBA", q.size), c.getchannel("A")))
    for v, origen in ESPEJO.items():
        if origen in filas:
            f = [c.transpose(Image.FLIP_LEFT_RIGHT) for c in filas[origen]]
            # al espejar, la pierna izquierda pasa a ser la derecha: medio ciclo después vuelve a ser la izquierda
            filas[v] = f[n // 2:] + f[:n // 2] if bucle else f
    orden = [v for v in FILAS if v in filas]
    hoja = Image.new("RGBA", (n * tramo.CELDA, len(orden) * tramo.CELDA))
    for y, v in enumerate(orden):
        tira = Image.new("RGBA", (n * tramo.CELDA, tramo.CELDA))
        for x, c in enumerate(filas[v]):
            tira.paste(c, (x * tramo.CELDA, 0))
        tira.save(carpeta / f"{y + 1}-{v}-tira.png")
        hoja.paste(tira, (0, y * tramo.CELDA))
        bucle_webp([filas[v]], 1, carpeta / f"{y + 1}-{v}.webp", fps)
    hoja.save(carpeta / "hoja.png")
    bucle_webp([filas[v] for v in orden], min(4, len(orden)), carpeta / "vista-todas.webp", fps)
    texto = [f"hoja.png: {len(orden)} filas x {n} columnas, celdas de {tramo.CELDA} x {tramo.CELDA}, {fps} cuadros por segundo.", "Filas, de arriba hacia abajo:"]
    texto += [f"{y + 1}. {v}: {NOMBRE[v]}" for y, v in enumerate(orden)]
    if bucle:
        texto.append(f"Todas arrancan con la misma {'pata delantera' if ANIMAL else 'pierna'} (la izquierda), también las espejadas.")
    (carpeta / "orden-de-filas.txt").write_text("\n".join(texto) + "\n", encoding="utf-8")
    # lo único que hay que mirar: los cuadros finales, y abajo las caras ampliadas
    con_cara = [v for v in vistas if v in caras.PREGUNTA and not ANIMAL]
    fondo = Image.new("RGBA", (n * tramo.CELDA, (len(vistas) + len(con_cara)) * tramo.CELDA), (110, 130, 105, 255))
    for y, v in enumerate(vistas):
        for x, c in enumerate(filas[v]):
            fondo.alpha_composite(c, (x * tramo.CELDA, y * tramo.CELDA))
    for y, v in enumerate(con_cara, len(vistas)):
        for x, c in enumerate(filas[v]):
            fondo.paste(caras.cabeza(c, tramo.CELDA - 4), (x * tramo.CELDA + 2, y * tramo.CELDA + 2))
    fondo.convert("RGB").save(carpeta / "revision.png")


def main():
    global ANIMAL, ZURDO
    p = argparse.ArgumentParser(description="De la imagen de un personaje a su hoja animada en 8 direcciones.")
    p.add_argument("--personaje", type=Path, help="imagen del personaje, mirando en diagonal hacia abajo a la derecha")
    p.add_argument("--vistas", type=Path, help="carpeta con las direcciones ya dibujadas (…-sur.png, …-sureste.png…): no las vuelve a generar")
    p.add_argument("--desde", type=Path, help="carpeta 'intermedios' de otra corrida: usa esos videos en vez de generarlos")
    p.add_argument("--rehacer", default="", help="con --desde: direcciones a dibujar y filmar de nuevo (E,N); las demás se reutilizan")
    p.add_argument("--movimiento", default="caminar", help=f"{', '.join(MOVIMIENTOS)}, o la acción descripta en inglés")
    p.add_argument("--tipo", choices=["bucle", "unica"], default="bucle")
    p.add_argument("--direcciones", default=",".join(VISTAS), help="las otras tres salen espejadas")
    p.add_argument("--salida", type=Path, required=True)
    p.add_argument("--arma", default="", help="lo que lleva en la mano derecha, en inglés (wooden spear)")
    p.add_argument("--zurdo", action="store_true", help="las vistas de --vistas lo tienen en la izquierda: sus espejos son el lado que falta de un diestro")
    p.add_argument("--patas", type=int, choices=[2, 4], default=2, help="4 = animal de cuatro patas")
    p.add_argument("--retoque", default="", help="antes de empezar, corregir el personaje: qué cambiar, en inglés")
    p.add_argument("--solo-vistas", action="store_true", help="dibujar las direcciones y no filmar, para mirarlas antes")
    p.add_argument("--alto", type=int, default=tramo.ALTO, help="alto del cuerpo en la celda, sin contar plumas ni armas")
    p.add_argument("--cuadros", type=int, default=10)
    p.add_argument("--lento", action="store_true", help="camina tan despacio que una vuelta entera ocupa casi todo el video")
    p.add_argument("--fps", type=int, default=12)
    p.add_argument("--intentos", type=int, default=INTENTOS, help="cuántas veces filmar cada dirección si no pasa el control")
    p.add_argument("--semilla", type=int, default=7)
    p.add_argument("--largo", type=int, default=73, help="cuadros del video (17k+5)")
    p.add_argument("--pasos", type=int, default=8)
    p.add_argument("--lado", type=int, default=768)
    a = p.parse_args()
    tramo.ALTO = a.alto
    ANIMAL, ZURDO = a.patas == 4, a.zurdo
    tramo.CORRE, tramo.LENTO = a.movimiento == "correr", a.lento
    pedidas = [v for v in VISTAS if v in a.direcciones.upper().split(",")]
    if not pedidas or not (a.personaje or a.vistas or a.desde):
        p.error("falta --personaje, --vistas o --desde, o ninguna dirección es válida (S,SE,E,NE,N)")
    rehacer = [v for v in pedidas if v in a.rehacer.upper().split(",")]
    if a.salida.exists() and any(a.salida.iterdir()):
        p.error(f"{a.salida} ya tiene archivos: elegí otra carpeta, así no se pisa nada")
    bucle, accion = a.tipo == "bucle", (cuatro_patas if ANIMAL else sys.modules[__name__]).MOVIMIENTOS.get(a.movimiento, a.movimiento)
    inter = a.salida / "intermedios"
    inter.mkdir(parents=True, exist_ok=True)
    informe = {"vistas": {}, "direcciones": {}}

    vistas = {}
    if rehacer or a.vistas or not a.desde:
        if a.vistas or a.desde:
            for f in (a.vistas or a.desde).glob("*.png"):
                v = f.stem.split("-")[-1]
                v = ARCHIVO.get(v.lower(), v.upper())
                if v in VISTAS and v not in rehacer:
                    vistas[v] = recortar(Image.open(f))
        if a.personaje:
            if "SE" not in vistas and a.retoque:
                print("retocando el personaje", flush=True)
                vistas["SE"] = dibujar(f"The exact same pixel art character from <image1>, same pose, same orientation, same size and same position in the image. Change only this: {a.retoque}. "
                                       "Keep everything else identical. Plain flat light gray background, no shadow, no text.", {"x": recortar(Image.open(a.personaje))}, a.semilla)
            vistas.setdefault("SE", recortar(Image.open(a.personaje)))
            vistas["SE"].save(inter / "vista-SE.png")
        necesarias = set(rehacer if a.desde else pedidas)
        for v in ("N", "E"):
            if v in necesarias and v not in vistas:
                necesarias.add("NE")
        for v in ["NE", "S", "E", "N"]:
            if v in necesarias and v not in vistas:
                if "SE" not in vistas:
                    p.error(f"para dibujar {v} hace falta --personaje")
                x0, y0, x1, y1 = tramo.caja_cuerpo(vistas["SE"])
                alto = (y1 - y0) / vistas["SE"].height
                mejor = None
                for i in range(INTENTOS if ANIMAL else INTENTOS + 1):   # no hay guía para animales
                    con_guia = i == INTENTOS
                    print(f"dibujando {v}, intento {i + 1}{' con guía' if con_guia else ''}", flush=True)
                    nueva = girar(v, vistas, a.semilla + i, a.arma, con_guia)
                    nueva.save(inter / f"prueba{i + 1}-{v}.png")
                    if ANIMAL:
                        malos = cuatro_patas.mal_girado(v, nueva) + tramo.sin_girar(v, nueva, vistas) + tramo.mal_color(nueva, vistas["SE"])
                        print("  " + ("bien" if not malos else "; ".join(malos)), flush=True)
                        if mejor is None or len(malos) < len(mejor[1]):
                            mejor = nueva, malos
                            informe["vistas"][v] = {"intento": i + 1, "problemas": malos}
                        if not malos:
                            break
                        continue
                    b = tramo.caja_cuerpo(nueva)
                    dif = (b[3] - b[1]) / nueva.height / alto
                    malos = [] if .85 <= dif <= 1.15 else [f"alto {dif:.2f} veces el original"]
                    if v in caras.PREGUNTA and not caras.bien(v, caras.preguntar([(v, nueva)])[0]) and not caras.blanco_del_ojo(nueva).any():
                        malos.append("cara mal dibujada")
                    if not caras.bien_girado(v, nueva):
                        malos.append("no mira para donde debe")
                    malos += tramo.sin_girar(v, nueva, vistas) + tramo.mal_color(nueva, vistas["SE"])
                    if a.arma and v != "E" and MANO[v] not in caras.lado_del_arma(nueva, a.arma):
                        malos.append("el arma está en la otra mano")
                    print("  " + ("bien" if not malos else "; ".join(malos)), flush=True)
                    if mejor is None or len(malos) < len(mejor[1]):
                        mejor = nueva, malos
                        informe["vistas"][v] = {"intento": i + 1, "problemas": malos}
                    if not malos:
                        break
                vistas[v] = nueva = mejor[0]
                if mejor[1]:
                    print(f"  {v} REVISAR: {'; '.join(mejor[1])}")
                nueva.save(inter / f"vista-{v}.png")

    if a.solo_vistas:
        (a.salida / "informe.json").write_text(json.dumps(informe, ensure_ascii=False, indent=1), encoding="utf-8")
        print("Listo: direcciones quietas en", inter)
        return
    hechas, faltan, quejas, dudas = {}, pedidas, {}, set()
    for v in [v for v, x in informe["vistas"].items() if x["problemas"] and v in pedidas]:  # filmar un dibujo malo es tirar placa
        hechas[v] = {"celdas": None, "medidas": {}, "problemas": ["el dibujo quieto no pasó: " + "; ".join(informe["vistas"][v]["problemas"])], "caras_mal": [], "intento": 0}
    faltan = [v for v in pedidas if v not in hechas]
    for i in range(1 if a.desde and not rehacer else a.intentos):
        nuevas, videos = {}, {}
        if a.desde and i == 0:
            listas = [v for v in faltan if v not in rehacer]
            with ThreadPoolExecutor(5) as e:
                videos = dict(zip(listas, e.map(lambda v: leer_video(elegido(a.desde, v)), listas)))
            for v in listas if rehacer else []:  # la carpeta nueva queda completa
                shutil.copy(elegido(a.desde, v), inter / f"{v}.webp")
        if rehacer or not a.desde:
            for v in [v for v in faltan if v not in videos]:
                print(f"filmando {v}, intento {i + 1}", flush=True)
                videos[v] = filmar(v, vistas[v], accion, bucle, a.semilla + 1000 * i, a.largo, a.pasos, a.lado, a.arma)
                guardar_video(videos[v], inter / (f"{v}.webp" if i == 0 else f"{v}-intento{i + 1}.webp"))
        with ThreadPoolExecutor(5) as e:
            for v, (celdas, medidas, malos) in zip(faltan, e.map(lambda v: animar(videos[v], v, bucle, a.cuadros, a.arma), faltan)):
                nuevas[v] = {"celdas": celdas, "medidas": medidas, "problemas": malos, "caras_mal": [], "intento": i + 1}
        if ANIMAL:
            cuatro_patas.revisar_giro(nuevas, vistas)
        else:
            revisar_caras(nuevas)
        for v, h in nuevas.items():   # otra toma con la misma queja: o lo dibuja siempre así o el control se equivoca. Que lo mire alguien
            quejas.setdefault(v, []).append(queja(h["problemas"]))
            if any(set.intersection(x, y) for k, x in enumerate(quejas[v]) for y in quejas[v][:k]):
                dudas.add(v)
        for v, h in nuevas.items():  # nos quedamos con el mejor intento
            if v not in hechas or hechas[v]["celdas"] is None or (h["celdas"] and len(h["problemas"]) < len(hechas[v]["problemas"])):
                hechas[v] = h
        faltan = [v for v in faltan if hechas[v]["problemas"] and v not in dudas and (not a.desde or v in rehacer)]
        if not faltan:
            break

    if not any(h["celdas"] for h in hechas.values()):
        sys.exit("ninguna dirección salió: " + str({v: h["problemas"] for v, h in hechas.items()}))
    con_celdas = {v: h["celdas"] for v, h in hechas.items() if h["celdas"]}
    if bucle and len(con_celdas) == len(VISTAS):   # todas las direcciones, del mismo tamaño
        parejas, cambia = tamano.emparejar(con_celdas, ANIMAL, (128, cuatro_patas.PISO_CENTRO if ANIMAL else tramo.PISO), tramo.CORRE)
        for v, k in cambia.items():
            print(f"{v}: medía {1 / k:.2f} de lo común, corregido", flush=True)
            hechas[v]["medidas"]["tamaño_corregido"] = round(k, 2)
        for v in parejas:
            hechas[v]["celdas"] = parejas[v]
        for v, x in tamano.indices(tamano.medidas(parejas, ANIMAL)[0], ANIMAL, tramo.CORRE).items():
            if abs(x - 1) > (tamano.MARGEN_CORRER if tramo.CORRE else tamano.MARGEN):   # no era solo el tamaño
                hechas[v]["problemas"].append(f"mide {x:.2f} de lo común aun corregido: son las proporciones, hay que dibujarla de nuevo")
    armar_hoja(hechas, bucle, a.cuadros, a.salida, a.fps)
    informe["direcciones"] = {v: {k: h[k] for k in ("intento", "medidas", "problemas")} | {"estado": "bien" if not h["problemas"] else "duda" if v in dudas else "mal"} for v, h in hechas.items()}
    (a.salida / "informe.json").write_text(json.dumps(informe, ensure_ascii=False, indent=1), encoding="utf-8")
    for v, h in hechas.items():
        print(v, ("DUDA: " if v in dudas else "REVISAR: ") + "; ".join(h["problemas"]) if h["problemas"] else "bien", h["medidas"])
    print("Listo:", a.salida / "revision.png")
    sys.exit(2 if any(h["problemas"] for h in hechas.values()) else 0)


if __name__ == "__main__":
    main()
