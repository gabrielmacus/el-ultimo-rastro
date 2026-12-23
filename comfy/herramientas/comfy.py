"""Habla con ComfyUI. Las imágenes vuelven por websocket: no quedan en el historial ni en la carpeta de salida."""
import asyncio, io, struct, sys, uuid
import aiohttp
from PIL import Image

BASE = "http://127.0.0.1:8188"


def nodo(clase, **entradas):
    return {"class_type": clase, "inputs": entradas}


async def _subir(http, nombre, imagen):
    datos = io.BytesIO()
    imagen.save(datos, "PNG")
    form = aiohttp.FormData()
    form.add_field("image", datos.getvalue(), filename=nombre, content_type="image/png")
    form.add_field("type", "temp")
    form.add_field("overwrite", "true")
    async with http.post(BASE + "/upload/image", data=form) as r:
        r.raise_for_status()
        return (await r.json())["name"] + " [temp]"


async def _correr(armar, imagenes):
    yo = uuid.uuid4().hex
    async with aiohttp.ClientSession(timeout=aiohttp.ClientTimeout(total=None, connect=10)) as http:
        avisado = False
        while True:  # si hay algo en la cola, no es nuestro: esperamos
            async with http.get(BASE + "/queue") as r:
                cola = await r.json()
            if not cola["queue_running"] and not cola["queue_pending"]:
                break
            if not avisado:
                print("  hay otra corrida en la cola: espero", flush=True)
                avisado = True
            await asyncio.sleep(5)
        subidas = {k: await _subir(http, f"hoja_{yo}_{k}.png", v) for k, v in imagenes.items()}
        grafo = armar(subidas)
        async with http.ws_connect(f"{BASE.replace('http', 'ws')}/ws?clientId={yo}", max_msg_size=0) as ws:
            async with http.post(BASE + "/prompt", json={"prompt": grafo, "client_id": yo}) as r:
                resp = await r.json()
            if "prompt_id" not in resp:
                raise RuntimeError(str(resp)[:900])
            pid, actual, fotos = resp["prompt_id"], None, {}
            async for m in ws:
                if m.type == aiohttp.WSMsgType.BINARY:
                    tipo = struct.unpack(">I", m.data[:4])[0]
                    if tipo == 1 and actual and grafo[actual]["class_type"] == "SaveImageWebsocket":
                        fotos.setdefault(actual, []).append(Image.open(io.BytesIO(m.data[8:])).copy())
                elif m.type == aiohttp.WSMsgType.TEXT:
                    d = m.json()
                    info = d.get("data", {})
                    if info.get("prompt_id") != pid:
                        continue
                    if d["type"] == "executing":
                        actual = info.get("node")
                        if actual is None:
                            break
                    elif d["type"] in ("execution_error", "execution_interrupted"):
                        raise RuntimeError(info.get("exception_message", "corrida interrumpida"))
                    elif d["type"] == "execution_success":
                        break
                else:
                    raise RuntimeError("se cortó la conexión con ComfyUI")
        async with http.get(f"{BASE}/history/{pid}") as r:
            salidas = (await r.json()).get(pid, {}).get("outputs", {})
        textos = {k: v["text"] for k, v in salidas.items() if "text" in v}
        return fotos, textos


def correr(armar, **imagenes):
    """armar(nombres) devuelve el grafo; imagenes son PIL. Devuelve (fotos por nodo, textos por nodo)."""
    return asyncio.run(_correr(armar, imagenes))
