"""Elige solo el tramo del video, lo pasa a N cuadros y lo lleva a la celda. Sin nodos ni red: solo imágenes RGBA."""
import numpy as np
from PIL import Image
from scipy import ndimage
from scipy.spatial import cKDTree

CELDA = 256
ALTO = 191      # alto del personaje parado, en la celda
PISO = 226      # dónde pisa cuando está parado
CORRE = False
LENTO = False   # camina despacio: una vuelta entera ocupa casi todo el video   # al correr la vuelta es más corta, el cuerpo va más bajo y a veces no pisa ningún pie
VAIVEN = 3      # al caminar, la cabeza baja en promedio esto
REVOLEA = 45    # grados: un arma que se lleva derecha se inclina hasta 30 al correr
PEOR_EMPALME = 1.5   # salto del último cuadro al primero, comparado con el salto típico


def matriz(c, lado=96):
    """Cuadro premultiplicado y chico, para comparar."""
    a = np.asarray(c, np.float32) / 255
    a = a[..., :3] * a[..., 3:]
    f = a.shape[0] // lado
    return a[:lado * f, :lado * f].reshape(lado, f, lado, f, 3).mean((1, 3)) * 255


def caja(c):
    ys, xs = np.nonzero(np.asarray(c.getchannel("A")) > 127)
    return xs.min(), ys.min(), xs.max(), ys.max()


