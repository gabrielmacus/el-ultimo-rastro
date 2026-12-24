# entre_poses.py <salida> <hoja> <pose A> <cuadro A|quieto> <pose B> <cuadro B|quieto> <largo> <desde> <hasta> "<acción>" : filma solo el paso entre dos poses clave
# Cada pose ocupa lo que ocupaba su cuadro en la hoja, así el cuerpo no cambia de tamaño
import re, subprocess, sys
from PIL import Image
sal, h, a, ka, b, kb, largo, de, hasta, acc = sys.argv[1:11]
quien = sys.argv[11] if len(sys.argv) > 11 else "animal"
t = open(f"modules/encounters/view/sheets/{h}_action.tres", encoding="utf-8").read()
c, r = (int(re.search(rf"{x} = (\d+)", t)[1]) for x in ("columns", "rows"))
im = Image.open(f"modules/encounters/view/sheets/{h}.png").convert("RGBA"); w, al = im.width // c, im.height // r
def lado(k):
    k = 0 if k == "quieto" else int(k)
    x = im.crop((k % c * w, k // c * al, k % c * w + w, k // c * al + al)).getchannel("A").getbbox(); return max(x[2] - x[0], x[3] - x[1])
def mio(p):
    x = Image.open(p).convert("RGBA").getchannel("A").getbbox(); return max(x[2] - x[0], x[3] - x[1])
cuerpo = round(400 * lado(ka) / lado("quieto"))
agrandar = (lado(kb) / mio(b)) / (lado(ka) / mio(a))
print(sal, cuerpo, round(agrandar, 3), flush=True)
subprocess.run([sys.executable, "comfy/herramientas/filmar_accion.py", a, f"comfy/pelea/{sal}.webp", acc, "--quien", quien, "--cuerpo", str(cuerpo),
    "--desde", de, "--hasta", hasta, "--largo", largo, "--final", b, "--agrandar", str(agrandar)], check=True)
