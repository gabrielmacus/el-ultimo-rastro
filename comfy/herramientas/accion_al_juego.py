"""Pasa el video de una acción al juego: lo limpia, mide los pies, recorta cada cuadro donde está parado y escribe su hoja y su ficha.

    accion_al_juego.py <video.webp> <nombre> --a modules/encounters/view/sheets [--escala .795] [--golpe] [--desde 0] [--hasta -1] [--mirar revision.png]

--golpe: esta acción le pega a alguien (si no, es volver, caer, recibir…).
--teñir: deja además su máscara: rojo la tela verde, verde las plumas claras.
--escala: píxeles del juego por cada uno del video.
--cuadros 0,4,7-12: usa justo esos, en ese orden, aunque se repitan. Para una acción que se repite, o que después se deshace.
--golpe-en 22: el cuadro del video en que llega. Si golpea sin saltar, antes es aviso, y después, recuperación.
--paleta <dibujo> [<dibujo>…]: los dibujos aprobados; todo cuadro queda con sus colores. El primero es el diseño.
--en-mano hacha: lo que lleva. Una prueba controla que sea lo que dice la ficha de la carta o del trabajo.
Las fases salen de `accion.py`; si en <video>.json hay "fases" corregidas a mano con "a_mano": true, usa esas.
--amagues: los cuadros del video en que amaga sin tocar. --en-el-lugar: da un paso y vuelve, sin ir hasta el otro.
"""
import argparse
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageChops
from scipy import ndimage
from scipy.spatial import cKDTree

import accion
import ajeno as inventos
import contacto
import hoja
import paleta
from cuatro_patas import contornear

FASES = {f: i for i, f in enumerate(accion.FASES)}
EN_ALTO = .4   # se golpea por encima de esta parte de su altura de pie
COLUMNAS = 6
ESPERA = 7      # cuadros casi iguales seguidos


def limpiar(cuadros):
    """Saca lo que inventa el video: manchas del fondo magenta y pedacitos sueltos. Devuelve los cuadros y qué tocó."""
    arr = [np.asarray(c.convert("RGBA")).astype(np.float32).copy() for c in cuadros]
    tocados = {}
    for i, a in enumerate(arr):
        m = accion.figura(Image.fromarray(a.astype(np.uint8)))
        sueltos = int((a[..., 3] > 127).sum() - m.sum())
        r, g, b = a[..., 0], a[..., 1], a[..., 2]
        magenta = m & (r - g > 55) & (b - g > 40)
        malo = ndimage.binary_dilation(magenta, iterations=2) & m
        if malo.any() and (m & ~malo).any():
            idx = ndimage.distance_transform_edt(~(m & ~malo), return_distances=False, return_indices=True)
            a[malo] = a[idx[0][malo], idx[1][malo]]
        # el fondo también tiñe los bordes y las llamas: rojo con más azul que verde no es de nadie
        teñido = m & ~malo & (r - g > 55) & (b > g + 12)
        a[..., 2][teñido] = g[teñido]
        a[..., 3] = np.where(m, 255, 0)
        for que, cuanto, desde in (("fondo que se coló", magenta.sum(), 20), ("pedazo suelto", sueltos, 40)):
            if cuanto >= desde:
                tocados.setdefault(que, []).append(i)
    # Un cuadro sucio: su silueta no se parece ni al de antes ni al de después, que entre sí se parecen
    ms = [a[..., 3] > 0 for a in arr]
    dif = lambda x, y: np.logical_xor(x, y).sum() / ms[0].sum()
    for i in range(1, len(arr) - 1):
        if dif(ms[i - 1], ms[i + 1]) < .5 * min(dif(ms[i], ms[i - 1]), dif(ms[i], ms[i + 1])) and dif(ms[i], ms[i - 1]) > .12:
            arr[i] = arr[i - 1].copy()
            tocados.setdefault("cuadro sucio, repite el anterior", []).append(i)
    return [Image.fromarray(a.astype(np.uint8)) for a in arr], tocados


def aclarar(cuadros, desde, hasta):
    """Lleva la luz de esos cuadros a la del primero, canal por canal. Los más claros van aparte: ahí está el filo del arma."""
    corte = [3, 10, 30, 50, 70, 90, 96, 99]
    escala = lambda x: np.percentile(x[x[..., 3] > 127][:, :3], corte, axis=0)
    ref = escala(np.asarray(cuadros[0]))
    for i in range(desde, hasta + 1):
        x = np.asarray(cuadros[i]).astype(np.float32).copy()
        m, h = x[..., 3] > 127, escala(x)
        for k in range(3):
            x[..., k][m] = np.interp(x[..., k][m], [0, *(np.maximum.accumulate(h[:, k]) + np.arange(len(corte)) * .01), 256], [0, *ref[:, k], 255])
        cuadros[i] = Image.fromarray(x.clip(0, 255).astype(np.uint8))
    return cuadros


