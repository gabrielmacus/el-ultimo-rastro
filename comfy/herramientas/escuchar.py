"""Mide los sonidos de sonidos.py y arma una sola página para escucharlos y elegir.

    python escuchar.py <carpeta de la página> <carpeta de un modelo> [<otra> ...]

Las mediciones dicen si hay algo roto, no si suena bien. Los originales no se tocan: la página lleva copias en mp3."""
import base64, html, io, json, sys
from pathlib import Path
import av
import numpy as np
from PIL import Image
from scipy.signal import butter, find_peaks, lfilter, resample_poly, sosfilt, stft

MODELOS = {"open-1.0": "Stable Audio Open 1.0", "3-medium": "Stable Audio 3 Medium",
           "nuevos": "Nuevos, con Stable Audio 3 Medium"}
TITULOS = {"exploracion": "Música de exploración", "pelea": "Música de pelea", "pelea_tribal": "Música de pelea, más tribal", "pasos": "Pasos",
           "machetazo": "Machetazo", "rugido": "Rugido", "rugido_puma": "Puma", "rugido_ocelote": "Ocelote", "carta": "Carta", "ambiente_dia": "Ambiente de día",
           "ambiente_noche": "Ambiente de noche", "amanecer": "Amanecer", "juntar": "Juntar algo",
           "comienzo_pelea": "Comienzo de la pelea", "golpe": "Golpe recibido", "ganar": "Ganar", "perder": "Perder"}
GOLPES = {"pasos": (4, 6), "machetazo": (1, 2), "carta": (1, 1), "golpe": (1, 1)}   # cuántos se esperan
MUSICA = ("exploracion", "pelea", "pelea_tribal", "ambiente_dia", "ambiente_noche")   # las que se repiten
SILENCIO = -50.0   # dBFS


def leer(archivo):
    with av.open(str(archivo)) as f:
        ritmo = f.streams.audio[0].rate
        pasar = av.AudioResampler(format="fltp", layout="stereo", rate=ritmo)
        trozos = [p.to_ndarray() for c in f.decode(audio=0) for p in pasar.resample(c)]
        trozos += [p.to_ndarray() for p in pasar.resample(None)]
    return np.concatenate(trozos, axis=1).astype(np.float64), ritmo


def db(x):
    return 20 * np.log10(np.maximum(x, 1e-9))


