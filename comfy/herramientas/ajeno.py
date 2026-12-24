"""Busca en los cuadros algo que no estaba en los dibujos de partida: el modelo a veces inventa una planta, una piedra o un rastro.
Vale para cualquiera, porque no sabe qué busca. Mira tres cosas:
  - fondo: el fondo del video que se cuela en una mancha, como en el rastro de un machete que baja rápido;
  - colores: una mancha de un color que ninguna pose tiene, en el video antes de pasarlo a su paleta;
  - bulto: un cuadro en que la figura crece de golpe contra los que tiene al lado. También ve lo que copia sus colores.
Y al revés, faltas: un color que tiene en los demás cuadros y en el golpe no está, como un machete que se borró. Lo que se lanza falta a propósito.
Lo que cambia de forma a propósito, como una llama, está en los colores de su pose y crece de a poco.

    ajeno.py <ficha _action.tres> [...]     revisa hojas terminadas
"""
import re
import sys

import cv2
import numpy as np
from PIL import Image
from scipy import ndimage
from scipy.spatial import cKDTree

import paleta

LEJOS = 24     # cuánto se aparta de todos los colores de sus poses, sin contar la luz
BLANCO = 240
MANCHA = .004  # parte de la figura que ocupa la mancha más chica que importa
CRECE = 1.3    # la peor hoja buena llega a 1,18; una planta pegada al machete, a 1,67
AL_LADO = 4
FONDO = .015   # el rastro que menos se ve ocupa 2,4 % de la figura; el borde de una toma buena, hasta 1,2 %


def colores(cuadros, rutas):
    """Los cuadros con una mancha de un color que no está en esas poses, y cuántos píxeles tiene."""
    propios = cKDTree(paleta.lab(paleta.de(rutas, 60))[:, 1:])
    blancos = [np.asarray(Image.open(r).convert("RGBA")) for r in rutas]
    sin_blanco = all((b[..., :3].min(-1) > BLANCO)[b[..., 3] > 200].mean() < .002 for b in blancos)
    salen = {}
    for i, c in enumerate(cuadros):
        a = np.asarray(c.convert("RGBA"))
        m = a[..., 3] > 127
        L = paleta.lab(a[m][:, :3])
        raro = np.zeros(m.shape, bool)
        raro[m] = (propios.query(L[:, 1:])[0] > LEJOS) & (L[:, 0] > 25)
        if sin_blanco:   # el rastro de un filo
            raro |= m & (a[..., :3].min(-1) > BLANCO)
        z, n = ndimage.label(ndimage.binary_opening(raro, np.ones((3, 3))))
        if n and (mayor := int(ndimage.sum(raro, z, range(1, n + 1)).max())) > MANCHA * m.sum():
            salen[i] = mayor
    return salen


def fondo(cuadros):
    """Los cuadros del video crudo con una mancha magenta, el color del fondo, y qué parte de la figura ocupa."""
    salen = {}
    for i, c in enumerate(cuadros):
        a = np.asarray(c.convert("RGBA")).astype(int)
        m = a[..., 3] > 127
        cuela = ndimage.binary_opening(m & (np.minimum(a[..., 0], a[..., 2]) - a[..., 1] > 45), np.ones((3, 3)))
        z, n = ndimage.label(cuela)
        if n and (mayor := ndimage.sum(cuela, z, range(1, n + 1)).max() / m.sum()) > FONDO:
            salen[i] = round(float(mayor), 3)
    return salen


def bultos(cuadros):
    """Los cuadros en que la figura crece de golpe, y cuánto."""
    n = [int((np.asarray(c)[..., 3] > 127).sum()) for c in cuadros]
    salen = {}
    for i in range(1, len(n) - 1):
        cerca = n[max(0, i - AL_LADO):i] + n[i + 1:i + 1 + AL_LADO]
        if n[i] > CRECE * np.median(cerca):
            salen[i] = round(float(n[i] / np.median(cerca)), 2)
    return salen


TONOS = [[0, 40, 90, 140, 190, 256], [0, 118, 126, 132, 140, 155, 256], [0, 100, 118, 126, 134, 145, 165, 256]]


def faltas(cuadros, golpe):
    """Cuántos tonos de la figura desaparecen en los cuadros del golpe."""
    h = []
    for c in cuadros:
        a = np.asarray(c.convert("RGBA"))
        L = cv2.cvtColor(a[a[..., 3] > 127][:, :3].reshape(-1, 1, 3), cv2.COLOR_RGB2LAB).reshape(-1, 3).astype(float)
        h.append(np.histogramdd(L, TONOS)[0].ravel())
    h = np.array(h)
    otros = [i for i in range(len(h)) if i not in golpe]
    if not golpe or not otros:
        return 0
    antes, ahi = np.median(h[otros], 0), np.median(h[golpe], 0)
    return int(((antes > .012 * h[0].sum()) & (ahi < .15 * antes)).sum())


def golpe_de(ficha):
    """Los cuadros del golpe de una hoja que tiene algo en la mano. Sin nada en la mano, ninguno."""
    s = open(ficha, encoding="utf-8").read()
    if not re.search(r'holds = &"\w', s):
        return []
    fases = re.search(r"phases = .*\[(.*)\]\)", s)[1].split(",")
    hit = re.search(r"^hit = (\d+)", s, re.M)
    return [i for i, f in enumerate(fases) if int(f) == 4] or ([int(hit[1])] if hit else [])


def de_la_hoja(ficha):
    s = open(ficha, encoding="utf-8").read()
    im = Image.open(ficha.replace("_action.tres", ".png")).convert("RGBA")
    c, r = (int(re.search(rf"{k} = (\d+)", s)[1]) for k in ("columns", "rows"))
    w, h = im.width // c, im.height // r
    return [im.crop((k % c * w, k // c * h, k % c * w + w, k // c * h + h)) for k in range(len(re.search(r"phases = (.*)", s)[1].split(",")))]


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    malas = 0
    for ficha in sys.argv[1:]:
        cuadros = de_la_hoja(ficha)
        if b := bultos(cuadros):
            print(ficha, "tiene algo de más en:", b)
        if f := faltas(cuadros, golpe_de(ficha)):
            print(ficha, "le falta algo en el golpe (si lo lanza, está bien)")
        malas += bool(b or f)
    print(f"{len(sys.argv) - 1} hojas, {malas} para mirar")
    sys.exit(malas > 0)
