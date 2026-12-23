"""Hace una lista de personajes y movimientos, uno atrás de otro, y al final arma la página y el resumen.

tanda.py <lista.json> <carpeta de salida> [--mostrar]

La lista: [{"nombre": "puma-correr", "vistas": "comfy/puma-vistas", "movimiento": "correr", "patas": 4}, …]
Cada dato, salvo el nombre, es una opción de hoja.py. Con --mostrar solo dice qué haría.
Si se corta, se vuelve a correr igual: lo que ya tiene informe no se repite.
"""
import json
import subprocess
import sys
import time
from pathlib import Path

import pagina

HOJA = Path(__file__).with_name("hoja.py")


def pedido(ficha, salida):
    opciones = [x for k, v in ficha.items() if k != "nombre" for x in ([f"--{k}"] if v is True else [f"--{k}", str(v)])]
    return [sys.executable, "-u", str(HOJA), *opciones, "--salida", str(salida)]


def libre(carpeta, nombre):
    """Una corrida cortada deja archivos sin informe: no se pisa, se usa otra carpeta."""
    n, salida = 1, carpeta / nombre
    while salida.exists() and any(salida.iterdir()) and not (salida / "informe.json").exists():
        n += 1
        salida = carpeta / f"{nombre}-{n}"
    return salida


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    fichas = json.loads(Path(sys.argv[1]).read_text(encoding="utf-8"))
    carpeta = Path(sys.argv[2])
    hechas, caidas, lineas = [], [], []
    for f in fichas:
        salida = libre(carpeta, f["nombre"])
        if "--mostrar" in sys.argv:
            print(" ".join(pedido(f, salida)[2:]))
            continue
        empezo = time.time()
        if not (salida / "informe.json").exists():
            carpeta.mkdir(parents=True, exist_ok=True)
            with (carpeta / f"{f['nombre']}.log").open("a", encoding="utf-8") as log:   # si una falla, sigue con la otra
                subprocess.run(pedido(f, salida), stdout=log, stderr=subprocess.STDOUT, check=False)
        if (salida / "informe.json").exists():
            hechas.append(salida)
            estados = ", ".join(f"{v} {e}" for v, e, _ in pagina.vistas_de(salida))
            lineas.append(f"{f['nombre']}: {estados} ({(time.time() - empezo) / 60:.0f} min)")
        else:
            caidas.append(f["nombre"])
            lineas.append(f"{f['nombre']}: no se pudo hacer, ver {f['nombre']}.log")
        print(lineas[-1], flush=True)
    if "--mostrar" not in sys.argv:
        lineas.append(pagina.armar(carpeta / "pagina", hechas, caidas))
        (carpeta / "resumen.txt").write_text("\n".join(lineas) + "\n", encoding="utf-8")
        print(lineas[-1])


if __name__ == "__main__":
    main()
