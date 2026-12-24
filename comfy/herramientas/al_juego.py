"""Pasa al juego los sonidos elegidos: recorta, empareja el volumen y los deja en modules/audio/files.

    python al_juego.py <carpeta con los originales> [<otra> ...]

Los originales no se tocan. Lo elegido está en ELEGIDOS; en qué ficha va cada archivo, en modules/audio/definitions/sounds."""
import sys, wave
from pathlib import Path
import numpy as np
from escuchar import SILENCIO, a_mp3, leer, lufs, niveles, reforzar

DESTINO = Path(__file__).resolve().parents[2] / "modules/audio/files"
# archivo: (original, volumen). En los largos el volumen es LUFS; en los cortes, el pico en dBFS, y si hace falta
# solo un pedazo, desde y hasta qué segundo
LARGOS = {"exploring_1": ("exploracion-201", -16), "night_1": ("exploracion_noche-402", -18),
          "day_ambience_1": ("ambiente_dia-201", -21),
          "night_ambience_1": ("ambiente_noche-201", -24), "fighting_1": ("pelea-501", -14)}
# Música con introducción, armada con partes del original cortadas en compás (de cada una: desde, hasta y decibeles de
# más). La última sigue hasta el final. Se repite desde donde dice Loop From en su ficha, un momento antes del golpe fuerte.
COMPAS = 4 * 60 / 130
PARTES = {"fighting_1": ((24 * COMPAS, 25 * COMPAS, 0), (30 * COMPAS, 31 * COMPAS, 2), (31 * COMPAS, 48 * COMPAS - 0.35, 0))}
VUELVE = {"fighting_1": 32 * COMPAS - 0.35}   # en segundos del original
UNION = 0.3   # segundos que se encima cada vuelta: BackgroundSound.LOOP_FADE
CORTOS = {"roar_jaguar_1": ("rugido-202", -3), "chop_1": ("machetazo-203", -6), "blade_1": ("machetazo-203", -4),
          "card_1": ("carta-201", -8), "dawn_1": ("amanecer-202", -8), "gathered_1": ("juntar-201", -10),
          "encounter_1": ("comienzo_pelea-202", -4), "won_1": ("ganar-202", -6), "lost_1": ("perder-201", -6),
          "hurt_1": ("golpe-402", -2), "ocelot_1": ("rugido_ocelote-403", -4),
          "puma_1": ("rugido_puma-601", -3),
          "tender_cry_1": ("grito_cuidadores-701", -4), "burner_cry_1": ("grito_tribu-701", -4), "hidden_cry_1": ("grito_escondidos-702", -5, 0.36, 0.76),
          "tender_groan_1": ("quejido_cuidadores-701", -7, 0, 1), "tender_groan_2": ("quejido_cuidadores-701", -7, 1, 2),
          "burner_groan_1": ("quejido_quemadores-701", -7, 0, 1), "burner_groan_2": ("quejido_quemadores-701", -7, 1, 2),
          "hidden_groan_1": ("quejido_escondidos-701", -7, 0, 1), "hidden_groan_2": ("quejido_escondidos-701", -7, 1, 2),
          "tender_greeting_1": ("saludo_cuidadores-701", -9), "burner_greeting_1": ("saludo_quemadores-701", -9),
          "hidden_greeting_1": ("saludo_escondidos-701", -9),
          # Lo que dicen las tribus: cortado con voces.py de una sola toma por tribu, para que sea la misma persona
          "burner_alarm_1": ("forastero-1", -4), "burner_warning_1": ("fuera_quemadores-1", -4), "burner_charge_1": ("a_el_quemadores-1", -4),
          "tender_alarm_1": ("forastero_cuidadores-1", -4), "tender_warning_1": ("atras_cuidadores-1", -4),
          "hidden_alarm_1": ("forastero_escondidos-1", -5), "hidden_charge_1": ("viene_alguien_escondidos-1", -5)}
REFORZADOS = ("hurt_1",)
PISADAS = ("pasos-203", (0.20, 1.14, 2.18, 3.21, 4.23), -13)   # dónde cae cada una, en segundos
ESPERA = {"blade_1": 0.42}   # a cuántos segundos tiene que caer el golpe, para coincidir con el dibujo


def a_volumen(x, pico):
    return x * 10 ** (pico / 20) / np.abs(x).max()