def ajeno(cuadros):
    """Cuánto de cada cuadro tiene un color que el personaje quieto no tiene, en partes de su cuerpo: un destello, una estela."""
    base = np.asarray(cuadros[0])
    colores = np.unique(base[base[..., 3] > 0][:, :3] // 16, axis=0) * 16 + 8.0
    arbol = cKDTree(colores)
    total, partes = (base[..., 3] > 0).sum(), []
    for c in cuadros:
        a = np.asarray(c)
        raro = np.zeros(a.shape[:2], bool)
        m = a[..., 3] > 0
        raro[m] = arbol.query(a[m][:, :3].astype(float), workers=-1)[0] > 42
        zonas, k = ndimage.label(ndimage.binary_opening(raro, iterations=2))
        partes.append(np.bincount(zonas.ravel())[1:].max() / total if k else 0)
    return np.array(partes)


def elegir(cuadros, m, desde, hasta, golpe):
    """Qué cuadros van: sin las estelas que se quedan (solo quien pega tiene una, de un par de cuadros) ni nada que no sea suyo, ni las esperas largas."""
    raro, van, estela, espera = ajeno(cuadros), [], 0, 0
    for i in range(desde, hasta + 1):
        estela = estela + 1 if raro[i] > .012 else 0
        igual = bool(van) and np.logical_xor(m["ms"][i], m["ms"][van[-1]]).sum() < .035 * m["ms"][0].sum()
        espera = espera + 1 if igual else 0
        if estela <= (2 if golpe else 0) and espera < ESPERA:
            van.append(i)
    return van, int((raro[desde:hasta + 1] > .012).sum())


def achicar(cuadro, escala):
    a = np.asarray(cuadro).astype(np.float32)
    al = (a[..., 3] > 127).astype(np.float32)
    t = (round(cuadro.width * escala), round(cuadro.height * escala))
    chico = lambda c: np.asarray(Image.fromarray(c).resize(t, Image.BOX))
    A = chico(al)
    o = np.dstack([chico(a[..., c] * al) / np.maximum(A, 1e-3) for c in range(3)] + [(A > .5) * 255.]).clip(0, 255).round().astype(np.uint8)
    o[o[..., 3] == 0] = 0
    return Image.fromarray(contornear(o))


def mascara(im):
    """Por color: vale en cualquier pose, también caído."""
    a = np.asarray(im)
    h, s, v = (c.astype(float) for c in np.moveaxis(np.asarray(im.convert("RGB").convert("HSV")), 2, 0))
    h, s, v, hay = h * 360 / 255, s / 255, v / 255, a[..., 3] > 0

    def grandes(x, n):
        z, k = ndimage.label(x, np.ones((3, 3)))
        return x & (ndimage.sum(x, z, range(k + 1))[z] >= n) if k else x
    # el pelo es más oscuro y el acero más gris; los huecos de los pliegues se rellenan
    tela = grandes(hay & (h > 62) & (h < 170) & (s > .42) & (v > .22), 60)
    tela &= ndimage.distance_transform_edt(~grandes(tela, 1000)) < 132   # lo verde que quedó lejos de la ropa no es ropa
    tela = ndimage.binary_closing(tela, np.ones((3, 3)), 2) & hay & ~((h < 45) & (s > .4)) & (v > .12)
    tela = ndimage.binary_fill_holes(tela)
    # las plumas salen de la vincha: claras y pegadas a la tela, no la punta de la lanza
    cerca = ndimage.binary_dilation(tela, iterations=22)
    plumas = grandes(hay & ~tela & cerca & (h >= 40) & (h <= 80) & (s > .1) & (s < .62) & (v > .5), 12)
    return Image.fromarray(np.dstack([tela * 255, plumas * 255, tela * 0]).astype(np.uint8))


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("video"), p.add_argument("nombre"), p.add_argument("--a", default="modules/encounters/view/sheets")
    p.add_argument("--escala", type=float, default=.795), p.add_argument("--golpe", action="store_true"), p.add_argument("--mirar"), p.add_argument("--teñir", action="store_true")
    p.add_argument("--desde", type=int, default=0), p.add_argument("--hasta", type=int, default=-1)
    p.add_argument("--cuadros"), p.add_argument("--golpe-en", type=int, default=-1), p.add_argument("--en-mano", default=""), p.add_argument("--paleta", nargs="+")
    p.add_argument("--amagues", type=int, nargs="+", default=[]), p.add_argument("--en-el-lugar", action="store_true"), p.add_argument("--igual", action="store_true")
    p.add_argument("--aclarar", type=int, nargs=2, help="del cuadro tal al tal, en el aire: el video los oscurece o los pone amarillos; vuelven a la luz del primero")
    a = p.parse_args()
    sys.stdout.reconfigure(encoding="utf-8")
    crudos = list(hoja.leer_video(a.video))
    cuadros, tocados = limpiar(crudos)
    if a.aclarar:
        cuadros = aclarar(cuadros, *a.aclarar)
    if a.paleta:
        cuadros = paleta.sin_estela(cuadros)
        diseño = Image.open(a.paleta[0]).convert("RGBA")
    m = accion.medir(cuadros)
    fs = accion.fases(m)
    anotado = Path(a.video).with_suffix(".json")
    if anotado.exists() and (d := json.loads(anotado.read_text(encoding="utf-8"))).get("a_mano"):
        fs = d["fases"]
    n = len(cuadros)
    if a.en_el_lugar or not a.golpe and abs(m["centro"][n - 1] - m["centro"][0]) < .15 * m["largo"]:   # levanta una pata, pero no va a ningún lado
        fs = ["quieto"] * n
    se_mueve = "aire" in fs
    # Dónde está parado: el medio del dibujo quieto, antes de saltar y después de caer
    medio = lambda i: float(np.nonzero(m["ms"][i].any(0))[0][[0, -1]].mean())
    sale, llega = medio(0), medio(n - 1) if se_mueve else medio(0)
    aire = np.cumsum([f == "aire" for f in fs])
    parado = sale + (llega - sale) * aire / max(1, aire[-1])
    malos = accion.controlar(m, fs)
    usa, estelas = elegir(cuadros, m, a.desde, a.hasta if a.hasta >= 0 else n - 1, a.golpe)
    if a.cuadros:
        tramos = [[int(x) for x in t.split("-")] for t in a.cuadros.split(",")]
        usa, estelas = [i for t in tramos for i in range(t[0], t[-1] + 1)], 0
    # Nada que no esté en las poses: el modelo a veces inventa una planta o una piedra
    raros = {i: n for i, n in (inventos.fondo(crudos) | (inventos.colores(cuadros, a.paleta) if a.paleta else {})).items() if i in usa}
    raros |= {usa[k]: n for k, n in inventos.bultos([cuadros[i] for i in usa]).items()}
    if raros and not a.igual:
        sys.exit(f"{a.nombre}: hay algo que no está en las poses, en los cuadros {raros}. Mirarlos y no usarlos (--cuadros), o filmar de nuevo sin nombrarlo. "
                 "Si es a propósito, --igual")
    if estelas:
        tocados["algo ajeno"] = [0] * estelas
    if not se_mueve:   # sin saltar, lo más bajo del cuerpo siempre toca el piso: también al caer
        for i in sorted(set(usa)):
            if m["alto"][i] > 2:
                cuadros[i] = ImageChops.offset(cuadros[i], 0, int(m["alto"][i]))
    # cada cuadro, recortado alrededor de donde está parado; el corte cae en un píxel entero, para que el pie no tiemble
    chicos = [achicar(cuadros[i], a.escala) for i in usa]
    if a.paleta:
        colores = paleta.de(a.paleta)
        chicos = [paleta.llevar(c, colores, paleta.viste_de_rojo(diseño)) for c in paleta.tono(chicos, diseño)]
    pies = [round(parado[i] * a.escala) for i in usa]
    piso = round((m["piso"] + 1) * a.escala)
    izq = der = arriba = abajo = 0
    for c, x in zip(chicos, pies):
        ys, xs = np.nonzero(np.asarray(c)[..., 3])
        izq, der = max(izq, x - xs.min()), max(der, xs.max() - x + 1)
        arriba, abajo = max(arriba, piso - ys.min()), max(abajo, ys.max() - piso + 1)
    izq, der, arriba, abajo = (int(v) + 6 for v in (izq, der, arriba, abajo))
    filas = -(-len(chicos) // COLUMNAS)
    lado = (izq + der, arriba + abajo)
    todo = Image.new("RGBA", (lado[0] * COLUMNAS, lado[1] * filas))
    for k, (c, x) in enumerate(zip(chicos, pies)):
        todo.paste(c.crop((x - izq, piso - arriba, x + der, piso + abajo)), (k % COLUMNAS * lado[0], k // COLUMNAS * lado[1]))
    fs = [fs[i] for i in usa]
    golpe = fs.index("impacto") if a.golpe and "impacto" in fs else -1
    if a.golpe_en >= 0 and "aire" not in fs:
        golpe = k = usa.index(a.golpe_en)
        fs = ["aviso"] * max(k - 2, 0) + ["impulso"] * min(k, 2) + ["impacto" if usa[i] - usa[k] < 6 else "recuperación" for i in range(k, len(usa))]
    llega_a = lambda k: int(np.nonzero(np.asarray(chicos[k])[..., 3].any(0))[0].max()) - pies[k]
    if golpe >= 0:   # cerca de la caída, el cuadro en que la garra o el arma llega más adelante sin ir ya contra el piso
        de_pie = np.nonzero(np.asarray(chicos[0])[..., 3].any(1))[0]
        bajo = piso - round((de_pie[-1] - de_pie[0]) * EN_ALTO)
        en_alto = lambda k: int(np.nonzero(np.asarray(chicos[k])[:bajo, :, 3].any(0))[0].max()) - pies[k]
        golpe = max(range(max(golpe - 4, 0), min(golpe + 3, len(fs))), key=en_alto) if a.golpe_en < 0 else usa.index(a.golpe_en)
        for k in range(golpe, len(fs)):   # desde que pega ya no avanza
            fs[k] = "impacto" if fs[k] == "aire" else fs[k]
    signo = 1 if llega >= sale else -1
    alcance = 0
    if golpe >= 0:   # lo más adelante que llega desde que cae hasta que se vuelve a parar
        alcance = max(llega_a(k) for k in range(golpe, len(fs)) if fs[k] == "impacto")
    destino = Path(a.a)
    en_el_juego = destino.as_posix()[destino.as_posix().rfind("modules/"):]
    destino.mkdir(parents=True, exist_ok=True)
    todo.save(destino / f"{a.nombre}.png")
    if a.teñir:
        mascara(todo).save(destino / f"{a.nombre}_mask.png")
    recurso = f'[ext_resource type="Texture2D" path="res://{en_el_juego}/{a.nombre}_mask.png" id="3_mask"]\n' if a.teñir else ""
    usa_mascara = 'mask = ExtResource("3_mask")\n' if a.teñir else ""
    sostiene = f'holds = &"{a.en_mano}"\n' if a.en_mano else ""
    amaga = f'feints = PackedInt32Array({", ".join(str(usa.index(i)) for i in a.amagues)})\n' if a.amagues else ""
    (destino / f"{a.nombre}_action.tres").write_text(f"""[gd_resource type="Resource" script_class="ActionSheet" format=3]

[ext_resource type="Script" path="res://modules/encounters/view/action_sheet.gd" id="1_sheet"]
[ext_resource type="Texture2D" path="res://{en_el_juego}/{a.nombre}.png" id="2_texture"]
{recurso}
[resource]
script = ExtResource("1_sheet")
texture = ExtResource("2_texture")
{usa_mascara}columns = {COLUMNAS}
rows = {filas}
foot = Vector2({izq}, {arriba})
phases = Array[int]([{", ".join(str(FASES[f]) for f in fs)}])
hit = {golpe}
reach = {float(alcance)}
distance = {round((llega - sale) * a.escala, 1)}
{sostiene}{amaga}""", encoding="utf-8", newline="\n")
    contacto.medir(destino / f"{a.nombre}_action.tres")
    print(f"{a.nombre}: {len(fs)} cuadros de {lado[0]}x{lado[1]}, avanza {signo * abs(llega - sale) * a.escala:.0f}, golpe {golpe}, alcance {alcance};",
          ", ".join(f"{f} {fs.count(f)}" for f in accion.FASES if f in fs))
    print("  pies:", "; ".join(malos) or "ninguno patina", "| limpieza:", ", ".join(f"{k} en {len(v)} cuadros" for k, v in tocados.items()) or "nada")
    if inventos.faltas(inventos.de_la_hoja(str(destino / f"{a.nombre}_action.tres")), inventos.golpe_de(destino / f"{a.nombre}_action.tres")) and not a.igual:
        sys.exit(f"{a.nombre}: en el golpe falta algo que tiene en los demás cuadros: no usarla así. Si lo lanza, --igual")
    if a.mirar:
        k = min(1.0, 2400 / todo.width)
        fondo = Image.new("RGBA", todo.size, (70, 95, 60, 255))
        fondo.alpha_composite(todo)
        fondo.resize([round(v * k) for v in todo.size], Image.BOX).convert("RGB").save(a.mirar)


if __name__ == "__main__":
    main()
