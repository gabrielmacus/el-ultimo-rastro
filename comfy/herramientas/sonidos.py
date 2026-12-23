"""Genera los sonidos de sonidos.json con Stable Audio en ComfyUI, de a pocos y al final de la cola.

    python sonidos.py                              revisa el pedido contra ComfyUI, sin mandar nada
    python sonidos.py --enviar --salida <carpeta>  los genera (los que ya están se saltean)

Con --modelo open-1.0 usa ese en lugar de 3-medium. Con --solo pasos,carta hace nada más que esos. Los que no pasan la medición de escuchar.py se
hacen una vez más. Nunca toca lo que otros tienen en la cola."""
import argparse, json, sys, time, uuid
import urllib.parse, urllib.request
from pathlib import Path
import escuchar

BASE = "http://127.0.0.1:8188"
GRUPO = 6   # cuántos se mandan juntos
PAUSA = 12   # segundos entre un grupo y otro: sprites mira la cola cada 5, y así puede entrar
# Los valores de la plantilla oficial de cada uno. "maximo" son los segundos que sabe hacer
MODELOS = {
    "3-medium": {"modelo": "stable_audio_3_medium.safetensors", "texto": "t5gemma_b_b_ul2.safetensors",
                 "maximo": 150, "muestreo": {"steps": 8, "cfg": 1, "sampler_name": "lcm", "scheduler": "simple"}},
    "open-1.0": {"modelo": "stable-audio-open-1.0.safetensors", "texto": "t5-base.safetensors", "maximo": 45,
                 "muestreo": {"steps": 50, "cfg": 4.98, "sampler_name": "dpmpp_3m_sde_gpu", "scheduler": "exponential"}},
}


def pedir(ruta, datos=None):
    cuerpo = None if datos is None else json.dumps(datos).encode()
    pedido = urllib.request.Request(BASE + ruta, cuerpo, {"Content-Type": "application/json"} if cuerpo else {})
    with urllib.request.urlopen(pedido, timeout=60) as r:
        return r.read()


def ajustar(sonido, modelo):
    """El texto y la duración, recortados a lo que el modelo sabe hacer."""
    segundos = min(sonido["segundos"], modelo["maximo"])
    return sonido["prompt"].replace(f"Length: {sonido['segundos']} seconds", f"Length: {segundos} seconds"), segundos


def grafo(modelo, prompt, segundos, semilla):
    def nodo(clase, **entradas):
        return {"class_type": clase, "inputs": entradas}
    return {
        "modelo": nodo("CheckpointLoaderSimple", ckpt_name=modelo["modelo"]),
        "clip": nodo("CLIPLoader", clip_name=modelo["texto"], type="stable_audio", device="default"),
        "si": nodo("CLIPTextEncode", text=prompt, clip=["clip", 0]),
        "no": nodo("CLIPTextEncode", text="", clip=["clip", 0]),
        "vacio": nodo("EmptyLatentAudio", seconds=segundos, batch_size=1),
        "muestras": nodo("KSampler", model=["modelo", 0], positive=["si", 0], negative=["no", 0],
                         latent_image=["vacio", 0], seed=semilla, denoise=1, **modelo["muestreo"]),
        "audio": nodo("VAEDecodeAudio", samples=["muestras", 0], vae=["modelo", 2]),
        # Va a la carpeta temporal de ComfyUI, en flac
        "salida": nodo("PreviewAudio", audio=["audio", 0]),
    }


def problemas(armado, nodos):
    """Lo que ComfyUI rechazaría: nodos, entradas, opciones, rangos o conexiones que no van."""
    lista = []
    for nombre, n in armado.items():
        ficha = nodos.get(n["class_type"])
        if ficha is None:
            lista.append(f"{nombre}: no existe el nodo {n['class_type']}")
            continue
        entradas = {**ficha["input"].get("required", {}), **ficha["input"].get("optional", {})}
        for falta in set(ficha["input"].get("required", {})) - set(n["inputs"]):
            lista.append(f"{nombre}: falta {falta}")
        for clave, valor in n["inputs"].items():
            if clave not in entradas:
                lista.append(f"{nombre}: sobra {clave}")
                continue
            tipo, extra = entradas[clave][0], (entradas[clave] + [{}])[1]
            opciones = tipo if isinstance(tipo, list) else extra.get("options")
            if isinstance(valor, list):
                da = nodos[armado[valor[0]]["class_type"]]["output"][valor[1]]
                if da != tipo:
                    lista.append(f"{nombre}: {clave} pide {tipo} y recibe {da}")
            elif opciones is not None and valor not in opciones:
                lista.append(f"{nombre}: no está {valor}")
            elif not extra.get("min", valor) <= valor <= extra.get("max", valor):
                lista.append(f"{nombre}: {clave} = {valor} fuera de rango")
    return lista