def recortar(x, ritmo):
    """Sin silencio en las puntas; el final se apaga en 20 ms para que no chasquee."""
    suena = np.flatnonzero(niveles(x, ritmo) > SILENCIO)
    x = x[:, max(0, int((suena[0] - 1) * 0.01 * ritmo)):int((suena[-1] + 2) * 0.01 * ritmo)].copy()
    x[:, -ritmo // 50:] *= np.linspace(1, 0, ritmo // 50)
    return x


def a_wav(nombre, x, ritmo):
    with wave.open(str(DESTINO / f"{nombre}.wav"), "wb") as f:
        f.setnchannels(2), f.setsampwidth(2), f.setframerate(ritmo)
        f.writeframes((np.clip(x, -1, 1).T * 32767).round().astype("<i2").tobytes())
    print(f"{nombre}  {x.shape[1] / ritmo:.2f} s  pico {20 * np.log10(np.abs(x).max()):.1f} dBFS")


def unir(x, ritmo, partes, fundido=0.02):
    """Una parte atrás de la otra, con un fundido corto justo antes de cada unión: el golpe que sigue queda entero."""
    largo, salida = int(fundido * ritmo), None
    sube = np.sin(np.linspace(0, np.pi / 2, largo))
    for i, (desde, hasta, mas) in enumerate(partes):
        fin = hasta + (UNION if i == len(partes) - 1 else 0)
        a = int(desde * ritmo) - (largo if i else 0)
        parte = x[:, a:int(fin * ritmo)] * 10 ** (mas / 20)
        if salida is None:
            salida = parte
        else:
            medio = salida[:, -largo:] * sube[::-1] + parte[:, :largo] * sube
            salida = np.concatenate([salida[:, :-largo], medio, parte[:, largo:]], axis=1)
    return salida


def main():
    carpetas = [Path(c) for c in sys.argv[1:]]
    buscar = lambda n: next(c / f"{n}.flac" for c in carpetas if (c / f"{n}.flac").exists())
    DESTINO.mkdir(exist_ok=True)
    for nombre, (original, volumen) in LARGOS.items():
        x, ritmo = leer(buscar(original))
        if nombre in PARTES:
            x, antes = unir(x, ritmo, PARTES[nombre]), sum(b - a for a, b, _ in PARTES[nombre][:-1])
            print(f"{nombre}: Loop From = {antes + VUELVE[nombre] - PARTES[nombre][-1][0]:.3f}")
        else:
            x = recortar(x, ritmo)
        x = x * min(10 ** ((volumen - lufs(x, ritmo)) / 20), 0.89 / np.abs(x).max())   # deja 1 dB libre
        (DESTINO / f"{nombre}.mp3").write_bytes(a_mp3(x, ritmo, 128))
        print(f"{nombre}  {x.shape[1] / ritmo:.1f} s  {lufs(x, ritmo):.1f} LUFS")
    for nombre, (original, pico, *pedazo) in CORTOS.items():
        x, ritmo = leer(buscar(original))
        if pedazo:
            x = x[:, int(pedazo[0] * ritmo):int(pedazo[1] * ritmo)].copy()
            x[:, -(ritmo // 8):] *= np.linspace(1, 0, ritmo // 8)   # que no se corte de golpe
        x = recortar(x, ritmo)
        x = a_volumen(reforzar(x, ritmo) if nombre in REFORZADOS else x, pico)
        if nombre in ESPERA:
            falta = int(ESPERA[nombre] * ritmo) - int(np.abs(x).max(axis=0).argmax())
            x = np.pad(x, ((0, 0), (max(0, falta), 0)))
        a_wav(nombre, x, ritmo)
    original, momentos, nivel = PISADAS
    x, ritmo = leer(buscar(original))
    for i, momento in enumerate(momentos, 1):
        cerca = niveles(x[:, int((momento - 0.1) * ritmo):int((momento + 0.05) * ritmo)], ritmo)
        antes = 0.1 - np.flatnonzero(cerca > cerca.max() - 15)[0] * 0.01 + 0.01
        pisada = x[:, int((momento - antes) * ritmo):int((momento + 0.28) * ritmo)].copy()
        pisada[:, :ritmo // 200] *= np.linspace(0, 1, ritmo // 200)
        apaga = ritmo // 8
        pisada[:, -apaga:] *= np.linspace(1, 0, apaga) ** 2
        # Se emparejan por lo fuerte que se oyen, no por el pico
        pisada *= 10 ** ((nivel - 6 - niveles(pisada, ritmo, 0.03).max()) / 20)
        a_wav(f"step_{i}", pisada * min(1, 0.7 / np.abs(pisada).max()), ritmo)


if __name__ == "__main__":
    main()
