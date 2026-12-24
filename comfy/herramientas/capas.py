"""Arma efectos por capas, como en los juegos: cada golpe es ataque seco, cuerpo grave, material y cola, todo en el mismo
instante. El silbido del arma va aparte: crece y termina justo en el golpe. Todos comparten el mismo espacio.

    python capas.py <carpeta con los originales> [<otra> ...] --salida <carpeta> [--solo <nombre> ...]

Las grabaciones reales son de Kenney (CC0, ver CREDITOS.md); van en comfy/audio-capas. Cada sonido es una función de RECETAS que
devuelve la onda y a cuántos segundos cae el golpe: ese número es el `Hits At` de su ficha, y lo controla una prueba.
Si se hacen varias versiones, la receta recibe cuál, y cambia de grabaciones y de tono."""
import sys, wave
from pathlib import Path
import numpy as np
from scipy.signal import butter, resample, sosfilt
from escuchar import leer

R = 44100
AZAR = np.random.default_rng(7)
CARPETAS = []


def t(segundos):
    return np.arange(int(segundos * R)) / R


def ruido(segundos, desde, hasta):
    return sosfilt(butter(2, (desde, hasta), "band", fs=R, output="sos"), AZAR.standard_normal(int(segundos * R)))


def baja(segundos, ataque=0.001):
    """Envolvente de un golpe: sube en `ataque` y cae 60 dB en `segundos`."""
    x = t(segundos)
    return np.minimum(1, x / ataque) * 10 ** (-3 * x / segundos)


def grave(segundos, desde, hasta):
    """El cuerpo: un tono que cae rápido, como un parche. Se siente más de lo que se oye."""
    x = t(segundos)
    tono = hasta + (desde - hasta) * np.exp(-x / 0.025)
    return np.sin(2 * np.pi * np.cumsum(tono) / R) * baja(segundos, 0.002)


def original(nombre, desde=0.0, hasta=60.0, semitonos=0):
    x, ritmo = leer(next(c / f"{nombre}{f}" for c in CARPETAS for f in (".flac", ".ogg") if (c / f"{nombre}{f}").exists()))
    x = x.mean(axis=0)[int(desde * ritmo):int(hasta * ritmo)]
    return resample(x, int(len(x) * R / ritmo / 2 ** (semitonos / 12)))


def parejo(x):
    return x / np.abs(x).max()


def desde_el_pico(x, antes=0.001):
    return x[max(0, int(np.abs(x).argmax() - antes * R)):]


def mezclar(largo, *capas):
    """Cada capa: (onda, segundo en que empieza, decibeles)."""
    y = np.zeros(int(largo * R))
    for x, inicio, db in capas:
        a = int(inicio * R)
        x = parejo(x)[:len(y) - a]
        y[a:a + len(x)] += x * 10 ** (db / 20)
    return y


def apretar(x, fuerza):
    """Saturación suave: más cuerpo y más volumen con el mismo pico."""
    return parejo(np.tanh(fuerza * parejo(x)))


def acentuar(x, golpe, cuanto=0.7):
    """Lo más fuerte es el instante del golpe: ahí se siente que toca."""
    antes, despues = x[:int(golpe * R)] * 0.85, x[int(golpe * R):]
    return np.concatenate([antes, despues * (1 + cuanto * np.exp(-np.arange(len(despues)) / (0.018 * R)))])


def espacio(x, cuanto=-20):
    """El mismo claro de selva para todos: tres rebotes y una cola corta y oscura, distinta en cada oído."""
    lados = []
    oidos = np.pad(np.atleast_2d(x), ((0, 0), (0, int(0.3 * R))))
    for oido, (semilla, demoras) in enumerate(((1, (0.017, 0.029, 0.043)), (2, (0.021, 0.033, 0.051)))):
        x = oidos[min(oido, len(oidos) - 1)]
        cola = np.random.default_rng(semilla).standard_normal(int(0.45 * R)) * 10 ** (-3 * t(0.45) / 0.45)
        cola = sosfilt(butter(1, (250, 3500), "band", fs=R, output="sos"), cola)
        cola[:int(0.012 * R)] = 0
        cola /= np.sqrt((cola ** 2).sum())
        for d in demoras:
            cola[int(d * R)] += 0.5
        n = len(x) + len(cola)
        lados.append(x + 10 ** (cuanto / 20) * 3 * np.fft.irfft(np.fft.rfft(x, n) * np.fft.rfft(cola, n), n)[:len(x)])
    return np.array(lados)


