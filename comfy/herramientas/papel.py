"""Las piezas de la interfaz, "Cuaderno de explorador": hojas de papel, botones y barras en pixel art, y el tema de Godot que las usa.

    papel.py <carpeta del juego>

Escribe shared/view/theme/*.png y notebook_theme.tres. Los colores y los tamaños de letra se cambian acá, en un solo lugar.
"""
import random
import sys
from pathlib import Path

from PIL import Image

PUNTO = 3   # cuánto mide cada píxel del dibujo, en unidades de pantalla
c = lambda h: tuple(int(h[i:i + 2], 16) for i in (0, 2, 4)) + (255,)
MARCO, MARCO_CLARO, TINTA, SUAVE, ROJO = "2b190c", "7a5230", "3a2413", "6d4c2c", "9c2f1b"
PAPEL = ("ecd9ab", "e2cb98", "f3e4bd", "d8bd86", "a87f49")
OSCURO = ("b9a67c", "b09c72", "c2b088", "a48f66", "7d6038")
CLARO = ("f8ebc6", "f3e4bd", "fff6d8", "e8d3a0", "c98a2e")
BOTON = ("e9b04a", "e2a743", "f3c465", "d69a38", "c98a2e")
BOTON_CLARO = ("f6c565", "f1bd5a", "ffd985", "e3ab48", "c98a2e")
BOTON_HUNDIDO = ("d69a38", "cf9233", "dda244", "c4882c", "a87022")


def hoja(papel, lado=24, clavos=False, sombra=1, marco=MARCO):
    """Una hoja con las puntas cortadas, el borde gastado y manchas apenas visibles. Las manchas van solo en las esquinas y el
    borde: el medio se estira y ahí se notarían."""
    azar = random.Random(7)
    im = Image.new("RGBA", (lado, lado + sombra))
    base, mancha, luz, sombreado, gastado = map(c, papel)
    corte = lambda x, y, d: min(x, lado - 1 - x) + min(y, lado - 1 - y) < d
    for y in range(lado):
        for x in range(lado):
            if corte(x, y, 2):
                continue
            borde = min(x, y, lado - 1 - x, lado - 1 - y)
            if borde == 0 or corte(x, y, 3):
                color = c(marco)
            elif borde == 1:
                color = c(MARCO_CLARO) if azar.random() < .25 else gastado
            elif borde == 2:
                color = luz if y == 2 else sombreado if y == lado - 3 else base
            elif borde < 7 and azar.random() < .1:
                color = mancha
            else:
                color = base
            im.putpixel((x, y), color)
    if clavos:
        for x in (4, lado - 6):
            for dx, dy, color in ((0, 0, "a88a63"), (1, 0, "5b3d22"), (0, 1, "5b3d22"), (1, 1, MARCO)):
                im.putpixel((x + dx, 4 + dy), c(color))
    for x in range(2, lado):
        for y in range(lado, lado + sombra):
            if x < lado - 2:
                im.putpixel((x, y), (20, 12, 6, 110))
    return im


def barra(lleno, luz, sombra, borde=None):
    """Una barra en escalones: arriba la luz, abajo la sombra."""
    im = Image.new("RGBA", (8, 8), c(lleno))
    for x in range(8):
        im.putpixel((x, 1), c(luz)), im.putpixel((x, 6), c(sombra))
        im.putpixel((x, 0), c(borde or luz)), im.putpixel((x, 7), c(borde or sombra))
    if borde:
        for y in range(8):
            im.putpixel((0, y), c(borde)), im.putpixel((7, y), c(borde))
        for x, y in ((0, 0), (7, 0), (0, 7), (7, 7)):
            im.putpixel((x, y), (0, 0, 0, 0))
    return im