def encolar(armado):
    return json.loads(pedir("/prompt", {"prompt": armado, "client_id": uuid.uuid4().hex}))["prompt_id"]


def recibir(pid):
    while not (hecho := json.loads(pedir(f"/history/{pid}")).get(pid)):
        time.sleep(5)
    if hecho["status"]["status_str"] != "success":
        raise RuntimeError(json.dumps(hecho["status"]["messages"][-1])[:900])
    return pedir("/view?" + urllib.parse.urlencode(hecho["outputs"]["salida"]["audio"][0]))


def hacer(grupo, modelo, salida):
    """Un grupo entero al final de la cola. Devuelve los que no pasaron la medición."""
    mal, enviados = [], [(encolar(grafo(modelo, *pedido[1:])), pedido) for pedido in grupo]
    for pid, (nombre, prompt, segundos, semilla) in enviados:
        archivo = salida / f"{nombre}-{semilla}.flac"
        archivo.write_bytes(recibir(pid))   # si algo falla, se corta acá
        ficha = {"modelo": modelo["modelo"], "semilla": semilla, "segundos": segundos, "prompt": prompt}
        archivo.with_suffix(".json").write_text(json.dumps(ficha, ensure_ascii=False, indent=2), "utf-8")
        _, _, _, fallas = escuchar.revisar(nombre, archivo, segundos)
        print(f"{time.strftime('%H:%M:%S')}  {archivo.name}  {'; '.join(fallas) or 'bien'}", flush=True)
        if fallas:
            mal.append((nombre, prompt, segundos, semilla))
    return mal


def en_grupos(pedidos, modelo, salida):
    """De a GRUPO, y el primero solo, para saber si anda. Entre uno y otro deja entrar a los sprites."""
    pedidos, mal, cuantos = [p for p in pedidos if not (salida / f"{p[0]}-{p[3]}.flac").exists()], [], 1
    while pedidos:
        mal += hacer(pedidos[:cuantos], modelo, salida)
        pedidos, cuantos = pedidos[cuantos:], GRUPO
        time.sleep(PAUSA)
    return mal


def main():
    opciones = argparse.ArgumentParser()
    opciones.add_argument("--enviar", action="store_true")
    opciones.add_argument("--salida", type=Path)
    opciones.add_argument("--solo", default="")
    opciones.add_argument("--modelo", choices=MODELOS, default="3-medium")
    elegido = opciones.parse_args()
    if elegido.enviar and elegido.salida is None:
        opciones.error("--enviar necesita --salida")
    sonidos = json.loads(Path(__file__).with_name("sonidos.json").read_text("utf-8"))
    solo = set(filter(None, elegido.solo.split(",")))
    if solo - set(sonidos):
        opciones.error("no conozco: " + ", ".join(sorted(solo - set(sonidos))))
    modelo = MODELOS[elegido.modelo]
    tandas = [(nombre, *ajustar(s, modelo), semilla) for nombre, s in sonidos.items() if not solo or nombre in solo
              for semilla in s["semillas"]]

    nodos = json.loads(pedir("/object_info"))
    fallas = sorted({p for _, *pedido in tandas for p in problemas(grafo(modelo, *pedido), nodos)})
    print(f"{len(tandas)} sonidos. " + ("El pedido está bien." if not fallas else "Problemas:\n  " + "\n  ".join(fallas)))
    if fallas:
        sys.exit(1)
    if not elegido.enviar:
        return
    elegido.salida.mkdir(parents=True, exist_ok=True)
    mal = en_grupos(tandas, modelo, elegido.salida)
    if mal:
        print(f"Otra oportunidad para {len(mal)}, con otra semilla", flush=True)
        en_grupos([(*pedido, semilla + 100) for *pedido, semilla in mal], modelo, elegido.salida)


if __name__ == "__main__":
    main()
