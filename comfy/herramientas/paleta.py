"""Los colores de un personaje, sacados de sus dibujos aprobados, y cómo llevar cualquier cuadro a esos colores. Saca el ruido y
los tintes del video: el pelo no cambia de tono de un cuadro a otro."""
import numpy as np
import cv2
from PIL import Image
from scipy import ndimage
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
ESTELA = 250     # píxeles del video: más chico puede ser un brillo del arma
CABEZA = .6      # de ahí para adelante puede haber boca


def viste_de_rojo(diseño):
    """Si el rojo es de su ropa. Si el diseño, con la boca cerrada, no tiene, el rojo solo puede ser la boca."""
    a = np.asarray(diseño)
    return bool((lab(a[a[..., 3] > 200][:, :3])[:, 1] > ROJO).mean() > .003)


def sin_estela(cuadros):
    """Saca las estelas blancas que el video dibuja al golpear. Al primer cuadro se le borra, y lo que tapaba sale del primero que
    vuelve a estar limpio; los demás, donde el arma misma está desfigurada, son directamente ese."""
    ms = []
    for c in cuadros:
        a = np.asarray(c)
        claro = (a[..., 3] > 0) & (a[..., :3].min(2) > 185) & (np.ptp(a[..., :3].astype(int), axis=2) < 30)
        z, n = ndimage.label(claro, np.ones((3, 3)))
        blanco = ndimage.sum(a[..., :3].min(2) > 236, z, range(1, n + 1)) if n else []
        ms.append(ndimage.binary_dilation(np.isin(z, 1 + np.flatnonzero(np.asarray(blanco) > ESTELA)), iterations=5))
    limpios = [i for i, m in enumerate(ms) if not m.any()]
    for i, m in enumerate(ms):
        sigue = next((k for k in limpios if k > i), None)
        if not m.any() or sigue is None:
            continue
        if i and ms[i - 1].any():
            cuadros[i] = cuadros[sigue]
            continue
        a, b = np.asarray(cuadros[i]).copy(), np.asarray(cuadros[sigue])
        abajo = np.arange(len(m))[:, None] > np.nonzero(b[..., 3].any(1))[0].mean()   # las piernas ya están en su lugar; los brazos, no
        a[m] = np.where((abajo & m)[..., None], b, 0)[m]
        z, n = ndimage.label(a[..., 3] > 0, np.ones((3, 3)))
        a[(z > 0) & (z != 1 + np.argmax(ndimage.sum(z > 0, z, range(1, n + 1))))] = 0
        cuadros[i] = Image.fromarray(a)
    return cuadros


def llevar(cuadro, colores, de_rojo=False):
    """Cada píxel, al color aprobado más parecido. El rojo de la boca solo puede estar adelante."""
    a = np.asarray(cuadro).copy()
    ys, xs = np.nonzero(a[..., 3])
    suyos, L = lab(a[ys, xs][:, :3]), lab(colores)
    es_rojo = L[:, 1] > ROJO
    van = colores[cKDTree(L).query(suyos)[1]]
    if es_rojo.any() and not de_rojo:
        atras = xs < xs.min() + (xs.max() - xs.min()) * CABEZA
        van[atras] = colores[~es_rojo][cKDTree(L[~es_rojo]).query(suyos[atras])[1]]
    a[ys, xs, :3] = van
    return Image.fromarray(a)
