# pose_clave.py <salida> <hoja> <cuadro> "<qué hace>" semilla... : una pose clave: la postura de un cuadro, dibujada de nuevo con el diseño aprobado
import re, sys, time
sys.path.insert(0, "comfy/herramientas")
from PIL import Image
import hoja
salida, h, k, que = sys.argv[1:5]
t = open(f"modules/encounters/view/sheets/{h}_action.tres", encoding="utf-8").read()
c, r = (int(re.search(rf"{x} = (\d+)", t)[1]) for x in ("columns", "rows"))
im = Image.open(f"modules/encounters/view/sheets/{h}.png").convert("RGBA")
w, a = im.width // c, im.height // r
k = int(k)
im = im.crop((k % c * w, k // c * a, k % c * w + w, k // c * a + a))
def cuadrado(i):
    i = i.crop(i.getchannel("A").getbbox())
    z = 920 / max(i.size)
    i = i.resize([round(v * z) for v in i.size], Image.NEAREST)
    o = Image.new("RGBA", (1024, 1024)); o.paste(i, ((1024 - i.width) // 2, (1024 - i.height) // 2)); return o
texto = ("Edit <image1>: keep exactly the same body pose, legs, position, size, markings and saturated colors, and " + que + " Clean crisp pixel art with thick dark outline, big square pixels and few flat colors: remove the noise, blur and smears. Pure side view facing right. Whole body visible. Plain flat light gray background, no shadow, no text, only one character.")
for s in map(int, sys.argv[5:]):
    ini = time.time()
    hoja.dibujar(texto, {"g": cuadrado(im)}, s).save(f"comfy/pelea/{salida}-{s}.png"); print(salida, s, round(time.time() - ini), "s", flush=True)
