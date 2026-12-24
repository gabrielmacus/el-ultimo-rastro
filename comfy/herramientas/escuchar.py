"""Mide los sonidos de sonidos.py y arma una sola página para escucharlos y elegir.

    python escuchar.py <carpeta de la página> <carpeta de un modelo> [<otra> ...]

Al final van los que ya están en el juego (modules/audio/files).

Las mediciones dicen si hay algo roto, no si suena bien. Los originales no se tocan: la página lleva copias en mp3."""
import base64, html, io, json, sys
from pathlib import Path
import av
import numpy as np
from PIL import Image
from scipy.signal import butter, find_peaks, lfilter, resample_poly, sosfilt, stft

MODELOS = {"open-1.0": "Stable Audio Open 1.0", "3-medium": "Stable Audio 3 Medium",
           "nuevos": "Nuevos, con Stable Audio 3 Medium", "planta": "La voz de la planta, con Qwen3-TTS", "tribus_hablan": "Nueva: las tribus hablan"}
TITULOS = {"exploracion": "Música de exploración", "exploracion_noche": "Música de noche", "pelea": "Música de pelea", "pelea_tribal": "Música de pelea, más tribal", "pasos": "Pasos",
           "machetazo": "Machetazo", "rugido": "Rugido", "rugido_puma": "Puma", "rugido_ocelote": "Ocelote", "grito_tribu": "Grito de guerra de una tribu",
           "forastero": "Quemadores: «¡Forastero!», nueva", "forastero_anterior": "Quemadores: «¡Forastero!», la anterior", "grito_quemadores": "Quemadores: el grito de ataque, para comparar",
           "planta_limpia": "La planta, limpia", "planta_efecto": "La planta, con un efecto leve",
           "grito_cuidadores": "Cuidadores: grito de ataque",
           "quejido_cuidadores": "Cuidadores: al recibir un golpe",
           "saludo_cuidadores": "Cuidadores: saludo",
           "quejido_quemadores": "Quemadores: al recibir un golpe",
           "saludo_quemadores": "Quemadores: saludo",
           "grito_escondidos": "Escondidos: grito de ataque",
           "quejido_escondidos": "Escondidos: al recibir un golpe",
           "saludo_escondidos": "Escondidos: saludo", "carta": "Carta", "ambiente_dia": "Ambiente de día",
           "ambiente_noche": "Ambiente de noche", "amanecer": "Amanecer", "juntar": "Juntar algo",
           "comienzo_pelea": "Comienzo de la pelea", "golpe": "Golpe recibido", "ganar": "Ganar", "perder": "Perder"}
GOLPES = {"pasos": (4, 6), "machetazo": (1, 2), "carta": (1, 1), "golpe": (1, 1), "grito_tribu": (1, 1), "grito_cuidadores": (1, 1), "quejido_cuidadores": (1, 1), "grito_quemadores": (1, 1), "quejido_quemadores": (1, 1), "grito_escondidos": (1, 1), "quejido_escondidos": (1, 1)}   # cuántos se esperan
MUSICA = ("exploracion", "exploracion_noche", "pelea", "pelea_tribal", "ambiente_dia", "ambiente_noche")   # las que se repiten
EN_JUEGO = {"tender_cry": "Cuidadores: ataque", "tender_groan": "Cuidadores: golpe recibido", "tender_greeting": "Cuidadores: saludo", 
            "burner_alarm": "Quemadores, al verte: «¡Forastero!»", "burner_warning": "Quemadores, si dudan y te acercás: «¡Fuera de acá!»", "burner_charge": "Quemadores, al perseguirte: «¡A él!»",
            "tender_alarm": "Cuidadores, al verte: «¡Forastero!»", "tender_warning": "Cuidadores, si te acercás de más: «¡Atrás!»",
            "hidden_alarm": "Escondidos, al verte: «¡Forastero!»", "hidden_charge": "Escondidos, si te toman por enemigo: «¡Viene alguien!»",
            "burner_cry": "Quemadores: ataque", "burner_groan": "Quemadores: golpe recibido", "burner_greeting": "Quemadores: saludo", 
            "hidden_cry": "Escondidos: ataque", "hidden_groan": "Escondidos: golpe recibido", "hidden_greeting": "Escondidos: saludo", 
            "exploring": "Música de exploración", "night": "Música de noche", "day_ambience": "Ambiente de día", "night_ambience": "Ambiente de noche",
            "fighting": "Música de pelea", "step": "Pasos", "blade": "Machetazo en la pelea", "chop": "Talar",
            "roar_jaguar": "Jaguar", "puma": "Puma", "ocelot": "Ocelote", "card": "Carta", "dawn": "Amanecer", "gathered": "Juntar algo",
            "encounter": "Comienzo de la pelea", "hurt": "Golpe recibido", "won": "Ganar", "lost": "Perder"}