def cuerpo(c):
    """Máscara del cuerpo, sin lo fino que sobresale: una lanza o unas plumas no son la altura de la persona."""
    a = np.asarray(c.getchannel("A")) > 127
    f = max(1, a.shape[0] // 256)
    zonas, k = ndimage.label(ndimage.binary_opening(a[::f, ::f], np.ones((8, 8))))
    if not k:
        return a
    tam = ndimage.sum_labels(np.ones_like(zonas), zonas, range(1, k + 1))
    # con tobillos finos los pies quedan sueltos: se suma lo que está debajo del torso
    torso = tam.argmax() + 1
    ys, xs = np.nonzero(zonas == torso)
    partes = [torso]
    for z in range(1, k + 1):
        zy, zx = np.nonzero(zonas == z)
        if zy.mean() > ys.mean() + np.ptp(ys) * .3 and np.mean((zx >= xs.min()) & (zx <= xs.max())) > .6:
            partes.append(z)
    m = np.isin(zonas, partes).repeat(f, 0).repeat(f, 1)
    return a & np.pad(m, ((0, max(0, a.shape[0] - m.shape[0])), (0, max(0, a.shape[1] - m.shape[1]))))[:a.shape[0], :a.shape[1]]


def caja_cuerpo(c):
    ys, xs = np.nonzero(cuerpo(c))
    return xs.min(), ys.min(), xs.max(), ys.max()


def suave(v):
    v = np.asarray(v, float)
    return np.convolve(np.pad(v, 1, mode="edge"), [.25, .5, .25], "valid")


def pierna(cuadros, vista):
    """Señal por cuadro que llega a su máximo cuando la pierna IZQUIERDA está adelante. Vale para cualquiera de dos piernas.

    De frente y de espalda, en ese momento el pie de la derecha de la pantalla es el más bajo.
    De costado y en diagonal los pies están más separados; cuál de los dos va adelante lo dice `separa_pasos`.
    """
    x0, y0, x1, y1 = caja_cuerpo(cuadros[0])
    alto, cx = y1 - y0, (x0 + x1) / 2
    señal = []
    for c in cuadros:
        a = cuerpo(c)
        pies = a[int(y1 - alto * .22):]
        ys, xs = np.nonzero(pies)
        if not xs.size:   # en pleno salto no hay pies tan abajo: vale lo del cuadro anterior
            señal.append(señal[-1] if señal else 0)
            continue
        if vista in "SN":
            der, izq = ys[xs > cx], ys[xs <= cx]
            señal.append((der.max() if der.size else 0) - (izq.max() if izq.size else 0))
        else:
            señal.append(xs.max() - xs.min())
    return suave(señal) / alto


def picos(s, radio=4):
    return [t for t in range(3, len(s) - 1) if s[t] >= s[max(0, t - radio):t + radio + 1].max() - 1e-9]


def brillo_adelante(c, y1, alto):
    """Brillo del pie de adelante menos el de atrás: el lejano se dibuja más oscuro."""
    a = np.asarray(c, float)
    m = a[int(y1 - alto * .2):]
    op = cuerpo(c)[int(y1 - alto * .2):]
    xs = np.nonzero(op)[1]
    q = (xs.max() - xs.min()) * .35
    luz = m[..., :3].mean(-1)
    x = np.arange(m.shape[1])[None, :]
    return luz[op & (x > xs.max() - q)].mean() - luz[op & (x < xs.min() + q)].mean()


def izquierda_adelante(cuadros, vista, s):
    """Picos en los que la pierna izquierda va adelante, y cuán clara es la diferencia (0 a 1)."""
    ps = picos(s)
    if vista in "SN":
        buenos = [p for p in ps if s[p] > 0]
        return buenos, min(1, 10 * float(np.ptp(s)))
    if vista == "E":
        _, y0, _, y1 = caja_cuerpo(cuadros[0])
        v = {p: -brillo_adelante(cuadros[p], y1, y1 - y0) for p in ps}
    else:  # SE: el paso más abierto en pantalla es el de la izquierda; NE: el más cerrado
        v = {p: s[p] if vista == "SE" else -s[p] for p in ps}
    if len(v) < 2:
        return ps, 0.
    lo, hi = min(v.values()), max(v.values())
    corte = (lo + hi) / 2
    buenos = [p for p in ps if v[p] > corte]
    a, b = np.mean([v[p] for p in buenos]), np.mean([v[p] for p in ps if p not in buenos] or [lo])
    return buenos, min(1, float((a - b) / (abs(a) + abs(b) + 1e-6)) * 2)


def elegir(cuadros, vista, n=10, bucle=True, minimo=14, maximo=34):
    """Devuelve los índices elegidos y las medidas para decidir si sirve."""
    if CORRE:
        minimo, maximo = 10, 20
    chicos = np.stack([matriz(c) for c in cuadros]).reshape(len(cuadros), -1)
    T = len(cuadros)
    if not bucle:
        paso = np.abs(chicos[1:] - chicos[:-1]).mean(1)
        vivos = np.nonzero(suave(paso) > max(.15 * paso.max(), 1e-6))[0]
        ini, fin = (max(0, vivos[0] - 1), min(T - 1, vivos[-1] + 1)) if vivos.size else (0, T - 1)
        return [round(ini + i * (fin - ini) / (n - 1)) for i in range(n)], {"inicio": int(ini), "largo": int(fin - ini)}
    D = np.stack([np.abs(chicos - c).mean(1) for c in chicos])
    s = pierna(cuadros, vista)
    inicios, claridad = izquierda_adelante(cuadros, vista, s)
    fase = inicios
    if LENTO:   # puede empezar en cualquier momento: después se gira para arrancar con la izquierda adelante
        inicios, minimo, maximo = range(1, T), 32, T - 3
    opciones = []
    for t in inicios:
        for L in range(minimo, maximo + 1):
            if t + L + 1 < T:
                empalme = np.mean([D[t + k, t + L + k] for k in (-1, 0, 1)])
                idx = [round(t + i * L / n) for i in range(n)]
                saltos = [D[idx[i], idx[i + 1]] for i in range(n - 1)]
                cierre = D[idx[-1], idx[0]] / np.median(saltos)
                todos = np.array(saltos + [D[idx[-1], idx[0]]])
                # que empalme, y que los diez pasos sean parejos: ni saltos ni cuadros repetidos
                costo = empalme / np.median(saltos) + todos.std() / todos.mean() + .5 * abs(cierre - 1)
                opciones.append((costo, idx, t, L, cierre, empalme))
    if not opciones:
        return None, {"error": "no encontré un ciclo completo"}
    _, idx, t, L, cierre, empalme = min(opciones, key=lambda o: o[0])
    if LENTO and len(fase):
        k = min(range(n), key=lambda i: min(abs(idx[i] - f - v) for f in fase for v in (-L, 0, L)))
        idx = idx[k:] + idx[:k]
    return idx, {"inicio": int(t), "largo": L, "cierre": round(float(cierre), 2), "empalme": round(float(empalme), 2), "claridad_pierna": round(claridad, 2)}


def sin_magenta(c):
    """Saca el fondo que quedó encerrado entre el pelo, las plumas o el brazo y el arma."""
    a = np.asarray(c).copy()
    exceso = np.minimum(a[..., 0], a[..., 2]).astype(int) - a[..., 1]
    a[exceso > 50] = 0
    resto = exceso > 15  # borde teñido: se le quita el tinte
    for k in (0, 2):
        a[..., k][resto] = np.minimum(a[..., k][resto], a[..., 1][resto].astype(int) + 15)
    return Image.fromarray(a, "RGBA")


def a_celdas(cuadros, idx, parado, bucle=True):
    """Achica, alinea y recorta. Una sola escala y un solo corrimiento por animación: así se conserva el vaivén del paso."""
    _, y0, _, y1 = caja_cuerpo(parado)
    escala = ALTO / (y1 - y0 + 1)
    chicos = []
    for i in idx:
        a = np.asarray(sin_magenta(cuadros[i]), np.float32) / 255
        lado = round(a.shape[0] * escala)
        canales = [np.asarray(Image.fromarray(ch).resize((lado, lado), Image.BOX)) for ch in (a[..., 0] * a[..., 3], a[..., 1] * a[..., 3], a[..., 2] * a[..., 3], a[..., 3])]
        alfa = canales[3]
        color = np.stack(canales[:3], -1) / np.maximum(alfa, 1e-3)[..., None]
        color = np.dstack([color.clip(0, 1) * 255, (alfa > .5) * 255.]).round().astype(np.uint8)
        # motas sueltas: lo que no toca al cuerpo y es chico
        zonas, k = ndimage.label(color[..., 3] > 0, np.ones((3, 3)))
        if k > 1:
            tam = ndimage.sum_labels(np.ones_like(zonas), zonas, range(1, k + 1))
            for z in np.nonzero(tam < tam.max() * .01)[0]:
                color[zonas == z + 1] = 0
        color[color[..., 3] == 0] = 0
        chicos.append(Image.fromarray(color, "RGBA"))
    cajas, torsos = [caja(c) for c in chicos], [caja_cuerpo(c) for c in chicos]
    # se alinea por la cabeza: con la misma escala, parado pisa en PISO, y al girar la cabeza no salta
    dy = PISO - ALTO + 1 + VAIVEN - round(np.mean([b[1] for b in torsos]))
    if CORRE and bucle:   # el pie más bajo de toda la vuelta es el que pisa
        dy = PISO - max(b[3] for b in torsos)
    # el centro sale de la mitad de arriba: los brazos y las piernas lo moverían
    centros = []
    for c, b in zip(chicos, torsos):
        arriba = np.nonzero(cuerpo(c)[b[1]:b[1] + (b[3] - b[1]) // 3])[1]
        centros.append((arriba.min() + arriba.max()) / 2)
    dx = CELDA // 2 - round(np.mean(centros))
    if not bucle:  # al agacharse o caer la cabeza baja: manda la pose inicial
        px0, _, px1, py1 = caja_cuerpo(parado)
        dy, dx = PISO - round(py1 * escala), CELDA // 2 - round((px0 + px1) / 2 * escala)
    salida = []
    for c in chicos:
        celda = Image.new("RGBA", (CELDA, CELDA))
        celda.paste(c, (dx, dy))
        salida.append(celda)
    corte = any(b[0] + dx < 1 or b[1] + dy < 1 or b[2] + dx > CELDA - 2 or b[3] + dy > CELDA - 2 for b in cajas)
    borde = any(b[0] < 2 or b[1] < 2 or b[2] > cuadros[0].width - 3 for b in (caja(cuadros[i]) for i in idx))
    return salida, {"escala": round(float(escala * 3), 3), "se_corta": bool(corte or borde)}


def mal_color(imagen, modelo):
    """Si salió más claro, más oscuro o con otros colores que el original. El brillo promedio no alcanza: un dibujo lavado casi no lo cambia."""
    a, b = (np.asarray(x.resize((x.width // 4, x.height // 4), Image.NEAREST)) for x in (imagen, modelo))
    a, b = (x[x[..., 3] > 127][:, :3].astype(float) for x in (a, b))
    claro = np.percentile(a.mean(1), 90) / np.percentile(b.mean(1), 90)
    lejos = (cKDTree(b).query(a, k=8)[0].mean(1) > 20).mean()
    return [f"cambió el color (lo claro, {claro:.2f} veces; {lejos:.0%} de colores nuevos)"] if not .6 < claro < 1.22 or lejos > .15 else []


def _miniatura(imagen, lado=32):
    """El cuerpo centrado y chico, para comparar poses."""
    ys, xs = np.nonzero(cuerpo(imagen))
    a = np.asarray(imagen, float)[ys.min():ys.max() + 1, xs.min():xs.max() + 1].copy()
    a[..., :3] *= a[..., 3:] / 255
    n = max(a.shape[:2])
    b, y, x = np.zeros((n, n, 4)), (n - a.shape[0]) // 2, (n - a.shape[1]) // 2
    b[y:y + a.shape[0], x:x + a.shape[1]] = a
    return np.asarray(Image.fromarray(b.astype(np.uint8)).resize((lado, lado), Image.BOX), float)


def distancia(a, b):
    """0 = el mismo dibujo; dos vistas distintas del mismo personaje dan más de 12."""
    return float(np.abs(_miniatura(a) - _miniatura(b)).mean())


def sin_girar(vista, nueva, vistas):
    """Si el dibujo nuevo quedó casi igual a otra vista: el modelo a veces devuelve la misma sin girarla."""
    lejos = {v: distancia(nueva, x) for v, x in vistas.items() if v != vista}
    iguales = [v for v, d in lejos.items() if d < 11]
    # de espalda es fácil que quede a medio girar: se parece mucho más a la diagonal que al frente
    if vista == "N" and "NE" in lejos and "S" in lejos and lejos["NE"] < .7 * lejos["S"]:
        iguales.append("NE")
    return [f"quedó como la vista {iguales[0]}"] if iguales else []


def se_dio_vuelta(vista, cuadro, vistas):
    """En un video, si el cuadro se parece más a otra dirección que a la suya."""
    lejos = {v: distancia(cuadro, x) for v, x in vistas.items()}
    cerca = min(lejos, key=lejos.get)
    if {cerca, vista} == {"S", "N"}:   # de frente y de espalda la silueta es la misma: eso lo dice la placa
        return None
    return [f"mira como la vista {cerca}"] if cerca != vista else []


def angulo_del_arma(c):
    """Cuánto se aparta de la vertical lo largo y fino que lleva en la mano, en grados. None si no se ve."""
    a = np.asarray(c.getchannel("A")) > 127
    fino = a & ~ndimage.binary_opening(a, np.ones((8, 8)))
    zonas, k = ndimage.label(fino, np.ones((3, 3)))
    mejor = None
    for z in range(1, k + 1):
        ys, xs = np.nonzero(zonas == z)
        if len(ys) < 40:
            continue
        ancho, v = np.linalg.eigh(np.cov(np.stack([xs, ys])))
        if ancho[0] * 9 < ancho[1] and (mejor is None or ancho[1] > mejor[0]):
            mejor = ancho[1], abs((np.degrees(np.arctan2(v[0, 1], v[1, 1])) + 90) % 180 - 90)
    return None if mejor is None else float(mejor[1])


def revolea(celdas):
    peor = max((g for g in map(angulo_del_arma, celdas) if g is not None), default=0)
    return [f"revolea el arma (llega a {peor:.0f} grados)"] if peor > REVOLEA else []


def problemas(celdas, medidas, bucle, arma=False):
    """Lo que obliga a regenerar. Lista vacía = pasa."""
    malos = []
    if bucle and medidas["cierre"] > PEOR_EMPALME:
        malos.append(f"el bucle salta (cierre {medidas['cierre']})")
    if medidas["se_corta"]:
        malos.append("se sale del cuadro")
    if bucle:
        altos = [int(b[3] - b[1] + 1) for b in map(caja_cuerpo, celdas)]
        medidas["altos"] = [int(min(altos)), int(max(altos))]
        if not ALTO * (.8 if CORRE else .9) <= np.mean(altos) <= ALTO * 1.1:
            malos.append(f"cambia de tamaño (alto medio {np.mean(altos):.0f})")
        areas = [np.count_nonzero(cuerpo(c)) for c in celdas]
        if min(areas) < .8 * np.median(areas):
            malos.append("a un cuadro le falta una parte")
        if arma:
            malos += revolea(celdas)
    return malos
