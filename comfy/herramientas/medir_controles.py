"""Corre los controles automáticos sobre los casos guardados en casos/, que ya tienen la respuesta correcta.

medir_controles.py [carpeta de herramientas a medir] [--sin-placa]   (sin carpeta, mide estas)

Un error que se escapa: estaba mal y dijo bien. Una falsa alarma: estaba bien y dijo mal.
Los casos de "ajuste" se usaron para elegir las preguntas y los límites; los de "prueba", no: esos son los que valen.
Cuando un control se equivoque, sumá la imagen a casos/ y su línea a casos.json, y volvé a medir.
"""
import json
import sys
from collections import Counter
from pathlib import Path

CASOS = Path(__file__).parent / "casos"
OTRA = [x for x in sys.argv[1:] if not x.startswith("--")]
sys.path.insert(0, OTRA[0] if OTRA else str(Path(__file__).parent))

from PIL import Image  # noqa: E402

import caras  # noqa: E402
import cuatro_patas  # noqa: E402
import hoja  # noqa: E402
import tramo  # noqa: E402


def abrir(nombre):
    return Image.open(CASOS / nombre).convert("RGBA")


def dice_bien(c):
    im, v, animal = abrir(c["archivo"]), c["vista"], c.get("quien") == "jaguar"
    if c["control"] == "giro":
        if hasattr(tramo, "se_dio_vuelta"):
            quietos = {x: abrir(f"{c['quien']}-{x}.png") for x in ("S", "SE", "E", "NE", "N")}
            if c.get("cuadro"):
                return not cuatro_patas.girado_en_video(v, im, quietos)
            if tramo.sin_girar(v, im, quietos):
                return False
        return not cuatro_patas.mal_girado(v, im, contar=False) if animal else caras.bien_girado(v, im)
    if c["control"] == "color":
        modelo = abrir(c["modelo"])
        if hasattr(tramo, "mal_color"):
            return not tramo.mal_color(im, modelo)
        return not cuatro_patas.mal_color(im, modelo) if animal else .8 <= hoja.brillo(im) / hoja.brillo(modelo) <= 1.2
    if c["control"] == "mano":
        return hoja.MANO[v] in caras.lado_del_arma(im, "wooden spear")
    if c["control"] == "arma":
        celdas = [im.crop((x, 0, x + 256, 256)) for x in range(0, im.width, 256)]
        return not hasattr(tramo, "angulo_del_arma") or not tramo.revolea(celdas)
    return caras.bien(v, caras.preguntar([(v, im)])[0]) or hasattr(caras, "blanco_del_ojo") and bool(caras.blanco_del_ojo(im).any())


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    casos = json.loads((CASOS / "casos.json").read_text(encoding="utf-8"))
    if "--sin-placa" in sys.argv:
        casos = [c for c in casos if c["control"] in ("color", "arma")]
    cuenta = Counter()
    for c in casos:
        dijo = dice_bien(c)
        que = "acierto" if dijo == c["bien"] else "falsa alarma" if c["bien"] else "se escapó"
        cuenta[c["grupo"], c["control"], que] += 1
        if que != "acierto":
            print(f"  {que}: {c['archivo']} ({c['control']} {c['vista']}, {c['que']}, {c['grupo']})", flush=True)
    print(f"{'':8}{'control':8}{'aciertos':>9}{'se escapan':>12}{'falsas alarmas':>16}")
    for g in ("ajuste", "prueba"):
        for k in sorted({c["control"] for c in casos if c["grupo"] == g}):
            print(f"{g:8}{k:8}{cuenta[g, k, 'acierto']:>9}{cuenta[g, k, 'se escapó']:>12}{cuenta[g, k, 'falsa alarma']:>16}")


if __name__ == "__main__":
    main()
