"""Los colores de un personaje, sacados de sus dibujos aprobados, y cómo llevar cualquier cuadro a esos colores. Saca el ruido y
los tintes del video: el pelo no cambia de tono de un cuadro a otro."""
import numpy as np
import cv2
from PIL import Image
from scipy.spatial import cKDTree

COLORES = 28
LUZ = .55   # la luz pesa menos que el tono: una sombra del video no cambia de color


def lab(rgb):
    x = cv2.cvtColor(np.asarray(rgb, np.uint8).reshape(-1, 1, 3), cv2.COLOR_RGB2LAB).reshape(-1, 3).astype(np.float32)
    return x * (LUZ, 1, 1)


def de(rutas, cuantos=COLORES):
    """Los colores más usados entre todos los dibujos, sin dejar afuera los poco usados pero muy distintos (lengua, colmillo, ojo)."""
    todos = []
    for r in rutas:
        im = Image.open(r).convert("RGBA")
        k = 400 / max(im.crop(im.getchannel("A").getbbox()).size)
        a = np.asarray(im.resize([round(v * k) for v in im.size], Image.NEAREST))
        todos.append(a[a[..., 3] > 200][:, :3])
    a = np.concatenate(todos)
    cajas, n = np.unique(a // 12, axis=0, return_inverse=True, return_counts=False)[:2]
    cuenta = np.bincount(n.ravel())
    media = np.stack([np.bincount(n.ravel(), a[:, c]) / cuenta for c in range(3)], 1)
    sirve = cuenta >= max(6, len(a) * .00004)
    media, cuenta = media[sirve], cuenta[sirve]
    L = lab(media.round())
    # siempre el que está más lejos de los elegidos, pesando cuánto se usa
    van = [int(cuenta.argmax())]
    lejos = np.linalg.norm(L - L[van[0]], axis=1)
    while len(van) < min(cuantos, len(media)):
        k = int((lejos * cuenta ** .22).argmax())
        van.append(k)
        lejos = np.minimum(lejos, np.linalg.norm(L - L[k], axis=1))
    return media[van].round().astype(np.uint8)


def tono(cuadros, paleta_de):
    """Corre el tono medio de cada cuadro al del diseño: un tramo filmado más amarillo vuelve al suyo."""
    ref = lab(np.asarray(paleta_de)[..., :3][np.asarray(paleta_de)[..., 3] > 200])
    pelo = lambda L: L[(L[:, 2] - 128 > 22)]
    meta = np.median(pelo(ref), 0)
    for c in cuadros:
        a = np.asarray(c).copy()
        m = a[..., 3] > 0
        L = cv2.cvtColor(a[..., :3], cv2.COLOR_RGB2LAB).astype(np.float32)
        x = L[m]
        p = x[x[:, 2] - 128 > 22]
        if len(p) > 200:
            falta = meta[1:] - np.median(p, 0)[1:]
            fuerza = np.clip((x[:, 2:] - 128) / max(np.median(p[:, 2]) - 128, 1), 0, 1.3)
            x[:, 1:] += falta * fuerza
            L[m] = x
        a[..., :3] = cv2.cvtColor(L.clip(0, 255).round().astype(np.uint8), cv2.COLOR_LAB2RGB)
        yield Image.fromarray(a)


ROJO = 158       # en el eje verde-rojo de Lab: la lengua, y también lo que deja el fondo magenta
CABEZA = .6      # de ahí para adelante puede haber boca


def llevar(cuadro, colores):
    """Cada píxel, al color aprobado más parecido. El rojo de la boca solo puede estar adelante."""
    a = np.asarray(cuadro).copy()
    ys, xs = np.nonzero(a[..., 3])
    suyos, L = lab(a[ys, xs][:, :3]), lab(colores)
    es_rojo = L[:, 1] > ROJO
    van = colores[cKDTree(L).query(suyos)[1]]
    if es_rojo.mean() < .3 and es_rojo.any():   # si el rojo es parte de su ropa, va en cualquier lado
        atras = xs < xs.min() + (xs.max() - xs.min()) * CABEZA
        van[atras] = colores[~es_rojo][cKDTree(L[~es_rojo]).query(suyos[atras])[1]]
    a[ys, xs, :3] = van
    return Image.fromarray(a)