ARCHIVOS = Path(__file__).resolve().parents[2] / "modules/audio/files"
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


def reforzar(x, ritmo):
    """Más cuerpo grave y más ataque para un golpe. Lo que se pasa se redondea, así no satura."""
    x = x / np.abs(x).max()
    grave = sosfilt(butter(2, 140, fs=ritmo, output="sos"), x)
    agudo = sosfilt(butter(2, 2000, "high", fs=ritmo, output="sos"), x)
    inicio = int(np.abs(x).max(axis=0).argmax())
    ataque = np.exp(-np.abs(np.arange(x.shape[1]) - inicio) / (0.012 * ritmo))
    x = np.tanh(1.6 * (x + 1.2 * grave + 0.8 * agudo * ataque))
    return x * 0.8 / np.abs(x).max()


def punto_de_bucle(x, ritmo):
    """Dónde empieza y termina la parte que se repite, en segundos, y cuánto se parecen las dos puntas (de 0 a 1).

    Busca dos momentos que suenen igual: uno cuando ya pasó la introducción y otro cerca del final."""
    paso = ritmo // 100
    f, t, z = stft(x.mean(axis=0), ritmo, nperseg=4096, noverlap=4096 - paso)
    bandas = np.searchsorted(f, np.geomspace(50, 8000, 41))
    v = np.log1p(100 * np.stack([np.abs(z[a:max(b, a + 1)]).mean(axis=0) for a, b in zip(bandas, bandas[1:])]))
    v = np.concatenate([v - v.mean(axis=1, keepdims=True), 2 * np.maximum(np.diff(v, prepend=v[:, :1]), 0)])
    nivel = np.convolve(niveles(x, ritmo, 0.1), np.ones(20) / 20, "same")
    fuerte = np.flatnonzero(nivel > np.percentile(nivel, 60) - 2)
    entra = max(4.0, fuerte[0] * 0.1)   # la parte intensa
    n, ventana = v.shape[1], 300   # 3 segundos
    limite = min(int((entra + 20) * 100), n // 2)
    juntar = lambda momentos: np.stack([(w := v[:, m:m + ventana:3].ravel()) / np.linalg.norm(w) for m in momentos])
    desdes, fines = np.arange(int(entra * 100), limite, 5), np.arange(max(n - 2000, limite + 3000), n - ventana, 5)
    parecidos = juntar(desdes) @ juntar(fines).T
    # Ni donde se apaga ni donde respira: las dos puntas a pleno, y a un volumen parecido
    segundo = np.convolve(niveles(x, ritmo), np.ones(100) / 100, "same")
    lleno = np.percentile(segundo, 50) - 4
    puntas = lambda m: np.minimum(segundo[m], segundo[np.minimum(m + 100, n - 1)])
    a, b = puntas(desdes)[:, None], puntas(fines)[None, :]
    parecidos = parecidos - ((a < lleno) | (b < lleno)) - np.abs(a - b) * 0.03
    i, j = np.unravel_index(parecidos.argmax(), parecidos.shape)
    parecido, desde, fin = float(parecidos[i, j]), int(desdes[i]), int(fines[j])
    # Ajuste fino, sobre la onda, para que caigan juntas
    a = x.mean(axis=0)[desde * paso:desde * paso + ritmo]
    zona = x.mean(axis=0)[fin * paso - ritmo // 10:fin * paso + ritmo + ritmo // 10]
    corrido = int(np.argmax(np.correlate(zona, a, "valid"))) if len(zona) > len(a) else ritmo // 10
    return desde * paso / ritmo, (fin * paso - ritmo // 10 + corrido) / ritmo, parecido


def con_introduccion(x, ritmo, desde, hasta, veces=2, fundido=0.08):
    """La introducción una vez, y la parte que se repite tantas veces."""
    i, j, largo = int(desde * ritmo), int(hasta * ritmo), int(fundido * ritmo)
    sube = np.sin(np.linspace(0, np.pi / 2, largo))
    vuelta = x[:, i:j].copy()
    vuelta[:, -largo:] = vuelta[:, -largo:] * sube[::-1] + x[:, i - largo:i] * sube
    return np.concatenate([x[:, :i]] + [vuelta] * veces, axis=1)


def revisar(nombre, archivo, esperado):
    """Devuelve (sonido como se va a oír, ritmo, datos, lo que no pasó)."""
    x, ritmo = leer(archivo)
    if nombre.startswith("pelea"):
        desde, hasta, parecido = punto_de_bucle(x, ritmo)
        datos, fallas = medir(nombre, x, ritmo, esperado)
        oido = con_introduccion(x, ritmo, desde, hasta)
        n = niveles(oido[:, int((hasta - 0.2) * ritmo):int((hasta + 0.2) * ritmo)], ritmo, 0.1)
        datos |= {"Se repite": f"de {desde:.1f} a {hasta:.1f} s", "Unión": f"en {int(hasta) // 60}:{int(hasta) % 60:02d}, "
                  f"parecido {parecido:.2f}, salto {abs(n[1] - n[2]):.1f} dB"}
        return oido * min(1, 0.89 / np.abs(oido).max()), ritmo, datos, fallas
    if nombre in MUSICA:
        x = en_bucle(x, ritmo)
    datos, fallas = medir(nombre, x, ritmo, esperado)
    if nombre == "golpe":
        x = reforzar(x, ritmo)
        datos["Reforzado"] = f"{lufs(x, ritmo):.1f} LUFS, pico {db(np.abs(x).max()):.1f} dBFS"
    return x, ritmo, datos, fallas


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


JUEGO_ARRIBA = "--juego-arriba" in sys.argv   # cuando lo nuevo ya está en el juego


def main():
    pagina, carpetas = Path(sys.argv[1]), [Path(c) for c in sys.argv[2:] if c != "--juego-arriba"]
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
                    f'<article><b>{letra}</b>{" <small>introducción y dos vueltas</small>" if nombre.startswith("pelea") else " <small>en bucle</small>" if nombre in MUSICA else ""}'
                    f'<img alt="Espectrograma de {quien}" src="{dato("image/png", espectrograma(x, ritmo))}">'
                    f'<audio controls preload=none {"loop" if nombre in MUSICA and not nombre.startswith("pelea") else ""} aria-label="{quien}" src="{mp3}"></audio>'
                    f"<dl>{filas}</dl>{aviso}</article>")
            prompts = dict.fromkeys(fichas[a]["prompt"] for a in versiones)
            partes.append("</div><details><summary>Texto usado</summary>"
                          + "".join(f"<p lang=en>{html.escape(p)}</p>" for p in prompts) + "</details>")
    nuevos, partes = partes, []
    partes.append("<h2>Como suenan en el juego</h2><p>Primero las tribus; después, los que ya elegiste.</p><div class=v>")
    for clave, titulo in EN_JUEGO.items():
        archivos = sorted(a for a in ARCHIVOS.glob("*.*") if a.suffix in (".wav", ".mp3") and a.stem.rsplit("_", 1)[0] == clave)
        if archivos:
            partes.append(f"<article><b>{titulo}</b>")
        for i, archivo in enumerate(archivos, 1):
            (pagina / f"juego-{archivo.stem}.mp3").write_bytes(a_mp3(*leer(archivo), 160))
            partes.append(f'<audio controls preload=none aria-label="{titulo} {i}" src="juego-{archivo.stem}.mp3"></audio>')
        if archivos:
            partes.append("</article>")
    partes.append("</div>")
    (pagina / "index.html").write_text(f"""<!DOCTYPE html><html lang=es><head><meta charset=utf-8><title>Sonidos de prueba</title>
<meta name="claude:search" content="Página para escuchar y elegir música y efectos de prueba de un juego en la jungla. Cada sonido tiene varias versiones con reproductor, espectrograma y mediciones, agrupadas por modelo y por sonido.">
<meta name=viewport content="width=device-width"><style>{ESTILO}</style></head><body><main>
<h1>Sonidos de prueba</h1>
<p>Escuchá cada uno y decime cuál te gusta, por ejemplo: "sí" o "no, más agresivo". Lo nuevo está arriba.</p>
<p>Las mediciones solo muestran si hay algo roto. No dicen si suena bien ni si se parece a lo pedido.</p>
{''.join(partes + nuevos if JUEGO_ARRIBA else nuevos + partes)}</main></body></html>""", "utf-8")


if __name__ == "__main__":
    main()
