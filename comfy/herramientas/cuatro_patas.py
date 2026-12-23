"""Lo que cambia en la hoja cuando el personaje es un animal de cuatro patas: qué se pide, qué se revisa y cómo se elige el bucle.
Se usa desde hoja.py con --patas 4.

Regla de arranque: la pata delantera IZQUIERDA adelante, el mismo lado con que arrancan las personas.
"""
import numpy as np
from PIL import Image
from scipy import ndimage

import tramo
from caras import preguntar

ESCALA = 1 / 3   # el video se filma al tamaño final: 3 píxeles por cada uno de la celda
PISO_CENTRO = 212   # altura, en la celda, del medio entre las patas de adelante y las de atrás
AL_CORRER = .8      # tamaño al que se lo filma corriendo; en la ficha del juego, `size` se divide por esto
MEDIO_LARGO = 28    # de frente y de espalda: cuánto más abajo pisan las patas que están más cerca

CAMARA = {"S": "straight front view, the animal walks toward the viewer: head and chest in front, both open amber eyes clearly drawn, the body foreshortened behind the head, tail behind",
          "SE": "three-quarter front view, head toward the lower right, rump toward the upper left, face clearly drawn",
          "E": "exact side view in profile, head on the right, tail on the left, all four paws on one horizontal line, one amber eye clearly drawn",
          "NE": "three-quarter back view, the animal walks away from the viewer: rump and tail near the viewer at the lower left, head farther away toward the upper right, looking away, face hidden",
          "N": "straight back view, the animal walks away from the viewer: rump, hind legs and tail in front, the back of the head and the ears seen beyond the back, face hidden"}
MOVIMIENTOS = {"caminar": ("walks in place, like a video game walk cycle on a treadmill. A calm, natural four-legged feline walk that starts immediately and stays steady, continuous and evenly timed "
                           "for the whole clip: each of the four paws lifts, swings forward and lands in turn, legs bending clearly, the head level, the tail swaying a little"),
               "correr": ("gallops in place, like a video game run cycle on a treadmill. A fast, natural big cat gallop with very long strides that starts immediately and stays steady, continuous and evenly "
                          "timed for the whole clip: the body gathers with the four paws together under the belly, then the hind legs push and it stretches out fully in the air with the front legs reaching far "
                          "forward and the hind legs far behind, over and over, the spine flexing, the head level, the tail stretched back"),
               "quieto": "stands in place on its four legs in a calm idle loop, breathing slowly, the tail tip moving a little, paws planted"}
ORIGEN = {"S": ["SE"], "E": ["SE"], "NE": ["SE"], "N": ["NE", "SE"]}

# (pregunta, lo que tiene que contestar)
CONTROL = {"S": [("Is this animal facing toward the viewer, with both eyes visible? Answer only yes or no.", "yes")],
           "SE": [("Is this animal's face visible? Answer only yes or no.", "yes"), ("Is this animal's head on the left side or on the right side of the image? Answer only left or right.", "right")],
           "E": [("Is this animal seen in side profile? Answer only yes or no.", "yes"), ("Is this animal's head on the left side or on the right side of the image? Answer only left or right.", "right")],
           "NE": [("Is this animal seen from behind, walking away from the viewer? Answer only yes or no.", "yes"), ("Is this animal's head on the left side or on the right side of the image? Answer only left or right.", "right")],
           "N": [("Is this animal seen from behind, walking away from the viewer? Answer only yes or no.", "yes"), ("Is any eye of this animal visible? Answer only yes or no.", "no")]}
PATAS = "How many legs of this animal are visible? Answer only with a number."


def texto_vista(vista):
    return (f"Show the exact same pixel art animal from <image1> in a new orientation, as another frame of the same game sprite sheet. New orientation: {CAMARA[vista]}. "
            "Keep identical: the species, fur colors, markings, body proportions, size of the head and thickness of the legs, scale, thick dark outline, lighting and square pixel size. "
            "The camera is slightly raised, exactly the same camera height as <image1>. Standing calmly on its four legs, exactly four legs. "
            "The whole animal is inside the image, tail included. Plain flat light gray background, no shadow, no text, only one animal.")


def texto_video(vista, accion, bucle):
    return (f"The exact pixel art animal from the reference image, in {CAMARA[vista]}. It {accion}. The animal never turns and never changes direction. "
            + ("The motion repeats without stopping. " if bucle else "The action happens once, starting right away, and ends in a still pose. ")
            + "It always has exactly four legs. The body stays centered in the frame and the same size. Same head, fur and markings as the reference in every frame, same crisp square pixels and thick dark outline. "
            "Flat solid pure magenta background, no ground, no shadow, no effects. Fixed camera, no zoom, no pan, no rotation.")


