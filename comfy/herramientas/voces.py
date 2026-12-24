"""Prepara una frase hablada para escuchar. La planta sale limpia y con un efecto leve (otra voz más grave atrás y algo de
eco); la gente de las tribus, al aire libre (ronca y con un rebote lejano).

    <entorno de qwen3-tts>/python.exe voces.py <frase.wav> <carpeta de salida> <texto> [<nombre, si es de una tribu>]

Usa librosa, que está en ese entorno y no en el de ComfyUI."""
import json, sys
from pathlib import Path
import av, librosa, numpy as np
from escuchar import leer
from al_juego import a_volumen, recortar

RITMO, PICO = 44100, -3


def con_efecto(voz, ritmo):
    voz = np.pad(voz, (0, ritmo))
    grave = librosa.effects.pitch_shift(voz, sr=ritmo, n_steps=-5)
    grave = np.roll(grave, int(0.035 * ritmo))
    azar, largo = np.random.default_rng(1), int(1.1 * ritmo)
    lados = []
    for _ in range(2):   # un eco distinto por oído, oscuro y corto
        eco = azar.standard_normal(largo) * np.exp(-np.arange(largo) / (0.28 * ritmo))
        eco = np.convolve(eco, np.hanning(24) / 12, "same")
        mojado = np.fft.irfft(np.fft.rfft(voz + grave, 2 ** 20) * np.fft.rfft(eco, 2 ** 20))[:len(voz)]
        lados.append(voz + 0.35 * grave + 0.16 * mojado * np.std(voz) / np.std(mojado) * 1.5)
    return np.array(lados)


def al_aire(voz, ritmo):
    voz = np.tanh(2.2 * np.pad(voz, (0, ritmo // 2)) / np.abs(voz).max())   # más áspera
    lados = []
    for demora in (0.085, 0.112):   # el rebote en los árboles, más apagado y distinto en cada oído
        lejos = np.convolve(np.roll(voz, int(demora * ritmo)), np.hanning(40) / 20, "same")
        lejos += 0.5 * np.roll(lejos, int(demora * 1.7 * ritmo))
        lados.append(voz + 0.16 * lejos)
    return np.array(lados)


def guardar(nombre, x, carpeta, texto):
    with av.open(str(carpeta / f"{nombre}-1.flac"), "w") as f:
        s = f.add_stream("flac", rate=RITMO, layout="stereo")
        x = np.pad(x, ((0, 0), (0, -x.shape[1] % 4096)))
        for i in range(0, x.shape[1], 4096):
            q = av.AudioFrame.from_ndarray(np.ascontiguousarray((x[:, i:i + 4096].T * 32767).round().astype(np.int16).reshape(1, -1)), "s16", "stereo")
            q.sample_rate, q.pts = RITMO, i
            f.mux(s.encode(q))
        f.mux(s.encode(None))
    (carpeta / f"{nombre}-1.json").write_text(json.dumps({"prompt": texto, "segundos": round(x.shape[1] / RITMO, 2)}, ensure_ascii=False), "utf-8")


carpeta = Path(sys.argv[2])
carpeta.mkdir(parents=True, exist_ok=True)
x, ritmo = leer(sys.argv[1])
voz = librosa.resample(x.mean(axis=0), orig_sr=ritmo, target_sr=RITMO)
limpia = recortar(np.array([voz, voz]), RITMO)
if len(sys.argv) > 4:
    guardar(sys.argv[4], a_volumen(al_aire(limpia[0], RITMO), PICO - 5), carpeta, sys.argv[3])
else:
    guardar("planta_limpia", a_volumen(limpia, PICO), carpeta, sys.argv[3])
    guardar("planta_efecto", a_volumen(con_efecto(limpia[0], RITMO), PICO), carpeta, sys.argv[3])
