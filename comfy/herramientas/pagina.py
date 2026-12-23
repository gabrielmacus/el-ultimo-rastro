"""Arma una página local con las animaciones de una tanda, para mirarlas y decir cuáles rehacer. Y una sola imagen con las dudas.

pagina.py <carpeta de la página> <corrida> [<corrida>…]
"""
import html
import json
import shutil
import sys
from pathlib import Path

from PIL import Image, ImageDraw

import tramo

FILAS = ["S", "SE", "E", "NE", "N", "NW", "W", "SW"]
NOMBRE = {"S": "de frente", "SE": "diagonal de frente", "E": "de costado", "NE": "diagonal de espalda", "N": "de espalda"}
ORDEN = {"mal": 0, "duda": 1, "bien": 2}
ESTILO = """body{margin:0 auto;max-width:1100px;padding:16px;background:#16201a;color:#eef2ea;font:16px/1.45 system-ui,sans-serif}
h1{font-size:26px;margin:0 0 4px}h2{font-size:20px;margin:28px 0 10px}
.vistas{display:grid;grid-template-columns:repeat(auto-fill,minmax(190px,1fr));gap:12px}
label{display:block;background:#22301f;border:2px solid #3b4d38;border-radius:10px;padding:8px;cursor:pointer}
label.duda{border-color:#e0b040}label.mal{border-color:#e0604a}
label:has(input:checked){outline:3px solid #fff}
img{width:100%;background:#6e8269;border-radius:6px;image-rendering:pixelated}
small{display:block;color:#c3cfbd}b.duda{color:#f0c050}b.mal{color:#ff8a72}b.bien{color:#9ad48a}
#pedido{position:sticky;bottom:0;background:#16201a;padding:10px 0}textarea{width:100%;box-sizing:border-box;font:inherit}"""
GUION = """const r=document.getElementById('texto');
document.addEventListener('change',()=>{const m=[...document.querySelectorAll('input:checked')].map(x=>x.value);
r.value=m.length?'Rehacer: '+m.join(', '):'';});"""


def vistas_de(corrida):
    """Lo que dice el informe de cada dirección filmada, con lo dudoso primero."""
    informe = json.loads((corrida / "informe.json").read_text(encoding="utf-8"))["direcciones"]
    lista = [(v, d.get("estado", "mal" if d["problemas"] else "bien"), d["problemas"]) for v, d in informe.items()]
    return sorted(lista, key=lambda x: (ORDEN[x[1]], FILAS.index(x[0])))


def tira(corrida, vista):
    return next(corrida.glob(f"*-{vista}-tira.png"), None)


def armar(destino, corridas, caidas=()):
    destino.mkdir(parents=True, exist_ok=True)
    partes, dudas, cuenta = [], [], {"bien": 0, "duda": 0, "mal": 0}
    for c in corridas:
        partes.append(f"<h2>{html.escape(c.name)}</h2><div class=vistas>")
        for v, estado, problemas in vistas_de(c):
            cuenta[estado] += 1
            origen = next((x for x in c.glob(f"*-{v}.webp")), None)
            dibujo = ""
            if origen:
                nombre = f"{c.name}-{v}.webp"
                shutil.copy(origen, destino / nombre)
                dibujo = f'<img src="{nombre}" alt="{c.name}, {NOMBRE[v]}">'
            detalle = f"<small>{html.escape('; '.join(problemas))}</small>" if problemas else ""
            partes.append(f'<label class={estado}>{dibujo}<input type=checkbox value="{c.name} {NOMBRE[v]}"> {NOMBRE[v]}: <b class={estado}>{estado}</b>{detalle}</label>')
            if estado == "duda" and tira(c, v):
                dudas.append((f"{c.name} {v}: {'; '.join(problemas)}", tira(c, v)))
        partes.append("</div>")
    if caidas:
        partes.append("<h2>No se pudieron hacer</h2><ul>" + "".join(f"<li>{html.escape(x)}</li>" for x in caidas) + "</ul>")
    resumen = f"{cuenta['bien']} bien, {cuenta['duda']} en duda, {cuenta['mal']} mal"
    (destino / "index.html").write_text(
        f"<!doctype html><html lang=es><meta charset=utf-8><meta name=viewport content='width=device-width'><title>Animaciones para mirar</title><style>{ESTILO}</style>"
        f"<h1>Animaciones para mirar</h1><p>{resumen}. Tocá las que haya que rehacer.</p>{''.join(partes)}"
        f"<div id=pedido><textarea id=texto rows=2 readonly placeholder='Acá aparece lo que marques, para copiarlo y mandármelo'></textarea></div><script>{GUION}</script></html>", encoding="utf-8")
    if dudas:
        hoja = Image.new("RGB", (tramo.CELDA * 5, len(dudas) * (tramo.CELDA + 22)), (110, 130, 105))
        lapiz = ImageDraw.Draw(hoja)
        for y, (texto, t) in enumerate(dudas):
            lapiz.text((4, y * (tramo.CELDA + 22) + 4), texto[:190], fill="white")
            im = Image.open(t).convert("RGBA")
            for x in range(5):   # un cuadro de cada dos: alcanza para decidir
                q = im.crop((x * 2 * tramo.CELDA, 0, (x * 2 + 1) * tramo.CELDA, tramo.CELDA))
                hoja.paste(q, (x * tramo.CELDA, y * (tramo.CELDA + 22) + 22), q)
        hoja.save(destino / "dudas.png")
    return resumen


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    print(armar(Path(sys.argv[1]), [Path(x) for x in sys.argv[2:]]))
