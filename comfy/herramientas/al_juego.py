"""Pasa al juego los sonidos elegidos: recorta, empareja el volumen y los deja en modules/audio/files.

    python al_juego.py <carpeta con los originales> [<otra> ...]

Los originales no se tocan. Lo elegido está en ELEGIDOS; en qué ficha va cada archivo, en modules/audio/definitions/sounds."""
import sys, wave
from pathlib import Path
import numpy as np
from escuchar import SILENCIO, a_mp3, leer, lufs, niveles, punto_de_bucle, reforzar

DESTINO = Path(__file__).resolve().parents[2] / "modules/audio/files"
# archivo: (original, volumen). En los largos el volumen es LUFS; en los cortes, el pico en dBFS
LARGOS = {"exploring_1": ("exploracion-201", -16), "night_1": ("exploracion_noche-402", -18),
          "day_ambience_1": ("ambiente_dia-201", -21),
          "night_ambience_1": ("ambiente_noche-201", -24), "fighting_1": ("pelea-501", -15)}
CON_INTRODUCCION = ("fighting_1",)   # se repiten desde donde dice Loop From en su ficha, no desde el principio
UNION = 0.3   # segundos que se encima cada vuelta: BackgroundSound.LOOP_FADE
CORTOS = {"roar_jaguar_1": ("rugido-202", -3), "chop_1": ("machetazo-203", -6), "blade_1": ("machetazo-203", -4),
          "card_1": ("carta-201", -8), "dawn_1": ("amanecer-202", -8), "gathered_1": ("juntar-201", -10),
          "encounter_1": ("comienzo_pelea-202", -4), "won_1": ("ganar-202", -6), "lost_1": ("perder-201", -6),
          "hurt_1": ("golpe-402", -2), "ocelot_1": ("rugido_ocelote-403", -4),
          "puma_1": ("rugido_puma-601", -3)}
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


def main():
    carpetas = [Path(c) for c in sys.argv[1:]]
    buscar = lambda n: next(c / f"{n}.flac" for c in carpetas if (c / f"{n}.flac").exists())
    DESTINO.mkdir(exist_ok=True)
    for nombre, (original, volumen) in LARGOS.items():
        x, ritmo = leer(buscar(original))
        if nombre in CON_INTRODUCCION:
            desde, hasta, parecido = punto_de_bucle(x, ritmo)
            x = x[:, :int((hasta + UNION) * ritmo)]
            print(f"{nombre}: Loop From = {desde:.3f}, termina en {hasta:.3f}, parecido {parecido:.2f}")
        else:
            x = recortar(x, ritmo)
        x = x * min(10 ** ((volumen - lufs(x, ritmo)) / 20), 0.89 / np.abs(x).max())   # deja 1 dB libre
        (DESTINO / f"{nombre}.mp3").write_bytes(a_mp3(x, ritmo, 128))
        print(f"{nombre}  {x.shape[1] / ritmo:.1f} s  {lufs(x, ritmo):.1f} LUFS")
    for nombre, (original, pico) in CORTOS.items():
        x, ritmo = leer(buscar(original))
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
