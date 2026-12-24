"""Que un personaje mida lo mismo en todas sus direcciones, quieto, caminando y corriendo.

    tamano.py                      controla todas las hojas y los objetos del juego, y anota las que están bien
    tamano.py --corregir <ficha>   lleva cada dirección al tamaño común (la ficha es la de caminar; corrige también la de correr)
    tamano.py --probar             agranda y achica direcciones a propósito, y cuenta cuántas veces salta el control

No compara ancho ni alto total, que cambian con la perspectiva. En alguien parado compara la altura del cuerpo. En alguien
largo (`is_long` en su ficha), el grosor del torso y la altura del lomo justo encima de cada pata, que no dependen de
hacia dónde mira. Y cuánto ocupa entero, pero solo contra su par: el frente con la espalda, y una diagonal con la otra. De
frente y de espalda no se ve el lomo sobre la pata: ahí valen las otras dos.
"""
import hashlib
import json
import re
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

import tramo
from cuatro_patas import contornear

RAIZ = Path(__file__).resolve().parents[2]
ANOTADOS = Path(__file__).with_name("tamanos.json")
CELDA, VISTAS = 256, ("S", "SE", "E", "NE", "N")   # las otras tres filas son estas, espejadas
MARGEN = .05          # lo que puede variar una dirección contra las demás
MARGEN_CORRER = .10   # corriendo se estira: más flojo
MARGEN_INCLINADO = .15   # y una persona, además, se inclina
MARGEN_CUADRO = .15   # entre un cuadro y otro


def _torso(a):
    """Lo grueso del cuerpo, sin patas, cola ni cabeza fina, y su grosor."""
    d = ndimage.distance_transform_edt(a)
    n = max(1, int(d.max() * .62))
    zonas, k = ndimage.label(ndimage.binary_dilation(ndimage.binary_erosion(a, iterations=n), iterations=n))
    if k > 1:
        zonas = zonas == np.bincount(zonas.ravel())[1:].argmax() + 1
    return zonas > 0, 2 * float(d.max())


def _lomo(a, torso):
    """Alto del lomo encima de cada pata, en promedio."""
    ys, xs = np.nonzero(torso)
    x0, x1, medio, altos = xs.min(), xs.max(), (xs.min() + xs.max()) // 2, []
    for desde, hasta in ((max(0, x0 - 6), medio), (medio, x1 + 6)):
        z = np.zeros_like(a)
        z[ys.max():, desde:hasta] = a[ys.max():, desde:hasta]
        if z.any():
            piso = np.nonzero(z.any(1))[0].max()
            x = int(np.clip(np.nonzero(z[piso - 4:piso + 1].any(0))[0].mean(), x0, x1))
            altos.append(piso - np.nonzero(torso[:, x])[0].min())
    return float(np.mean(altos)) if altos else np.nan


def medir(celda, largo):
    """(grosor del torso, lomo, cuánto ocupa) de alguien largo, o su alto si va parado."""
    if not largo:
        _, y0, _, y1 = tramo.caja_cuerpo(celda)
        return (float(y1 - y0 + 1),) * 3
    a = np.asarray(celda)[..., 3] > 127
    torso, grosor = _torso(a)
    piso, xs = np.nonzero(a.sum(1) > 18)[0], np.nonzero(torso.any(0))[0]   # más angosto que eso es la cola
    return grosor, _lomo(a, torso), float(np.sqrt((np.ptp(piso) + 1) * (np.ptp(xs) + 1)))


def medidas(filas, largo):
    """filas: {dirección: celdas}. La mediana de cada dirección, y cuánto se aparta el cuadro que más cambia."""
    todas = {v: np.array([medir(c, largo) for c in cs]) for v, cs in filas.items()}
    return {v: np.nanmedian(m, 0) for v, m in todas.items()}, {v: float(np.abs(m[:, 0] / np.median(m[:, 0]) - 1).max()) for v, m in todas.items()}