LETRA = 21
TITULOS = ("Title", "CardTitle", "Button", "MainButton", "ChosenButton", "BigSign", "Number", "Banner", "TabContainer")
INCLINADA = ("Hint", "Learned", "Voice")
PIEZAS = {   # nombre: (dibujo, margen del dibujo, aire adentro a los costados y arriba)
    "panel": (hoja(PAPEL, clavos=True), 8, 18, 14),
    "sheet": (hoja(PAPEL), 7, 14, 8),
    "slip": (hoja(PAPEL, sombra=0), 7, 12, 6),
    "slip_light": (hoja(CLARO, sombra=0), 7, 12, 6),
    "slip_dark": (hoja(OSCURO, sombra=0), 7, 12, 6),
    "chosen": (hoja(CLARO, sombra=0, marco=ROJO), 7, 12, 6),
    "button": (hoja(BOTON), 7, 16, 7),
    "button_light": (hoja(BOTON_CLARO), 7, 16, 7),
    "button_down": (hoja(BOTON_HUNDIDO), 7, 16, 7),
    "bar_empty": (barra("8b6a3e", "6d4c2c", "9a784a", MARCO), 2, 0, 0),
    "bar_life": (barra("c93a2a", "ef7a5a", "8c2019", MARCO), 2, 0, 0),
    "bar_energy": (barra("dba02f", "f7d06a", "9d6b17", MARCO), 2, 0, 0),
}
gd = lambda h, a=1: "Color(%s, %s)" % (", ".join("%.3f" % (v / 255) for v in c(h)[:3]), a)