def _entero(imagen):
    b = imagen.crop(imagen.getchannel("A").getbbox())
    f = 900 / max(b.size)
    b = b.resize((round(b.width * f), round(b.height * f)), Image.NEAREST)
    fondo = Image.new("RGBA", (960, 960), (238, 238, 238, 255))
    fondo.alpha_composite(b, ((960 - b.width) // 2, (960 - b.height) // 2))
    return fondo.convert("RGB")


def mal_girado(vista, imagen, contar=True):
    """Lo que no cumple un dibujo quieto o un cuadro: hacia dónde mira y cuántas patas se le ven."""
    casos = CONTROL[vista] + ([(PATAS, None)] if contar else [])
    dicho = preguntar([(p, _entero(imagen)) for p, _ in casos])
    malos = [f"no mira para donde debe ({p.split('?')[0]}: {r})" for (p, bien), r in zip(casos, dicho) if bien and not r.startswith(bien)]
    if contar:
        n = int("".join(x for x in dicho[-1] if x.isdigit())[:2] or 0)
        # de frente y de espalda, un par puede quedar tapado por el otro
        if n > 4 or n < (2 if vista in "SN" else 4):
            malos.append(f"se le ven {n} patas")
    return malos


def _abajo(m):
    """La franja donde están las patas de esa mitad del cuerpo."""
    ys = np.nonzero(m.any(1))[0]
    y1 = ys.max()
    r = m.copy()
    r[:int(y1 - m.shape[0] * .075)] = False
    return r


def pata(cuadros, vista):
    """Señal por cuadro que llega a su máximo cuando la pata que manda está adelante; de espalda, la trasera izquierda."""
    x0, y0, x1, y1 = tramo.caja_cuerpo(cuadros[0])
    cx, lado = (x0 + x1) // 2, cuadros[0].width
    señal = []
    for c in cuadros:
        a = np.asarray(c.getchannel("A")) > 127
        if vista in "SN":
            der, izq = np.nonzero(a[:, cx:x1].any(1))[0], np.nonzero(a[:, x0:cx].any(1))[0]
            señal.append(int(der.max()) - int(izq.max()))
        else:  # las delanteras están en la mitad derecha
            m = a.copy()
            m[:, :cx] = False
            xs = np.nonzero(_abajo(m))[1]
            ancho = int(np.ptp(xs))
            señal.append(-ancho if vista == "NE" else ancho)
    return tramo.suave(señal) / lado


def _lejana_adelante(c, vista):
    """De costado las dos se ven igual de separadas: la del fondo se dibuja más oscura."""
    x0, _, x1, _ = tramo.caja_cuerpo(c)
    a = np.asarray(c, float)
    m = a[..., 3] > 127
    m[:, :(x0 + x1) // 2] = False
    f = _abajo(m)
    xs = np.nonzero(f)[1]
    q, x, luz = np.ptp(xs) * .35, np.arange(a.shape[1])[None, :], a[..., :3].mean(-1)
    return luz[f & (x < xs.min() + q)].mean() - luz[f & (x > xs.max() - q)].mean()


def elegir(cuadros, vista, n=10, bucle=True, minimo=20, maximo=44):
    if not bucle:
        return tramo.elegir(cuadros, vista, n, False)
    if tramo.CORRE:
        minimo, maximo = 10, 20
    chicos = np.stack([tramo.matriz(c) for c in cuadros]).reshape(len(cuadros), -1)
    D = np.stack([np.abs(chicos - c).mean(1) for c in chicos])
    s = pata(cuadros, vista)
    ps = [p for p in tramo.picos(s, 5) if s[p] > (s.min() + s.max()) / 2]
    if vista == "E" and len(ps) > 1:
        v = {p: _lejana_adelante(cuadros[p], vista) for p in ps}
        ps = [p for p in ps if v[p] >= (min(v.values()) + max(v.values())) / 2]
    opciones = []
    for t0 in ps:
        for L in range(minimo, maximo + 1):
            # de espalda se ve la trasera: la delantera del mismo lado llega un cuarto de vuelta después
            t = t0 + round(L / 4) if vista == "N" else t0
            if t + L + 1 < len(cuadros):
                empalme = np.mean([D[t + k, t + L + k] for k in (-1, 0, 1)])
                idx = [round(t + i * L / n) for i in range(n)]
                saltos = np.array([D[idx[i], idx[(i + 1) % n]] for i in range(n)])
                medio = np.median(saltos[:-1])
                opciones.append((empalme / medio + saltos.std() / saltos.mean(), idx, {
                    "inicio": int(t), "largo": L, "cierre": round(float(saltos[-1] / medio), 2), "empalme": round(float(empalme / medio), 2),
                    "claridad_pata": round(float(np.ptp(s)), 3)}))
    if not opciones:
        return None, {"error": "no encontré un ciclo completo"}
    return min(opciones, key=lambda o: o[0])[1:]


def contornear(color):
    """El borde de la figura, oscuro y de un píxel, como el de las personas: al achicar se perdía."""
    m = color[..., 3] > 0
    borde = m & ~ndimage.binary_erosion(m, ndimage.generate_binary_structure(2, 1), border_value=1)
    color[borde, :3] = (color[borde, :3] * .22).astype(np.uint8)
    return color


def _piso_sin_cola(c):
    """De espalda la cola cuelga hasta más abajo que las patas: el piso es la última franja más ancha que una cola."""
    return int(np.nonzero((np.asarray(c.getchannel("A")) > 0).sum(1) > 18)[0].max())


def a_celdas(cuadros, idx, vista, escala=1.0):
    chicos = []
    for i in idx:
        a = np.asarray(tramo.sin_magenta(cuadros[i]), np.float32) / 255
        lado = round(a.shape[0] * ESCALA * escala)
        r, g, b, alfa = [np.asarray(Image.fromarray(k).resize((lado, lado), Image.BOX)) for k in (a[..., 0] * a[..., 3], a[..., 1] * a[..., 3], a[..., 2] * a[..., 3], a[..., 3])]
        c = (np.stack([r, g, b], -1) / np.maximum(alfa, 1e-3)[..., None]).clip(0, 1) * 255
        c = np.dstack([c, (alfa > .5) * 255.]).round().astype(np.uint8)
        zonas, k = ndimage.label(c[..., 3] > 0, np.ones((3, 3)))
        tam = ndimage.sum_labels(np.ones_like(zonas), zonas, range(1, k + 1))
        c[zonas != tam.argmax() + 1] = 0
        chicos.append(Image.fromarray(contornear(c), "RGBA"))
    cajas, cuerpos = np.array([tramo.caja(c) for c in chicos]), np.array([tramo.caja_cuerpo(c) for c in chicos])
    x0, x1 = cuerpos[:, 0].mean(), cuerpos[:, 2].mean()
    if vista in "SN":
        dx, dy = tramo.CELDA // 2 - round((x0 + x1) / 2), PISO_CENTRO + MEDIO_LARGO - int(np.median([_piso_sin_cola(c) for c in chicos]))
    else:
        dx = tramo.CELDA // 2 - round((cajas[:, 0].min() + cajas[:, 2].max()) / 2)
        pisos = []
        for c in chicos:
            a = np.asarray(c.getchannel("A")) > 0
            a[:, :int(x0)] = False   # la cola no pisa
            cx = int((x0 + x1) / 2)
            pisos.append([np.nonzero(a[:, :cx].any(1))[0].max(), np.nonzero(a[:, cx:].any(1))[0].max()])
        # al correr, a veces no pisa ninguna
        dy = PISO_CENTRO - round(float((np.percentile(pisos, 85, 0) if tramo.CORRE else np.median(pisos, 0)).mean()))
    if tramo.CORRE and vista in "SN":   # el salto lo mueve mucho para arriba y para abajo: que entre con cola y todo
        dy = min(int(dy), tramo.CELDA - 4 - int(cajas[:, 3].max()))
    celdas = []
    for c in chicos:
        celda = Image.new("RGBA", (tramo.CELDA,) * 2)
        celda.paste(c, (int(dx), int(dy)))
        celdas.append(celda)
    corte = cajas[:, 0].min() + dx < 1 or cajas[:, 2].max() + dx > 254 or cajas[:, 1].min() + dy < 1 or cajas[:, 3].max() + dy > 254
    borde = any(b[0] < 2 or b[1] < 2 or b[2] > cuadros[0].width - 3 or b[3] > cuadros[0].height - 3 for b in (tramo.caja(cuadros[i]) for i in idx))
    return celdas, {"se_corta": bool(corte or borde)}


def problemas(celdas, medidas, bucle):
    malos = []
    if bucle and medidas["cierre"] > tramo.PEOR_EMPALME:
        malos.append(f"el bucle salta (cierre {medidas['cierre']})")
    if medidas["se_corta"]:
        malos.append("se sale del cuadro")
    if bucle:
        altos = [int(b[3] - b[1] + 1) for b in map(tramo.caja_cuerpo, celdas)]
        areas = [np.count_nonzero(np.asarray(c)[..., 3]) for c in celdas]
        medidas["altos"], medidas["area"] = [min(altos), max(altos)], int(np.median(areas))
        if max(altos) > min(altos) * (1.6 if tramo.CORRE else 1.2):
            malos.append(f"cambia de tamaño (alto de {min(altos)} a {max(altos)})")
        if min(areas) < (.65 if tramo.CORRE else .8) * np.median(areas):
            malos.append("a un cuadro le falta una parte")
    return malos


def girado_en_video(vista, cuadro, vistas):
    """Se compara con los dibujos quietos; si faltan, o si es frente contra espalda, se le pregunta a la placa."""
    malos = tramo.se_dio_vuelta(vista, cuadro, vistas) if len(vistas) == 5 else None
    return mal_girado(vista, cuadro, contar=False) if malos is None else malos


def revisar_giro(hechas, vistas):
    """En el video no tiene que darse vuelta: se miran dos cuadros de cada dirección."""
    for v, h in hechas.items():
        if h["celdas"]:
            for i in (0, len(h["celdas"]) // 2):
                h["problemas"] += [f"cuadro {i + 1}: {m}" for m in girado_en_video(v, h["celdas"][i], vistas)]