def indices(m, largo, corre=False):
    """Cuánto más grande (1,1) o más chica (0,9) está cada dirección que lo común a todas."""
    grosor = np.median([x[0] for x in m.values()])
    if not largo or corre:   # corriendo el lomo sube y baja: solo el torso
        return {v: float(x[0] / grosor) for v, x in m.items()}
    lomo = np.nanmedian([x[1] for v, x in m.items() if v not in "SN"] or [np.nan])
    s = {}
    for v, x in m.items():
        partes = [x[0] / grosor]
        if v not in "SN":
            partes.append(x[1] / lomo)
        for par in (("S", "N"), ("SE", "NE")):
            if v in par and all(k in m for k in par):
                partes.append(x[2] / np.sqrt(m[par[0]][2] * m[par[1]][2]))
        s[v] = float(np.exp(np.nanmean(np.log(partes))))
    comun = np.median(list(s.values()))
    return {v: float(x / comun) for v, x in s.items()}


def escalar(celda, f, pies, suave=True):
    """La celda más grande o más chica, con los pies en el mismo lugar."""
    x, y = pies
    caja = (x - x / f, y - y / f, x + (CELDA - x) / f, y + (CELDA - y) / f)
    a = np.asarray(celda).astype(np.float32)
    if not suave:
        return celda.transform(celda.size, Image.EXTENT, caja, Image.NEAREST)
    # con el color pesado por lo opaco, para que el borde no se ensucie, y después el contorno firme de siempre
    grande, alfa = 4 * CELDA, a[..., 3:] / 255
    canales = [np.asarray(Image.fromarray(k).transform((grande, grande), Image.EXTENT, caja, Image.NEAREST).resize((CELDA, CELDA), Image.BOX))
               for k in np.moveaxis(np.dstack([a[..., :3] * alfa, alfa]), -1, 0)]
    r = np.stack(canales, -1)
    c = np.dstack([(r[..., :3] / np.maximum(r[..., 3:], 1e-3)).clip(0, 255), (r[..., 3] > .5) * 255.]).round().astype(np.uint8)
    c[c[..., 3] == 0] = 0
    return Image.fromarray(contornear(c), "RGBA")


def emparejar(filas, largo, pies, corre=False):
    """Para lo recién filmado: las direcciones al tamaño común. Devuelve las celdas y cuánto cambió cada una."""
    s = indices(medidas(filas, largo)[0], largo, corre)
    cambia = {v: 1 / x for v, x in s.items() if abs(x - 1) > (MARGEN_CORRER if corre else .03)}
    return {v: [escalar(c, cambia[v], pies) for c in cs] if v in cambia else cs for v, cs in filas.items()}, cambia


class Ficha:
    def __init__(self, ruta):
        self.ruta = Path(ruta)
        self.texto = self.ruta.read_text(encoding="utf-8")
        rutas = {i: RAIZ / p for p, i in re.findall(r'path="res://([^"]+)" id="([^"]+)"', self.texto)}
        dato = lambda n: next(iter(re.findall(rf'^{n} = ExtResource\("([^"]+)"\)', self.texto, re.M)), None)
        self.imagen, self.mascara, self.correr = (rutas.get(dato(n)) for n in ("texture", "mask", "faster"))
        self.largo = "is_long = true" in self.texto
        self.size = float(next(iter(re.findall(r"^size = ([\d.]+)", self.texto, re.M)), .34))
        x = re.findall(r"^feet = Vector2\(([\d.]+), ([\d.]+)\)", self.texto, re.M)
        self.pies = tuple(map(float, x[0])) if x else (128., 228.)
        self.hoja = Image.open(self.imagen).convert("RGBA")

    def celda(self, fila, columna, de=None):
        return (de or self.hoja).crop((columna * CELDA, fila * CELDA, (columna + 1) * CELDA, (fila + 1) * CELDA))

    def filas(self, columnas, izquierda=False):
        """Con `izquierda`, las que van para ese lado: en quien lleva algo en una mano no son espejos, y se controlan aparte."""
        return {v: [self.celda((8 - i) % 8 if izquierda else i, c) for c in columnas] for i, v in enumerate(VISTAS)}


def revisar(ficha):
    """Todo lo que está mal en una ficha de caminar y en su hoja de correr. Vacío si está pareja."""
    lados = (False, True) if "carries_on_one_side = true" in Path(ficha).read_text(encoding="utf-8") else (False,)
    return [("izquierda, " if z else "") + malo for z in lados for malo in _revisar_lado(ficha, z)]