def tema(carpeta):
    cajas, recursos = [], []
    for i, (n, (im, margen, x, y)) in enumerate(PIEZAS.items(), 1):
        im.resize((im.width * PUNTO, im.height * PUNTO), Image.NEAREST).save(carpeta / f"{n}.png")
        recursos.append(f'[ext_resource type="Texture2D" path="res://shared/view/theme/{n}.png" id="{i}"]')
        cajas.append(f'[sub_resource type="StyleBoxTexture" id="{n}"]\ncontent_margin_left = {x}.0\ncontent_margin_top = {y}.0\n'
                     f'content_margin_right = {x}.0\ncontent_margin_bottom = {y + (PUNTO if im.height > im.width else 0)}.0\ntexture = ExtResource("{i}")\n'
                     + "".join(f"texture_margin_{l} = {margen * PUNTO}.0\n" for l in ("left", "top", "right", "bottom")))
    caja = lambda n: f'SubResource("{n}")'
    # La letra: Alegreya para leer y Alegreya SC para títulos y botones. Son de uso libre (OFL), con su licencia al lado
    for n, archivo in (("text", "alegreya"), ("titles", "alegreya_sc_extrabold")):
        recursos.append(f'[ext_resource type="FontFile" path="res://shared/view/theme/fonts/{archivo}.ttf" id="{n}"]')
        cajas.append(f'[sub_resource type="FontVariation" id="font_{n}"]\nbase_font = ExtResource("{n}")\n'
                     + ("variation_opentype = {\n2003265652: 600\n}\n" if n == "text" else "") + "opentype_features = {\n1819178349: 1\n}\n")   # peso 600, y números altos
    cajas.append('[sub_resource type="FontVariation" id="font_slanted"]\nbase_font = ExtResource("text")\nvariation_opentype = {\n2003265652: 500\n}\n'
                 'variation_transform = Transform2D(1, 0.2, 0, 1, 0, 0)\nopentype_features = {\n1819178349: 1\n}\n')
    r = [f"default_font_size = {LETRA}", "default_font = " + caja("font_text")]
    fuente = lambda tipo, propiedad="font": r.append(f"{tipo}/fonts/{propiedad} = " + caja("font_titles" if tipo in TITULOS else "font_slanted"))

    def boton(tipo, normal, claro, hundido, apagado, tamano, base=None):
        if base:
            r.append(f'{tipo}/base_type = &"{base}"')
        for estado in ("font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"):
            r.append(f"{tipo}/colors/{estado} = {gd(TINTA)}")
        r.append(f"{tipo}/colors/font_disabled_color = {gd(TINTA, .5)}")
        r.append(f"{tipo}/font_sizes/font_size = {tamano}")
        if tipo in TITULOS:
            fuente(tipo)
        for estado, n in (("normal", normal), ("hover", claro), ("pressed", hundido), ("hover_pressed", hundido), ("disabled", apagado)):
            r.append(f"{tipo}/styles/{estado} = {caja(n)}")
        r.append(f'{tipo}/styles/focus = SubResource("none")')

    def letra(tipo, tamano, color, base="Label", contorno=None):
        if tipo != "Label":
            r.append(f'{tipo}/base_type = &"{base}"')
        r.append(f"{tipo}/colors/font_color = {gd(color)}")
        r.append(f"{tipo}/font_sizes/font_size = {tamano}")
        if tipo in TITULOS + INCLINADA:
            fuente(tipo)
        if tipo in ("Effect", "Hint", "Learned"):
            r.append(f"{tipo}/constants/line_spacing = -3")
        if contorno:
            r.append(f"{tipo}/colors/font_outline_color = {gd(MARCO)}")
            r.append(f"{tipo}/constants/outline_size = {contorno}")

    boton("Button", "slip", "slip_light", "slip_dark", "slip_dark", 21)
    boton("MainButton", "button", "button_light", "button_down", "slip_dark", 24, "Button")
    boton("CardButton", "slip", "slip_light", "slip_light", "slip_dark", 21, "Button")
    boton("SlotButton", "slip", "slip_light", "chosen", "slip_dark", 20, "Button")
    boton("ChosenButton", "chosen", "chosen", "chosen", "slip_dark", 20, "Button")
    # Rodea a quien se puede elegir, sin taparlo
    r.append('TargetButton/base_type = &"Button"')
    for estado, n in (("normal", "frame"), ("hover", "frame_light"), ("pressed", "frame_light"), ("focus", "none")):
        r.append(f"TargetButton/styles/{estado} = {caja(n)}")
    r += ['Bare/base_type = &"PanelContainer"', "Bare/styles/panel = " + caja("none"),
          f"TooltipPanel/styles/panel = {caja('slip')}", f"TooltipLabel/colors/font_color = {gd(TINTA)}"]
    letra("Label", LETRA, TINTA)
    letra("Title", 29, TINTA)
    letra("CardTitle", 22, TINTA)
    letra("Effect", 21, TINTA)
    letra("Hint", 17, SUAVE)
    letra("Learned", 17, ROJO)
    letra("Notice", 20, ROJO)
    letra("Bar", 17, "f3e4bd", contorno=5)
    letra("Sign", 20, "f3e4bd", contorno=6)          # lo que se escribe sobre el mundo
    letra("BigSign", 28, "f3e4bd", contorno=8)
    letra("Number", 44, "ff6b57", contorno=12)      # lo que saca o cura un golpe
    letra("Banner", 56, "f3c465", contorno=16)
    letra("Voice", 36, "b6e07a", contorno=12)       # lo que dice la planta
    for tipo in ("PanelContainer", "Panel"):
        r.append(f"{tipo}/styles/panel = {caja('sheet')}")
    for tipo, base, n in (("Board", "PanelContainer", "panel"), ("Slip", "PanelContainer", "slip"), ("Threat", "PanelContainer", "chosen")):
        r += [f'{tipo}/base_type = &"{base}"', f"{tipo}/styles/panel = {caja(n)}"]
    r += [f"ProgressBar/styles/background = {caja('bar_empty')}", f"ProgressBar/styles/fill = {caja('bar_energy')}",
          'LifeBar/base_type = &"ProgressBar"', f"LifeBar/styles/fill = {caja('bar_life')}"]
    for estado, n in (("tab_selected", "slip_light"), ("tab_unselected", "slip_dark"), ("tab_hovered", "slip")):
        r.append(f"TabContainer/styles/{estado} = {caja(n)}")
    r += ['TabContainer/styles/panel = SubResource("inside")', 'TabContainer/styles/tab_focus = SubResource("none")', "TabContainer/font_sizes/font_size = 21"]
    fuente("TabContainer")
    for estado in ("selected", "unselected", "hovered"):
        r.append(f"TabContainer/colors/font_{estado}_color = {gd(TINTA)}")
    for n, de in (("frame", "chosen"), ("frame_light", "button_light")):
        i = list(PIEZAS).index(de) + 1
        cajas.append(f'[sub_resource type="StyleBoxTexture" id="{n}"]\ntexture = ExtResource("{i}")\ndraw_center = false\n'
                     + "".join(f"texture_margin_{l} = {3 * PUNTO}.0\n" for l in ("left", "top", "right", "bottom")))
    cajas.append('[sub_resource type="StyleBoxEmpty" id="none"]\n')
    cajas.append('[sub_resource type="StyleBoxEmpty" id="inside"]\ncontent_margin_top = 14.0\n')
    (carpeta / "notebook_theme.tres").write_text(
        '[gd_resource type="Theme" format=3]\n\n' + "\n".join(recursos) + "\n\n" + "\n".join(cajas) + "\n[resource]\n" + "\n".join(sorted(r)) + "\n",
        encoding="utf-8", newline="\n")


