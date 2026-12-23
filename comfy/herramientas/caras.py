"""Le pregunta a Qwen3-VL (el que ya está instalado) si una cara está bien dibujada."""
import numpy as np
from PIL import Image
from scipy import ndimage

from comfy import correr, nodo
from tramo import caja_cuerpo, cuerpo

PREGUNTA = {
    "S": "How many clearly drawn eyes with a visible white part and dark pupil does the face have? Answer only with a number.",
    "SE": "How many clearly drawn eyes with a visible white part and dark pupil does the face have? Answer only with a number.",
    "E": "This is a pixel art head in side profile. Is there a clearly drawn eye, with a visible white part next to a dark pupil, on the face? Hair strands do not count as an eye. Answer only yes or no.",
}


def cabeza(cuadro, lado=640):
    """Recorta la cabeza de un cuadro RGBA y la amplía sin suavizar."""
    x0, y0, x1, y1 = map(int, caja_cuerpo(cuadro))
    alto = int((y1 - y0) * .36)
    # el centro es el de la cabeza: al correr va adelante del cuerpo
    xs = np.nonzero(cuerpo(cuadro)[y0:y0 + int((y1 - y0) * .15)])[1]
    cx = int(xs.min() + xs.max()) // 2
    r = cuadro.crop((cx - alto // 2, y0 - 2, cx - alto // 2 + alto, y0 - 2 + alto))
    fondo = Image.new("RGBA", r.size, (150, 165, 150, 255))
    fondo.alpha_composite(r)
    return fondo.convert("RGB").resize((lado, lado), Image.NEAREST)


def blanco_del_ojo(cuadro):
    """Dónde hay blanco pegado a algo oscuro y rodeado de piel. En una cara sin ojos no hay nada."""
    _, y0, _, y1 = map(int, caja_cuerpo(cuadro))
    a = np.asarray(cuadro)[y0:y0 + int((y1 - y0) * .3)]
    if cuadro.width > 256:   # un dibujo quieto: al tamaño de la celda
        a = a[::4, ::4]
    tono, tinte, luz = np.moveaxis(np.asarray(Image.fromarray(a[..., :3]).convert("HSV")).astype(int), -1, 0)
    opaco = a[..., 3] > 0
    piel = opaco & (tono < 28) & (tinte > 70) & (luz > 110)
    oscuro = ndimage.binary_dilation(opaco & (luz < 70), iterations=2)
    return opaco & (tinte < 75) & (luz > 150) & oscuro & (ndimage.uniform_filter(piel.astype(float), 9) > .25)


ESPALDA = "Is most of this character's back visible? Answer only yes or no."
CARA = "Is any part of this character's face (nose, eye, cheek or mouth) visible? Answer only yes or no."


def _entero(imagen):
    b = imagen.crop(imagen.getchannel("A").getbbox())
    b = b.resize((round(b.width * 900 / b.height), 900), Image.NEAREST)
    fondo = Image.new("RGBA", (960, 960), (238, 238, 238, 255))
    fondo.alpha_composite(b, ((960 - b.width) // 2, 30))
    return fondo.convert("RGB")


def bien_girado(vista, imagen):
    """De costado no se tiene que ver la espalda, y de espalda no se tiene que ver la cara."""
    espalda, cara = (r.startswith("yes") for r in preguntar([(ESPALDA, _entero(imagen)), (CARA, _entero(imagen))]))
    return espalda == (vista in ("NE", "N")) and not (vista == "N" and cara)


def lado_del_arma(imagen, arma):
    """De qué lado de la imagen está el arma: left o right."""
    fondo = Image.new("RGBA", imagen.size, (238, 238, 238, 255))
    fondo.alpha_composite(imagen)
    return preguntar([(f"Is the {arma} on the left side or on the right side of this image, relative to the person's body? Answer only left or right.", fondo.convert("RGB"))])[0]


def preguntar(casos):
    """casos: lista de (vista, cuadro RGBA) para mirar la cara, o (pregunta, imagen RGB). Devuelve los textos en orden."""
    def armar(n):
        g = {"clip": nodo("CLIPLoader", clip_name="qwen3vl_8b_int8_convrot.safetensors", type="qwen_image", device="default")}
        for i, (vista, _) in enumerate(casos):
            g[f"i{i}"] = nodo("LoadImage", image=n[f"c{i}"])
            g[f"t{i}"] = nodo("TextGenerateV2", clip=["clip", 0], prompt=PREGUNTA.get(vista, vista), max_length=12, sampling_mode="off", **{"images.image1": [f"i{i}", 0]})
            g[f"p{i}"] = nodo("PreviewAny", source=[f"t{i}", 0])
        return g
    _, textos = correr(armar, **{f"c{i}": cabeza(c) if v in PREGUNTA else c for i, (v, c) in enumerate(casos)})
    return [str(textos.get(f"p{i}", ["?"])[0]).strip().lower() for i in range(len(casos))]


def bien(vista, respuesta):
    return respuesta.startswith("yes") if vista == "E" else respuesta[:1] == "2"