def seco(nombre, semitonos=0):
    """Una grabación desde su golpe, sin lo que la anticipa."""
    x = desde_el_pico(original(nombre, semitonos=semitonos))
    x[:R // 1000] *= np.linspace(0, 1, R // 1000)
    return x


def aire(golpe, centro=900, ancho=0.055):
    """Algo cortando el aire: el tono sube y muere en el golpe. Más ancho, más lento y pesado."""
    x = t(golpe + 0.02)
    y = np.zeros(len(x))
    cima = golpe - 0.6 * ancho
    for veces, angosto, peso in ((1, 1.0, 1.0), (2.1, 0.73, 0.8), (4.2, 0.5, 0.45)):
        fuerza = np.exp(-((x - cima) / np.where(x < cima, ancho * 1.5 * angosto, 0.4 * ancho)) ** 2)
        y += peso * parejo(ruido(golpe + 0.03, centro * veces * 0.7, min(centro * veces * 1.4, 16000))[:len(x)]) * fuerza
    y[-R // 100:] *= np.linspace(1, 0, R // 100)
    return y


def suelto(x, segundos=0.3, sube=0.004):
    """Un pedazo parejo, con entrada y salida suaves."""
    x = x[:int(segundos * R)].copy()
    return x * np.minimum(1, t(len(x) / R + 0.001)[:len(x)] / sube) * np.linspace(1, 0, len(x)) ** 0.7


def chasquido(segundos=0.045, desde=2200, hasta=9000):
    return ruido(segundos, desde, hasta) * baja(segundos, 0.0003)


def carne(segundos=0.16):
    return ruido(segundos, 250, 1400) * baja(segundos) * (1 + 0.6 * np.sin(2 * np.pi * 38 * t(segundos)))


def granos(segundos, cuantos, desde, hasta, semilla, dura=0.012):
    """Muchos chasquidos chicos: hojas, piedritas, brasas."""
    azar, y = np.random.default_rng(semilla), np.zeros(int(segundos * R))
    for a in (azar.random(cuantos) * (len(y) - dura * R)).astype(int):
        g = ruido(dura, desde, hasta) * baja(dura, 0.0004)
        y[a:a + len(g)] += g * azar.random() ** 2
    return y


def en_fila(largo, nombres, momentos, db):
    return [(seco(n, s), m, d) for (n, s), m, d in zip(nombres, momentos, db)]


# --- La pelea ---

def machete(v):
    """El aire, y al final el filo. El cuerpo del golpe lo pone `recibe`, igual para todas las armas."""
    g = 0.45
    y = mezclar(0.8, (aire(g, (900, 820, 980)[v]), 0, -2), (chasquido(), g, -3), (seco("chop", -v), g, -4),
                (original("knifeSlice2", 0.01, 0.2, -5), g, -14))
    return y, g


def recibe(v):
    """Un cuerpo que recibe el golpe: el peso, la carne y el puño."""
    puno = seco(f"impactPunch_heavy_00{v}", (0, -1, 1)[v])
    golpe = desde_el_pico(original("golpe-404", 0, 0.35, -2 + v * 0.7))
    y = mezclar(0.5, (chasquido(0.03), 0, -8), (carne(), 0.002, -5), (golpe, 0, -5), (puno, 0, -2), (grave(0.30, 260 + 15 * v, 82 + 4 * v), 0, 0))
    y = mezclar(0.5, (apretar(y, 4), 0, 0), (chasquido(), 0, -5))
    return apretar(y, 1.3), 0.0


def colmillo(v):
    g = 0.26
    return mezclar(0.6, (aire(g, 1300, 0.035), 0, -5), (chasquido(0.03, 1500, 7000), g, -2), (seco("impactWood_light_002", 2), g, -3),
                   (carne(0.1), g, -4), (granos(0.09, 14, 1200, 6000, 3), g + 0.01, -9)), g


def zarpazo(v):
    """Tres garras casi juntas que rasgan, y el peso de la pata."""
    g = 0.24
    garras = [(chasquido(0.05, 1200 + 200 * i, 7000) * 1.0, g + 0.011 * i, -3 - 2 * i) for i in range(3)]
    return mezclar(0.75, (aire(g, (520, 470, 580)[v], 0.05), 0, -4), *garras, (seco("cloth2", 3 + v), g + 0.01, -7),
                   (seco(f"impactPunch_medium_00{v}", -2), g, 0), (carne(0.14), g, -5)), g


def lanza(v):
    """Entra derecha: aire fino, punta y madera."""
    g = 0.22
    return mezclar(0.65, (aire(g, 1500, 0.03), 0, -5), (chasquido(0.025, 1800, 8000), g, -2), (seco(f"impactPlank_medium_00{v}", 3), g, -4),
                   (seco(f"impactPunch_medium_00{v}"), g, 0), (carne(0.11), g, -6)), g


def lanza_firme(v):
    """La espera clavada en el piso: el otro se la lleva por delante."""
    g = 0.2
    return mezclar(0.9, (suelto(original("handleSmallLeather"), 0.18), 0, -14), (seco("impactPlank_medium_003", -3), g, 0),
                   (seco("impactPunch_heavy_003"), g, 0), (chasquido(0.03, 1500, 7000), g, -3), (seco("creak3", -4), g + 0.05, -14)), g


def cerbatana(v):
    """Un soplido corto, el dardo y el pinchazo."""
    g = 0.31
    x = t(0.12)
    soplido = ruido(0.12, 300, 2600) * np.minimum(1, x / 0.008) * np.exp(-x / 0.03)
    return mezclar(0.55, (soplido, 0.05, -3), (grave(0.08, 330, 210), 0.05, -8), (aire(g - 0.1, 3200, 0.02), 0.1, -12),
                   (chasquido(0.02, 2500, 9000), g, 0), (seco("impactGeneric_light_001", 4), g, -1)), g


def boleadoras(v):
    """Tres vueltas cada vez más rápidas, salen, y las piedras se enroscan una atrás de la otra."""
    g, capas = 1.05, []
    for fin, db in ((0.36, -13), (0.62, -11), (0.82, -9), (1.05, -6)):
        capas.append((aire(0.2, 380, 0.06), fin - 0.2, db))
    capas += [(seco("impactPunch_medium_003"), g, 0), (seco("impactWood_medium_001"), g, -2), (chasquido(0.02), g, -7),
              (seco("impactWood_light_001"), g + 0.075, -6), (seco("impactWood_light_003", 2), g + 0.135, -8), (seco("clothBelt2", -6), g + 0.03, -14)]
    return mezclar(1.6, *capas), g


def barro(v):
    g = 0.27
    chapoteo = ruido(0.2, 300, 2200) * baja(0.2, 0.002) * (1 + 0.8 * np.sin(2 * np.pi * 27 * t(0.2)))
    return mezclar(0.7, (aire(g, 600, 0.04), 0, -9), (chapoteo, g, 0), (seco("impactSoft_medium_001", 5), g, -2), (seco("footstep_grass_002", 2), g, -3)), g


def red(v):
    """La soga se abre en el aire y cae pesada."""
    g = 0.31
    return mezclar(0.95, (aire(g, 420, 0.07), 0, -11), (suelto(original("cloth4"), 0.28), 0.02, -15), (seco("dropLeather"), g, 0),
                   (seco("impactPunch_medium_004", -2), g, -2), (chasquido(0.03, 900, 5000), g, -5), (granos(0.3, 40, 900, 5000, 5, 0.02), g + 0.02, -13)), g


def raices(v):
    """La tierra se abre y la madera cruje."""
    g = 0.2
    return mezclar(1.2, (suelto(granos(0.2, 40, 300, 3000, 8, 0.02)), 0, -9), (seco("impactPlank_medium_002", -4), g, 0), (seco("footstep_grass_003", -5), g, -2),
                   (chasquido(0.03, 900, 5000), g, -5), (suelto(original("creak2", semitonos=-9), 0.7), g + 0.03, -9), (granos(0.6, 50, 300, 3000, 9, 0.02), g, -10)), g


def venda(v):
    return mezclar(0.9, (suelto(original("cloth2"), 0.3), 0, -3), (suelto(original("cloth3", semitonos=2), 0.35), 0.35, 0), (seco("beltHandle1", -8), 0.36, -14)), None


def antorcha(v):
    """Dos amagues de fuego, uno en cada cuadro en que el otro se echa atrás."""
    uno, dos = 0.265, 1.203
    fuego = lambda s: ruido(s, 90, 900) * np.exp(-t(s) / (s / 4)) * (1 + 0.5 * np.sin(2 * np.pi * 23 * t(s)))
    brasas = granos(1.75, 90, 1500, 8000, 4)
    capas = [(brasas, 0, -16)]
    for g, db in ((uno, -3), (dos, 0)):
        capas += [(aire(0.25, 330, 0.08), g - 0.25, db - 3), (fuego(0.5), g, db), (grave(0.25, 150, 70), g, db - 3), (chasquido(0.04, 700, 5000), g, db - 6)]
    return mezclar(1.8, *capas), dos


def mascara(v):
    """La piedra retumba, como si algo grande despertara."""
    g = 0.63
    x = t(1.3)
    voz = sum(np.sin(2 * np.pi * f * x + i) for i, f in enumerate((73, 77.5, 110, 146))) * np.exp(-x / 0.4)
    sube = ruido(g, 60, 500) * (t(g) / g) ** 3
    return mezclar(2.0, (sube, 0, -7), (seco("impactMining_001", -4), g, 0), (seco("impactPlate_heavy_002", -7), g, -5), (voz, g, -3),
                   (chasquido(0.03, 800, 5000), g, -7)), g


def escudo(v):
    """Lo levanta: cuero tirante y madera."""
    g = 0.17
    return mezclar(0.5, (suelto(original("handleSmallLeather"), 0.2), 0, -14), (seco("impactWood_light_000", -3), g, 0), (seco("dropLeather", 2), g, -3)), g


def cubrirse(v):
    g = 0.15
    return mezclar(0.6, (suelto(original("cloth2", 0.05), 0.3), 0, -5), (seco("footstep_grass_001"), g, 0), (seco("cloth4", -2), g, -4)), g


def frenado(v):
    """El golpe da en el cuero y la madera: fuerte y seco, sin carne."""
    return apretar(mezclar(0.5, (seco(f"impactWood_heavy_00{v}", 2), 0, 0), (seco(f"impactPlank_medium_00{v}", 2), 0, -2), (seco("dropLeather"), 0, -4),
                           (chasquido(0.025, 1200, 6000), 0, -5)), 2), 0.0


def carta(v):
    return mezclar(0.45, (seco(f"bookFlip{v + 1}"), 0.0, 0), (seco("cloth4", 5), 0.0, -10)), 0.0


def quejido(nombre, desde, hasta, semitonos, aguanta=0.18):
    """El animal lo siente un instante después: corto, y se corta solo. Sale de su propia voz."""
    def armar(v):
        y = original(nombre, desde, hasta, semitonos)
        x = np.arange(len(y)) / R
        y = parejo(y) * np.minimum(1, x / 0.02) * np.where(x < aguanta, 1, np.exp(-(x - aguanta) / 0.075))
        return apretar(mezclar(0.62, (y, 0.07, 0)), 1.5), None
    return armar


# --- El mapa ---

def pisada(v):
    return mezclar(0.32, (suelto(seco(f"footstep_grass_00{v}", 1), 0.3, 0.0005), 0, 0), (chasquido(0.03, 900, 4500), 0, -9),
                   (granos(0.14, 16, 1200, 6000, v, 0.01), 0.01, -13)), 0.0


def pisada_dura(v):
    return mezclar(0.28, (seco(f"footstep_concrete_00{v}"), 0, 0), (chasquido(0.02, 900, 5000), 0, -8), (granos(0.1, 8, 1500, 6000, v), 0.01, -14)), 0.0


def talar(v):
    """El hacha se clava: filo, tronco hueco y astillas."""
    return mezclar(0.6, (chasquido(0.03, 1200, 7000), 0, -3), (seco("chop", -3 + v), 0, -5), (seco(f"impactWood_heavy_00{v}", (0, -1, 1)[v]), 0, 0),
                   (seco(f"impactWood_medium_00{v}", -2), 0, -3), (grave(0.2, 210, 95), 0, -4), (granos(0.3, 14, 1000, 5000, 20 + v), 0.03, -14)), 0.0


def picar(v):
    """El pico contra la roca: hierro, piedra y pedacitos que saltan."""
    return mezclar(0.7, (chasquido(0.02, 2000, 10000), 0, -3), (seco(f"impactMetal_light_00{v}", -2), 0, -9), (seco(f"impactMining_00{v}", 2), 0, 0),
                   (seco(f"footstep_concrete_00{v}", -2), 0, -1), (granos(0.4, 22, 1500, 7000, 30 + v), 0.03, -13)), 0.0


def cortar(v):
    """El machete en las lianas: filo, fibra que se parte y hojas."""
    return mezclar(0.6, (chasquido(0.03, 1500, 8000), 0, 0), (seco("chop", 1 + 2 * v), 0, -2), (seco(f"impactWood_light_00{v}", -2), 0, -4),
                   (seco("footstep_grass_004", v), 0, -4), (granos(0.35, 45, 1500, 7000, 40 + v, 0.015), 0.01, -13)), 0.0


def arrancar(v):
    """Un tirón a una hierba: raíz, tierra y hojas."""
    return mezclar(0.45, (seco(f"footstep_grass_00{v}", 4), 0, 0), (chasquido(0.03, 1200, 6000), 0, -5), (granos(0.25, 40, 1500, 7500, 50 + v, 0.012), 0.0, -9)), 0.0


def fruto(v):
    """La rama cede y vuelve."""
    return mezclar(0.55, (seco("impactWood_light_004", 5), 0, 0), (chasquido(0.02, 1500, 7000), 0, -6), (granos(0.4, 70, 1800, 8000, 60, 0.014), 0.01, -9)), 0.0


def agua(v):
    """La cantimplora se hunde y borbotea, cada vez más agudo."""
    chapuzon = ruido(0.25, 400, 3500) * baja(0.25, 0.001)
    capas, azar = [(chapuzon, 0, 0), (grave(0.1, 420, 260), 0, -5)], np.random.default_rng(6)
    for i in range(13):
        x = t(0.06)
        tono = 330 + 32 * i + azar.random() * 90
        capas.append((np.sin(2 * np.pi * (tono * x + tono * 2.2 * x ** 2)) * np.exp(-x / 0.016) * np.minimum(1, x / 0.003), 0.09 + i * 0.05 + azar.random() * 0.02, -8 - azar.random() * 5))
    return mezclar(0.95, *capas), 0.0


def guardado(v):
    """A la mochila."""
    return mezclar(0.45, (suelto(original("handleSmallLeather2", 0.08), 0.22), 0, 0), (seco("cloth4", -1), 0.05, -5)), None


# --- La ruina ---

def vuelta(x, segundos=1.0):
    """Para repetir sin que se note: el final se funde con el principio."""
    n = int(segundos * R)
    y = x[..., :-n].copy()
    y[..., :n] = y[..., :n] * np.sin(np.linspace(0, np.pi / 2, n)) + x[..., -n:] * np.cos(np.linspace(0, np.pi / 2, n))
    return y


def lomas(segundos, por_segundo, semilla, piso=0.4):
    """Un vaivén irregular, de `piso` a 1."""
    puntos = np.random.default_rng(semilla).random(int(segundos * por_segundo) + 3)
    return piso + (1 - piso) * np.interp(t(segundos) * por_segundo, np.arange(len(puntos)), puntos)


def golpeteo(segundos, por_segundo, semilla, nombres, tonos=(-6, 2), db=(-14, 0)):
    """Piedras que caen salteadas: siempre grabaciones, cada una con otro tono y otra fuerza."""
    azar = np.random.default_rng(semilla)
    capas = [(seco(azar.choice(nombres), azar.uniform(*tonos)), azar.random() * (segundos - 1), azar.uniform(*db)) for _ in range(int(segundos * por_segundo))]
    return mezclar(segundos, *capas)


PIEDRAS = [f"impactMining_00{i}" for i in range(5)]
PIEDRITAS = [f"footstep_concrete_00{i}" for i in range(5)]


def piedra_raspa(v):
    largo = 5.0
    roce = ruido(largo, 90, 700) * lomas(largo, 14, 71, 0.35) + 0.35 * ruido(largo, 700, 2600) * lomas(largo, 31, 72, 0.1)
    return vuelta(mezclar(largo, (roce, 0, 0), (ruido(largo, 35, 110) * lomas(largo, 6, 73), 0, -3), (golpeteo(largo, 16, 74, PIEDRITAS, (-10, -3)), 0, -7))), None


def losa_traba(v):
    return mezclar(1.4, (seco("impactMining_002", -5), 0, 0), (seco("impactPlate_heavy_001", -6), 0, -5), (chasquido(0.04, 700, 4500), 0, -4), (grave(0.5, 130, 42), 0, 0),
                   (seco("footstep_concrete_001", -5), 0.16, -7), (granos(0.7, 26, 900, 4500, 75), 0.08, -15)), 0.0


def palanca(v):
    """La piedra raspa al bajar y calza."""
    g = 0.42
    return mezclar(1.1, (ruido(g, 180, 1500) * lomas(g, 40, 76, 0.2) * (t(g) / g) ** 0.5, 0, -7), (seco("impactMining_003", 1), g, 0), (seco("impactWood_heavy_003", -4), g, -4),
                   (chasquido(0.03, 900, 5000), g, -4), (seco("metalLatch", -9), g + 0.05, -13)), g


def columna_cae(v):
    """Cruje, se parte y cae."""
    g = 1.5
    return mezclar(3.2, (suelto(original("creak2", semitonos=-14), 1.4), 0, -9), (golpeteo(1.9, 9, 77, PIEDRITAS, (-8, 0), (-10, 0)), 0.2, -9), (seco("impactMining_000", 1), 0.75, -6),
                   (seco("impactMining_004", -7), g, 0), (seco("impactMining_001", -3), g, -2), (chasquido(0.06, 500, 4000), g, -4), (grave(0.9, 110, 34), g, 0),
                   (seco("impactMining_002", -2), g + 0.24, -6), (golpeteo(1.9, 14, 78, PIEDRITAS, (-6, 2)), g + 0.1, -12)), g


def gotas(v):
    """Casi silencio: aire quieto y gotas sueltas, cada una de un lado."""
    largo, azar = 22.0, np.random.default_rng(79)
    oidos = [parejo(ruido(largo, 60, 300)) * 0.028 * lomas(largo, 0.4, 80 + i) for i in range(2)]
    momento = 1.2
    while momento < largo - 2.5:
        x, tono, lado = t(0.12), azar.uniform(700, 1500), azar.uniform(0.15, 0.85)
        gota = np.sin(2 * np.pi * (tono * x + tono * 1.6 * x ** 2)) * np.exp(-x / 0.02) * azar.uniform(0.35, 1)
        for i, parte in enumerate((1 - lado, lado)):
            a = int(momento * R)
            oidos[i][a:a + len(gota)] += gota * parte
        momento += azar.uniform(0.7, 3.0)
    return vuelta(np.array(oidos), 2.0), None


def golpe_lejano(v):
    x = mezclar(2.4, (grave(1.6, 80, 33), 0.02, 0), (seco("impactMining_004", -10), 0.02, -4), (ruido(1.8, 40, 160) * baja(1.8, 0.05), 0.02, -9))
    return sosfilt(butter(2, 420, fs=R, output="sos"), x), None


def derrumbe(v):
    """Veinte segundos de techo que se viene abajo, con bloques grandes cada tanto."""
    largo = 21.5
    fondo = ruido(largo, 32, 130) * lomas(largo, 3, 81, 0.45)
    polvo = ruido(largo, 300, 2200) * lomas(largo, 2, 82, 0.15)
    return vuelta(mezclar(largo, (fondo, 0, -3), (polvo, 0, -15), (golpeteo(largo, 1.3, 83, PIEDRAS, (-9, -2), (-7, 0)), 0, 0), (golpeteo(largo, 11, 84, PIEDRITAS), 0, -8)), 1.5), None


def temblor(v):
    largo = 3.2
    forma = np.interp(t(largo), (0, 0.5, 1.9, largo), (0, 1, 0.7, 0))
    return mezclar(largo, (ruido(largo, 30, 140) * lomas(largo, 9, 85, 0.35) * forma, 0, 0), (golpeteo(largo, 12, 86, PIEDRITAS, (-4, 5)) * forma, 0, -10)), None


def piedra_rueda(v):
    """Pesada y despareja: una vuelta y pico por segundo."""
    largo = 4.6
    x = t(largo)
    giro = 0.45 + 0.55 * np.abs(np.sin(np.pi * 1.25 * x)) ** 0.7
    return vuelta(mezclar(largo, (ruido(largo, 38, 190) * giro, 0, 0), (ruido(largo, 250, 1300) * giro * lomas(largo, 26, 87, 0.1), 0, -11),
                          (golpeteo(largo, 7, 88, PIEDRITAS, (-12, -6)), 0, -6)), 0.6), None


def hojas_pozo(v):
    """Las ramas que lo tapaban ceden de golpe."""
    return mezclar(1.0, (seco("impactPlank_medium_004", 2), 0, 0), (seco("footstep_grass_002"), 0, 0), (chasquido(0.04, 1000, 6000), 0, -3), (seco("impactWood_light_001", 1), 0.07, -5),
                   (granos(0.8, 150, 1300, 7500, 89, 0.016), 0, -9)), 0.0


def fuego_quieto(v):
    largo = 7.0
    return vuelta(mezclar(largo, (ruido(largo, 80, 520) * lomas(largo, 7, 90, 0.35), 0, -6), (granos(largo, 70, 900, 6500, 91, 0.01), 0, 0)), 1.0), None


# --- Los que viven en la ruina ---

def ronca(nombre, desde, hasta, semitonos, tapa=1500):
    """Una voz de persona, apagada y áspera: más grave, sin brillo y temblando, como si no fuera suya."""
    y = parejo(original(nombre, desde, hasta, semitonos))
    y = sosfilt(butter(2, (70, tapa), "band", fs=R, output="sos"), np.tanh(3 * y))
    x = np.arange(len(y)) / R
    return y * (0.62 + 0.38 * np.sin(2 * np.pi * 29 * x + 2 * np.sin(2 * np.pi * 3.1 * x))) * np.minimum(1, x / 0.03) * np.minimum(1, (x[-1] - x) / 0.15)


def enraizado_voz(v):
    """La garganta y las raíces que se tensan, a la vez."""
    g = 0.6
    voz = ronca("grito_cuidadores-701", 0.3, 0.95, -6, 950)
    voz *= 0.45 + 0.55 * np.exp(-((np.arange(len(voz)) / R - g) / 0.3) ** 2)
    return mezclar(1.4, (voz, 0, 0), (suelto(original("creak2", semitonos=-10), 0.9, 0.1), 0.1, -9), (granos(1.0, 45, 250, 2600, 92, 0.02), 0.1, -13)), None


def enraizado_golpe(v):
    """Un brazo pesado, mojado y con madera adentro."""
    g = 0.36
    mojado = ruido(0.22, 220, 1700) * baja(0.22, 0.002) * (1 + 0.8 * np.sin(2 * np.pi * 24 * t(0.22)))
    return mezclar(1.0, (aire(g, 330, 0.09), 0, -8), (seco("impactPunch_heavy_002", -4), g, 0), (mojado, g, -3), (seco("impactSoft_heavy_001", -3), g, -3),
                   (seco("impactPlank_medium_001", -6), g, -3), (chasquido(0.03, 800, 4500), g, -4), (grave(0.3, 190, 62), g, -2),
                   (suelto(original("creak3", semitonos=-8), 0.45), g + 0.04, -13), (granos(0.4, 26, 300, 3000, 93, 0.02), g + 0.01, -12)), g


def enraizado_quejido(v):
    """Se le ahoga adentro, y algo se quiebra."""
    return mezclar(0.95, (ronca("quejido_escondidos-801", 0, 0.36, -5, 1000), 0.07, 0), (seco("impactWood_light_001", -7), 0.07, -10), (granos(0.4, 22, 300, 2600, 94, 0.02), 0.08, -12)), None


def roce(largo, semilla, sube):
    """Roca contra roca: agarra y suelta."""
    return (ruido(largo, 80, 650) * lomas(largo, 34, semilla, 0.1) + 0.4 * ruido(largo, 650, 2600) * lomas(largo, 55, semilla + 1, 0.02)) * sube


def guardian_voz(v):
    """No tiene voz: es la piedra que se destraba y gira."""
    largo = 1.3
    x = t(largo)
    forma = np.interp(x, (0, 0.45, 0.6, largo), (0.15, 1, 0.7, 0))
    return mezclar(1.4, (roce(largo, 95, forma), 0, 0), (ruido(largo, 32, 110) * forma, 0, -2), (seco("impactMining_004", -9), 0.02, -9),
                   (golpeteo(largo, 14, 97, PIEDRITAS, (-9, -3)) * forma, 0, -9)), None


def guardian_golpe(v):
    """Un bloque que cae con todo el peso."""
    g = 0.4
    return mezclar(1.5, (roce(g, 98, (t(g) / g) ** 2), 0, -9), (aire(g, 240, 0.1), 0, -9), (seco("impactMining_001", -7), g, 0), (seco("impactMining_003", -2), g, -2),
                   (seco("impactPunch_heavy_004", -4), g, -2), (chasquido(0.04, 700, 5000), g, -3), (grave(0.6, 140, 38), g, 0), (seco("footstep_concrete_002", -5), g + 0.11, -9),
                   (granos(0.7, 24, 900, 4500, 99), g + 0.05, -15)), g


def guardian_quejido(v):
    """Se agrieta: un chasquido hondo, la grieta que corre y pedacitos que caen."""
    corre = granos(0.35, 46, 700, 5000, 100, 0.01) * np.linspace(1, 0.2, int(0.35 * R))
    return mezclar(1.1, (seco("impactMining_002", 3), 0.05, 0), (chasquido(0.03, 1200, 7000), 0.05, -3), (corre, 0.06, -5), (seco("impactMining_000", -3), 0.17, -7),
                   (golpeteo(1.05, 9, 101, PIEDRITAS, (0, 6), (-12, 0)), 0.25, -13)), None


# archivo: (receta, versiones, pico en dBFS, cuánto espacio)
RECETAS = {
    "blade": (machete, 3, -4, -22), "hurt": (recibe, 3, -1.5, -20), "fang": (colmillo, 1, -4, -22), "claws": (zarpazo, 3, -4, -21),
    "spear": (lanza, 3, -4, -22), "spear_braced": (lanza_firme, 1, -3, -20), "blowgun": (cerbatana, 1, -5, -22), "bolas": (boleadoras, 1, -4, -21),
    "mud": (barro, 1, -5, -22), "net": (red, 1, -4, -21), "roots": (raices, 1, -4, -20), "bandage": (venda, 1, -10, -26), "torch": (antorcha, 1, -4, -21),
    "mask": (mascara, 1, -3, -15), "shield": (escudo, 1, -8, -23), "cover": (cubrirse, 1, -8, -23), "blocked": (frenado, 3, -3, -20), "card": (carta, 3, -14, -28),
    "step": (pisada, 5, -15, -30), "hard_step": (pisada_dura, 5, -15, -20), "chop": (talar, 3, -3, -20), "mine": (picar, 3, -3, -20), "cut": (cortar, 3, -4, -22),
    "pull": (arrancar, 2, -6, -26), "reach": (fruto, 1, -6, -26), "fill": (agua, 1, -9, -26), "gathered": (guardado, 1, -14, -28),
    "stone_drag": (piedra_raspa, 1, -6, -16), "slab_lock": (losa_traba, 1, -2, -13), "stone_lever": (palanca, 1, -5, -15), "column_fall": (columna_cae, 1, -2, -13),
    "drips": (gotas, 1, -20, -5), "far_thud": (golpe_lejano, 1, -8, -8), "collapse": (derrumbe, 1, -4, -15), "tremor": (temblor, 1, -5, -15),
    "rock_roll": (piedra_rueda, 1, -5, -16), "pit_leaves": (hojas_pozo, 1, -4, -22), "torch_burning": (fuego_quieto, 1, -16, -22),
    "jaguar_groan": (quejido("rugido-202", 0.09, 0.62, 2), 1, -5, -15),
    "puma_groan": (quejido("rugido_puma-601", 1.12, 1.6, 1, 0.16), 1, -6, -15),
    "ocelot_groan": (quejido("rugido_ocelote-403", 0.7, 1.1, 2, 0.1), 1, -7, -16),
    "taken_voice": (enraizado_voz, 1, -6, -13), "taken_blow": (enraizado_golpe, 1, -3, -16), "taken_groan": (enraizado_quejido, 1, -7, -14),
    "guardian_voice": (guardian_voz, 1, -5, -13), "guardian_blow": (guardian_golpe, 1, -2, -13), "guardian_groan": (guardian_quejido, 1, -5, -14),
}


BUCLES = ("stone_drag", "drips", "collapse", "rock_roll", "torch_burning")   # se repiten: en su .import va edit/loop_mode=2


def main():
    argumentos = sys.argv[1:]
    solo = argumentos[argumentos.index("--solo") + 1:] if "--solo" in argumentos else list(RECETAS)
    donde = argumentos.index("--salida")
    CARPETAS.extend(Path(c) for c in argumentos[:donde])
    salida = Path(argumentos[donde + 1])
    salida.mkdir(parents=True, exist_ok=True)
    for nombre in solo:
        receta, versiones, pico, cuanto = RECETAS[nombre]
        for v in range(versiones):
            y, golpe = receta(v)
            y = espacio(y if golpe is None else acentuar(y, golpe), cuanto)
            if nombre in BUCLES:   # la cola del final suena encima del principio
                largo = np.atleast_2d(receta(v)[0]).shape[1]
                y[:, :y.shape[1] - largo] += y[:, largo:]
                y = y[:, :largo]
            else:
                y[:, -R // 20:] *= np.linspace(1, 0, R // 20)
            y *= 10 ** (pico / 20) / np.abs(y).max()
            with wave.open(str(salida / f"{nombre}_{v + 1}.wav"), "wb") as f:
                f.setnchannels(2), f.setsampwidth(2), f.setframerate(R)
                f.writeframes((y.T * 32767).round().astype("<i2").tobytes())
            pico_en = np.abs(y).max(axis=0).argmax() / R
            aviso = "" if golpe is None or abs(pico_en - golpe) < 0.02 else "   <-- no cae en el golpe"
            print(f"{nombre}_{v + 1}  {y.shape[1] / R:.2f} s  golpe en {golpe}  pico en {pico_en:.3f}{aviso}")


if __name__ == "__main__":
    main()