# Los símbolos del mapa. Lo que invita va en un papelito; lo que amenaza, sin papel. Cada letra es un color.
COLOR = {"t": TINTA, "r": ROJO, "R": "e2452e", "D": "8c2019", "a": "f0a92c", "A": "ffd76a", "n": "1a0f08", "v": "41702a", "V": "6f9a3c", "s": SUAVE}
SIMBOLOS = {   # en el orden de MapSign.Kind
    "unknown": (True, ["..tttt..", ".tt..tt.", ".tt..tt.", "....tt..", "...tt...", "...tt...", "........", "...tt..."]),
    "story": (True, ["......rr", "....rRRr", "...rRRr.", "..rRRr..", ".rRRr...", ".rRr....", ".tr.....", "t......."]),
    "talk": (True, [".tttttt.", "t......t", "t.t.t..t", "t......t", ".tttttt.", "..tt....", "..t.....", "........"]),
    "watching": (False, ["....aaaaaa....", "..aaAAnnAAaa..", ".aAAAAnnAAAAa.", "aAAAAAnnAAAAAa", ".aAAAAnnAAAAa.", "..aaAAnnAAaa..", "....aaaaaa...."]),
    "hunting": (False, ["...RR...RR...R", "..RRD..RRD..RR", "..RR...RR...RD", ".RRD..RRD..RR.", ".RR...RR...RR.", "RRD..RRD..RRD.", "RR...RR...RR..", "RD...RD...RD..", "R....R....R..."]),
}
LADO = 18


def simbolos(carpeta):
    im = Image.new("RGBA", (LADO * len(SIMBOLOS), LADO))
    for i, (con_papel, dibujo) in enumerate(SIMBOLOS.values()):
        uno = Image.new("RGBA", (LADO, LADO))
        if con_papel:
            uno.paste(hoja(PAPEL, lado=16, sombra=0), (1, 0))
            for x, y in ((8, 16), (9, 16)):   # la punta que baja hacia quien lo lleva
                uno.putpixel((x, y), c(MARCO))
        ancho, x0, y0 = len(dibujo[0]), (LADO - len(dibujo[0])) // 2, (16 - len(dibujo)) // 2
        puntos = {(x0 + x, y0 + y): COLOR[k] for y, fila in enumerate(dibujo) for x, k in enumerate(fila) if k != "."}
        if not con_papel:
            for x, y in list(puntos):
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    puntos.setdefault((x + dx, y + dy), COLOR["n"])
        for (x, y), k in puntos.items():
            uno.putpixel((x, y), c(k))
        im.paste(uno, (i * LADO, 0))
    im.save(carpeta / "map_signs.png")


if __name__ == "__main__":
    simbolos(Path(sys.argv[1]) / "shared/view/theme")
    tema(Path(sys.argv[1]) / "shared/view/theme")