def niveles(x, ritmo, segundos=0.01):
    largo = int(ritmo * segundos)
    corte = x[:, :x.shape[1] // largo * largo].reshape(x.shape[0], -1, largo)
    return db(np.sqrt((corte ** 2).mean(axis=(0, 2))))


def lufs(x, ritmo):
    """Volumen integrado según ITU-R BS.1770-4, con sus dos compuertas."""
    y = resample_poly(x, 48000 // np.gcd(48000, ritmo), ritmo // np.gcd(48000, ritmo), axis=1)
    y = lfilter([1.53512485958697, -2.69169618940638, 1.19839281085285], [1, -1.69065929318241, 0.73248077421585], y)
    y = lfilter([1, -2, 1], [1, -1.99004745483398, 0.99007225036621], y)
    bloque, salto = 19200, 4800
    if y.shape[1] < bloque:
        y = np.pad(y, ((0, 0), (0, bloque - y.shape[1])))
    fuerza = np.array([(y[:, i:i + bloque] ** 2).mean(axis=1).sum() for i in range(0, y.shape[1] - bloque + 1, salto)])
    medir = lambda f: -0.691 + 10 * np.log10(np.maximum(f, 1e-12))
    pasan = fuerza[medir(fuerza) > -70]
    if not len(pasan):
        return -70.0
    return float(medir(pasan[medir(pasan) > medir(pasan.mean()) - 10].mean()))


def contar_golpes(x, ritmo):
    agudo = sosfilt(butter(2, 150, "high", fs=ritmo, output="sos"), x)
    nivel = np.convolve(niveles(agudo, ritmo), np.ones(3) / 3, "same")
    nivel = np.concatenate([[-90], nivel, [-90]])
    picos, _ = find_peaks(nivel, height=nivel.max() - 22, prominence=9, distance=15)
    return len(picos)


def en_bucle(x, ritmo, segundos=2):
    """Sin el silencio de las puntas, y con el final fundido sobre el principio: se repite sin que se note la unión."""
    suena = np.flatnonzero(niveles(x, ritmo) > SILENCIO)
    if not len(suena) or (suena[-1] - suena[0]) * 0.01 < segundos * 4:
        return x
    x = x[:, int(suena[0] * 0.01 * ritmo):int((suena[-1] + 1) * 0.01 * ritmo)]
    largo = segundos * ritmo
    sube = np.sin(np.linspace(0, np.pi / 2, largo))
    return np.concatenate([x[:, -largo:] * sube[::-1] + x[:, :largo] * sube, x[:, largo:-largo]], axis=1)


def revisar(nombre, archivo, esperado):
    """Devuelve (sonido como se va a oír, ritmo, datos, lo que no pasó)."""
    x, ritmo = leer(archivo)
    if nombre in MUSICA:
        x = en_bucle(x, ritmo)
    return x, ritmo, *medir(nombre, x, ritmo, esperado)


def medir(nombre, x, ritmo, esperado):
    """Devuelve (datos para mostrar, lo que no pasó)."""
    nivel, dura = niveles(x, ritmo), x.shape[1] / ritmo
    suena = np.flatnonzero(nivel > SILENCIO)
    if not len(suena):
        return {"Duración": f"{dura:.1f} s"}, ["está en silencio"]
    antes, despues = suena[0] * 0.01, dura - (suena[-1] + 1) * 0.01
    tope = float(np.abs(x).max())
    saturadas = int((np.abs(x) >= 0.999).sum())
    volumen, final = lufs(x, ritmo), float(nivel[-3:].max())
    hueco = int(np.diff(suena).max(initial=1)) - 1   # el silencio más largo entre dos sonidos
    datos = {"Duración": f"{dura:.1f} s", "Silencio": f"{antes:.2f} s antes, {despues:.2f} s después",
             "Pico": f"{db(tope):.1f} dBFS", "Volumen": f"{volumen:.1f} LUFS"}
    fallas = []
    if nombre in MUSICA and dura < esperado * 0.8 or nombre not in MUSICA and abs(dura - esperado) > 0.25:
        fallas.append(f"dura {dura:.1f} s en lugar de {esperado} s")
    if antes > (0.5 if nombre in MUSICA else 0.15):
        fallas.append(f"tarda {antes:.2f} s en empezar")
    if saturadas > 50:   # menos no se oye
        fallas.append(f"satura ({saturadas} muestras al tope)")
    if nombre not in MUSICA and final > nivel.max() - 25:
        fallas.append("se corta de golpe al final")
    if nombre in MUSICA and hueco > 30:
        fallas.append(f"tiene un hueco de {hueco * 0.01:.1f} s")
    if nombre in GOLPES:
        golpes, (minimo, maximo) = contar_golpes(x, ritmo), GOLPES[nombre]
        datos["Golpes"] = str(golpes)
        if not minimo <= golpes <= maximo:
            fallas.append(f"{golpes} golpes; esperaba " + (str(minimo) if minimo == maximo else f"de {minimo} a {maximo}"))
    return datos, fallas


def espectrograma(x, ritmo):
    f, _, z = stft(x.mean(axis=0), ritmo, nperseg=2048, noverlap=2048 - max(64, min(1024, x.shape[1] // 500)))
    fuerza = db(np.abs(z))
    filas = np.searchsorted(f, np.geomspace(60, min(18000, ritmo / 2 - 1), 120))
    v = np.clip((fuerza[filas][::-1] - fuerza.max() + 75) / 75, 0, 1)[..., None]
    puntas = np.array([[10, 26, 22], [26, 110, 84], [240, 196, 84], [255, 250, 225]], float)
    lugar = v[..., 0] * 3
    i = np.minimum(lugar.astype(int), 2)
    color = puntas[i] + (puntas[i + 1] - puntas[i]) * (lugar - i)[..., None]
    salida = io.BytesIO()
    Image.fromarray(color.astype(np.uint8)).resize((480, 120)).save(salida, "PNG", optimize=True)
    return salida.getvalue()


def a_mp3(x, ritmo, kbps):
    salida = io.BytesIO()
    with av.open(salida, "w", format="mp3") as f:
        pista = f.add_stream("libmp3lame", rate=ritmo, layout="stereo")
        pista.bit_rate = kbps * 1000
        cuadro = av.AudioFrame.from_ndarray(np.ascontiguousarray(np.clip(x, -1, 1), np.float32), "fltp", "stereo")
        cuadro.sample_rate = ritmo
        for c in av.AudioResampler("s16p", "stereo", ritmo).resample(cuadro):
            f.mux(pista.encode(c))
        f.mux(pista.encode(None))
    return salida.getvalue()


def dato(tipo, contenido):
    return f"data:{tipo};base64," + base64.b64encode(contenido).decode()


ESTILO = """:root{color-scheme:light dark;--bg:light-dark(#fff,#0d1a16);--ink:light-dark(#13241e,#e6efe9);
--soft:light-dark(#eaf2ed,#16302a);--bad:light-dark(#a3271b,#ff9d8a);--good:light-dark(#1d6b46,#7fd6a6)}
:root[data-theme=light]{color-scheme:light}:root[data-theme=dark]{color-scheme:dark}
*{box-sizing:border-box;min-width:0}body{margin:0;background:var(--bg);color:var(--ink);font:16px/1.5 system-ui,sans-serif}
main{max-width:1200px;margin:auto;padding:24px 16px 64px}h1{font-size:34px;line-height:1.1;margin:0 0 8px}
h2{font-size:24px;margin:40px 0 4px}h3{font-size:16px;margin:16px 0 8px}p{max-width:70ch;margin:0 0 8px}
.v{display:grid;grid-template-columns:repeat(auto-fit,minmax(min(100%,300px),1fr));gap:16px}
article{background:var(--soft);border-radius:8px;padding:12px}article b{font-size:20px}
img{width:100%;height:90px;display:block;border-radius:4px;margin:8px 0}audio{width:100%}
dl{display:grid;grid-template-columns:auto 1fr;gap:0 12px;margin:8px 0;font-size:14px}dd{margin:0}
.mal{color:var(--bad)}.bien{color:var(--good)}summary{cursor:pointer;font-size:14px}details p{font-size:14px}"""


def main():
    pagina, carpetas = Path(sys.argv[1]), [Path(c) for c in sys.argv[2:]]
    pagina.mkdir(parents=True, exist_ok=True)
    partes = []
    for carpeta in carpetas:
        fichas = {a: json.loads(a.with_suffix(".json").read_text("utf-8")) for a in sorted(carpeta.glob("*.flac"))}
        modelo = MODELOS.get(carpeta.name, carpeta.name)
        partes.append(f"<h2>{modelo}</h2>")
        for nombre, titulo in TITULOS.items():
            versiones = [a for a in fichas if a.stem.rsplit("-", 1)[0] == nombre]
            if not versiones:
                continue
            partes.append(f"<h3>{titulo}</h3><div class=v>")
            for letra, archivo in zip("ABCDEFGHIJ", versiones):
                x, ritmo, datos, fallas = revisar(nombre, archivo, fichas[archivo]["segundos"])
                print(carpeta.name, letra, archivo.stem, datos, fallas)
                mp3 = f"{carpeta.name}-{archivo.stem}.mp3"
                (pagina / mp3).write_bytes(a_mp3(x, ritmo, 128 if nombre in MUSICA else 160))
                filas = "".join(f"<dt>{k}</dt><dd>{v}</dd>" for k, v in datos.items())
                aviso = f"<p class=mal>Para revisar: {'; '.join(fallas)}.</p>" if fallas \
                    else "<p class=bien>Pasó todas las mediciones.</p>"
                quien = f"{titulo}, versión {letra}, {modelo}"
                partes.append(
                    f'<article><b>{letra}</b>{" <small>en bucle</small>" if nombre in MUSICA else ""}'
                    f'<img alt="Espectrograma de {quien}" src="{dato("image/png", espectrograma(x, ritmo))}">'
                    f'<audio controls preload=none {"loop" if nombre in MUSICA else ""} aria-label="{quien}" src="{mp3}"></audio>'
                    f"<dl>{filas}</dl>{aviso}</article>")
            prompts = dict.fromkeys(fichas[a]["prompt"] for a in versiones)
            partes.append("</div><details><summary>Texto usado</summary>"
                          + "".join(f"<p lang=en>{html.escape(p)}</p>" for p in prompts) + "</details>")
    (pagina / "index.html").write_text(f"""<!DOCTYPE html><html lang=es><head><meta charset=utf-8><title>Sonidos de prueba</title>
<meta name="claude:search" content="Página para escuchar y elegir música y efectos de prueba de un juego en la jungla. Cada sonido tiene varias versiones con reproductor, espectrograma y mediciones, agrupadas por modelo y por sonido.">
<meta name=viewport content="width=device-width"><style>{ESTILO}</style></head><body><main>
<h1>Sonidos de prueba</h1>
<p>Escuchá cada uno y decime cuál te gusta, por ejemplo: "pasos B, rugido ninguno". La música y los ambientes se repiten solos, como en el juego.</p>
<p>Las mediciones solo muestran si hay algo roto. No dicen si suena bien ni si se parece a lo pedido.</p>
{''.join(partes)}</main></body></html>""", "utf-8")


if __name__ == "__main__":
    main()