def _revisar_lado(ficha, izquierda):
    camina, malos = Ficha(ficha), []
    m, tiembla = medidas(camina.filas(range(1, 11), izquierda), camina.largo)
    malos += [f"{v} caminando: {x:.2f} de lo común" for v, x in indices(m, camina.largo).items() if abs(x - 1) > MARGEN]
    malos += [f"{v} caminando: cambia {x:.0%} de un cuadro a otro" for v, x in tiembla.items() if x > MARGEN_CUADRO]
    q, _ = medidas(camina.filas([0], izquierda), camina.largo)
    malos += [f"{v} quieto: {q[v][0] / m[v][0]:.2f} de lo que mide caminando" for v in VISTAS if abs(q[v][0] / m[v][0] - 1) > MARGEN + .02]
    if camina.correr:
        corre = Ficha(camina.correr)
        r, _ = medidas(corre.filas(range(1, 11), izquierda), corre.largo)
        razon = {v: r[v][0] * corre.size / m[v][0] / camina.size for v in VISTAS}
        comun = 1 if camina.largo else np.median(list(razon.values()))   # una persona se inclina: baja en todas parecido
        margen = MARGEN_CORRER if camina.largo else MARGEN_INCLINADO
        malos += [f"{v} corriendo: {x / comun:.2f} de lo que mide caminando" for v, x in razon.items() if abs(x / comun - 1) > margen]
    return malos


def _sobra(celda, f, pies):
    """Cuántos píxeles se saldría por abajo al agrandarla."""
    y = np.nonzero((np.asarray(celda)[..., 3] > 0).any(1))[0].max() + 1
    return max(0, int(np.ceil(pies[1] + (y - pies[1]) * f)) - CELDA + 2)


def _aplicar(f, cambios):
    """cambios: {(fila, columna): factor}. Las tres filas espejadas cambian igual que su original."""
    for de in (f.imagen, f.mascara):
        if not de:
            continue
        hoja = Image.open(de)
        hoja = hoja.convert("RGBA") if de == f.imagen else hoja.convert("RGB")
        sube = {}   # si no entra, sube toda la fila junta: un cuadro solo daría un salto
        for (fila, columna), k in cambios.items():
            sube[fila] = max(sube.get(fila, 0), _sobra(f.celda(fila, columna), k, f.pies))
        for (fila, columna), k in cambios.items():
            for otra in {fila, (8 - fila) % 8}:
                n = sube[fila]
                x = f.celda(otra, columna, hoja)
                if n:   # se corre antes de agrandar, así no se pierde nada
                    corrida = Image.new(x.mode, x.size)
                    corrida.paste(x, (0, -round(n / k)))
                    x = corrida
                c = escalar(x, k, f.pies, de == f.imagen)
                if de == f.imagen:
                    a = np.asarray(c)[..., 3] > 0
                    if a[0].any() or a[-1].any() or a[:, 0].any() or a[:, -1].any():
                        print(f"  OJO: {de.name}, fila {otra}, columna {columna} toca el borde de la celda")
                hoja.paste(c, (columna * CELDA, otra * CELDA))
        if any(sube.values()):
            print(f"  {de.name}: suben para entrar", {k: n for k, n in sube.items() if n})
        hoja.save(de, optimize=True)


def _trancos(f, por_fila):
    x = re.search(r"^strides = PackedFloat32Array\(([^)]*)\)", f.texto, re.M)
    v = [float(k) for k in x[1].split(",")]
    v = [v[min(i, len(v) - 1)] * por_fila.get(VISTAS[i if i < 5 else 8 - i], 1) for i in range(8)]
    f.ruta.write_text(f.texto.replace(x[0], f"strides = PackedFloat32Array({', '.join(f'{k:.2f}' for k in v)})"), encoding="utf-8", newline="\n")


