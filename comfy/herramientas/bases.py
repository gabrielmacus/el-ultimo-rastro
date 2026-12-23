"""Pasa las bases de los dibujos (bases.json) a las fichas del mapa: por dónde no se puede pasar. También hace una lámina
para mirarlas: cada dibujo con su base encima.

    python comfy/herramientas/bases.py [lamina.png]
"""
import json, math, re, sys
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
SIZE = 0.34            # el de StillSprite
HALF = (32, 16)        # el de IsoProjection
DEFINITIONS = ROOT / "modules/world/definitions"


def outline(base):
    if isinstance(base[0], list):
        return base
    x, y, half = base
    return [[x + half * math.cos(math.tau * i / 12), y + half / 2 * math.sin(math.tau * i / 12)] for i in range(12)]


def picture_of(name):
    return next(ROOT.glob(f"modules/world/view/*/{name}.png"))


def meters(point, size, sink):
    x = (point[0] - size[0] / 2) * SIZE / HALF[0]
    y = ((point[1] - size[1]) * SIZE + sink) / HALF[1]
    return (x + y) / 2, (y - x) / 2


def write(kind, data):
    path = DEFINITIONS / f"{kind}.tres"
    text = path.read_text(encoding="utf-8")
    text = re.sub(r'\[ext_resource [^\n]*id="base"\]\n', "", text)
    text = re.sub(r'\[sub_resource type="Resource" id="Base_\d+"\]\n.*?\n\n', "", text, flags=re.S)
    text = re.sub(r"\nbases = [^\n]*", "", text)
    subs, names = "", []
    for i, (name, bases) in enumerate(data["pictures"].items()):
        size = Image.open(picture_of(name)).size
        lines = []
        for base in bases:
            points = [meters(p, size, data["sinks"][i]) for p in outline(base)]
            lines.append("PackedVector2Array(" + ", ".join(f"{v:.3f}" for p in points for v in p) + ")")
        subs += f'[sub_resource type="Resource" id="Base_{i}"]\nscript = ExtResource("base")\noutlines = Array[PackedVector2Array]([{", ".join(lines)}])\n\n'
        names.append(f'SubResource("Base_{i}")')
    head, body = text.split("[resource]")
    head = head.rstrip() + '\n[ext_resource type="Script" path="res://modules/world/models/solid_base.gd" id="base"]\n\n' + subs
    path.write_text(head + "[resource]" + body.rstrip() + f'\nbases = Array[ExtResource("base")]([{", ".join(names)}])\n', encoding="utf-8", newline="\n")


def sheet(all_data, target):
    page, draw, x, y, row = Image.new("RGB", (2000, 2300), (86, 120, 72)), None, 10, 10, 0
    for data in all_data.values():
        for name, bases in data["pictures"].items():
            picture = Image.open(picture_of(name)).convert("RGBA")
            if x + picture.width > page.width - 10:
                x, y, row = 10, y + row + 24, 0
            over = Image.new("RGBA", picture.size)
            pen = ImageDraw.Draw(over)
            for base in bases:
                points = [tuple(p) for p in outline(base)]
                pen.polygon(points, fill=(255, 40, 40, 110))
                pen.line(points + points[:1], fill=(255, 230, 0, 255), width=4)
            page.paste(picture, (x, y), picture)
            page.paste(over, (x, y), over)
            x, row = x + picture.width + 16, max(row, picture.height)
    page.crop((0, 0, page.width, y + row + 14)).save(target)


if __name__ == "__main__":
    all_data = {k: v for k, v in json.loads((ROOT / "comfy/herramientas/bases.json").read_text(encoding="utf-8")).items() if k != "_"}
    for kind, data in all_data.items():
        write(kind, data)
    if len(sys.argv) > 1:
        sheet(all_data, sys.argv[1])