def corregir(ficha, trancos=True):
    """Cada dirección al tamaño común, y con ella su tranco: si no, patinaría."""
    f = Ficha(ficha)
    m, _ = medidas(f.filas(range(1, 11)), f.largo)
    s = indices(m, f.largo)
    k = {v: 1 / x if abs(x - 1) > .02 else 1. for v, x in s.items()}
    q, _ = medidas(f.filas([0]), f.largo)
    # quieto y corriendo, la mitad de lo que falta: parte de la diferencia es la pose
    quieto = {v: k[v] * np.sqrt(m[v][0] / q[v][0]) if f.largo else k[v] for v in VISTAS}
    if not revisar(ficha):
        print(Path(ficha).stem, "ya está pareja")
        return
    print(Path(ficha).stem, "medía", {v: round(x, 2) for v, x in s.items()})
    cambios = {(i, c): (quieto if c == 0 else k)[v] for i, v in enumerate(VISTAS) for c in range(11)}
    _aplicar(f, {a: x for a, x in cambios.items() if abs(x - 1) > .015})
    if trancos:
        _trancos(f, k)
    if f.correr:
        r = Ficha(f.correr)
        n, _ = medidas(r.filas(range(1, 11)), r.largo)
        kr = {v: float(k[v] * np.sqrt(m[v][0] * f.size / n[v][0] / r.size)) if f.largo else k[v] for v in VISTAS}
        print("  corriendo", {v: round(1 / x, 2) for v, x in kr.items()})
        cambios = {(i, c): (quieto if c == 0 else kr)[v] for i, v in enumerate(VISTAS) for c in range(11)}
        _aplicar(r, {a: x for a, x in cambios.items() if abs(x - 1) > .015})
        if trancos:
            _trancos(r, kr)


def objetos():
    """Lo quieto no gira: se compara con la medida que pide su lista."""
    malos, fotos = [], {p.stem: p for p in (RAIZ / "modules").rglob("*.png")}
    for lista in ("objetos.json", "sotobosque.json"):
        for nombre, d in json.loads(Path(__file__).with_name(lista).read_text(encoding="utf-8")).items():
            lado = "alto" if "alto" in d else "ancho"
            if nombre in fotos and lado in d:
                foto = Image.open(fotos[nombre]).convert("RGBA")
                x0, y0, x1, y1 = foto.getchannel("A").getbbox()
                mide = (y1 - y0 if lado == "alto" else x1 - x0) * .34   # lo mismo que StillSprite.SIZE
                if abs(mide / d[lado] - 1) > MARGEN:
                    malos.append(f"{nombre}: {lado} {mide:.0f}, y su lista pide {d[lado]}")
    return malos


def fichas():
    todas = sorted((RAIZ / "modules").rglob("*_sheet.tres"))
    return [f for f in todas if not f.stem.endswith("_run_sheet")]


def huella(ruta):
    return hashlib.md5(ruta.read_bytes()).hexdigest()


def controlar():
    """Mira todo y anota la huella de las hojas parejas: la prueba del juego falla con una que no esté anotada."""
    anotados, mal = {}, False
    for f in fichas():
        malos = revisar(f)
        print(f.stem, "; ".join(malos) or "pareja")
        mal |= bool(malos)
        if not malos:
            anotados |= {p.relative_to(RAIZ).as_posix(): huella(p) for p in (Ficha(f).imagen, Ficha(f).correr and Ficha(Ficha(f).correr).imagen) if p}
    malos = objetos()
    print("objetos", "; ".join(malos) or "como pide su lista")
    ANOTADOS.write_text(json.dumps(anotados, indent=1) + "\n", encoding="utf-8", newline="\n")
    return mal or bool(malos)


def probar():
    for k in (1.05, .95, 1.1, .9, 1.15, .85):
        salta = total = 0
        for f in fichas():
            x = Ficha(f)
            filas = x.filas(range(1, 11))
            for v in VISTAS:
                otras = filas | {v: [escalar(c, k, x.pies) for c in filas[v]]}
                salta += any(abs(i - 1) > MARGEN for i in indices(medidas(otras, x.largo)[0], x.largo).values())
                total += 1
        print(f"una dirección al {k:.0%}: salta en {salta} de {total}", flush=True)


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    if "--corregir" in sys.argv:
        for ficha in sys.argv[sys.argv.index("--corregir") + 1:]:
            corregir(ficha)
    elif "--probar" in sys.argv:
        probar()
    else:
        sys.exit(1 if controlar() else 0)
