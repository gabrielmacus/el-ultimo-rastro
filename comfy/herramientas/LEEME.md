# Hoja de sprites con un solo comando

De una imagen del personaje a su hoja animada en 8 direcciones. ComfyUI tiene que estar abierto. Usa solo modelos ya instalados.

```
$py = "$env:LOCALAPPDATA\Comfy-Desktop\ComfyUI-Installs\ComfyUI\ComfyUI\.venv\Scripts\python.exe"
& $py comfy\herramientas\hoja.py --personaje comfy\estilos\explorador-pixel-art.png --movimiento caminar --tipo bucle --salida comfy\explorador-caminar
```

- `--personaje`: mirando en diagonal, hacia abajo a la derecha.
- `--movimiento`: `caminar`, `correr`, `quieto`, o la acción descripta en inglés ("swings a machete").
- `--tipo`: `bucle` se repite; `unica` pasa una vez (atacar, caer).
- `--arma "wooden spear"`: lo que lleva en la mano derecha. Controla que cada vista la tenga de ese lado.
- `--alto`: alto del cuerpo en la celda, sin contar plumas ni armas (191 es el explorador con sombrero).
- `--direcciones`: por defecto S,SE,E,NE,N. Las otras tres salen espejadas.
- `--zurdo`: para quien lleva algo en una mano. Espejado, le cambiaría de mano: se filman también las vistas con el objeto en la mano
  izquierda, y sus espejos son los lados que le faltan a un diestro. En la ficha del juego va `Carries On One Side`.
- `--vistas carpeta`: usa direcciones ya dibujadas (`…-sur.png`, `…-sureste.png`…). Conviene para que todas las animaciones partan de las mismas.
- `--desde carpeta\intermedios`: rehace la hoja con videos ya generados, sin usar la placa salvo para las caras.
- `--desde … --rehacer E,N --personaje …`: vuelve a dibujar y filmar solo esas direcciones y reutiliza las demás.
- `--intentos`: cuántas veces filma cada dirección si no pasa el control (3).
- `--salida`: carpeta nueva o vacía. Nunca pisa una con archivos.

Qué deja: `hoja.png`, `orden-de-filas.txt`, una tira y una animación por dirección, `vista-todas.webp`, `informe.json`,
los videos en `intermedios`, y **`revision.png`, que es lo único que hay que mirar**: los cuadros finales y las caras ampliadas.

Qué revisa solo, y si falla regenera con otra semilla hasta 2 veces: que el bucle cierre, que no se corte, que no cambie de
tamaño, que no le falte una parte, que los ojos estén dibujados y que no revolee el arma.
**Si dos tomas distintas reciben la misma queja, no filma más:** la marca `DUDA` y sigue. O el video sale siempre así o el control se equivoca, y lo decide alguien.
En las direcciones nuevas mira además que apunten para donde deben, que no cambie el color y que el arma esté en su mano. Si igual no pasa, entrega el mejor intento,
dice `REVISAR` y termina con código 2.

Si una dirección no sale en 3 intentos, prueba una vez más copiando la pose del explorador (`guias`). Si tampoco, no la filma
y la hoja sale sin ella.

Límites: la pierna de arranque está pensada para alguien de dos piernas. No detecta manos raras, ropa que cambia ni un arma
que aparece: eso se ve en `revision.png`. En una acción única no controla el tamaño, porque agacharse o caer lo cambia,
y la cara la revisa solo en los cuadros en que está erguido.

Falla conocida: de espalda, si el personaje quedó apenas girado, los pies se cruzan y puede arrancar corrido unos cuadros.

## Animales de cuatro patas

El mismo comando con `--patas 4`: cambia lo que se pide, controla el lado, el color y las patas, y elige el bucle. Arranca con la pata
delantera izquierda adelante. Se hace en dos pasos, para mirar los dibujos antes de filmar:

    hoja.py --patas 4 --personaje <dibujo SE> --salida jaguar-02-vistas --solo-vistas --retoque "<qué corregirle, en inglés>"
    hoja.py --patas 4 --vistas <carpeta con las 5 vistas> --salida jaguar-02

El segundo tardó 23 minutos. Con `--desde`, sumar `--vistas <carpeta>`: hacia dónde mira cada cuadro se compara con los dibujos quietos.
`hojas_del_juego.py` arma la hoja que usa el juego, con la columna de quieto.

## Que los pies no patinen

`zancada.py <ficha _sheet.tres>` mide en la hoja del juego cuánto avanza el pie apoyado en una vuelta, para cada dirección, y lo escribe en
`strides` de la ficha. `hojas_del_juego.py` ya lo hace solo. En el juego los pasos avanzan con los metros recorridos (`WalkerSprite`), con un
tope de 3 vueltas por segundo: quien va más rápido que `3 x paso` patina lo que falte, y necesita un dibujo de correr.

**Correr:** es otra ficha `_run_sheet.tres`, puesta en `Faster` de la de caminar; el juego cambia sola según la velocidad (`Faster From`).
Su paso se mide en los videos (`zancada.corriendo`), porque en la hoja el pie da saltos demasiado grandes. Un arma en alto o un animal
estirado no entran en el cuadro al tamaño normal: van más chicos en la hoja y `Size` lo compensa.

**Muy lento, o rengo:** `hoja.py --lento` toma una vuelta larga, que ocupa casi todo el video. Si es distinto de cada lado, se filman también SE, E
y NE con `--zurdo`, sin espejar. `ocho_lados.py` junta todo en la hoja del juego, y `descanso.py` arma la de dormir y levantarse (`RestSheet`).

## Muchos de una vez

    tanda.py lista.json comfy\tanda-01 --mostrar     (dice qué haría)
    tanda.py lista.json comfy\tanda-01               (lo hace)

La lista: `[{"nombre": "puma-correr", "vistas": "comfy/puma-vistas", "movimiento": "correr", "patas": 4}, …]`; cada dato es una opción de
`hoja.py`. Si una falla, sigue con la otra. Al final deja `resumen.txt` y `pagina\index.html`, con todas las animaciones marcadas bien, duda o
mal: se tocan las que hay que rehacer y el pedido queda escrito abajo. Un agente mira solo `pagina\dudas.png`.

## Cuando un control se equivoca

`casos\` (las imágenes quedan en la PC de dibujos, fuera del repositorio) guarda los errores y las falsas alarmas que ya tuvimos, con su respuesta correcta. Sumá la imagen y su línea a `casos.json`, corregí
el control y corré `medir_controles.py` (con `--sin-placa` mide solo color y arma). Los casos de `prueba` no se usan para ajustar. Ojo: los de cara y giro ya se miraron al ajustar; para medirlos de nuevo en serio, sumar casos de otro personaje.

**Pisadas:** `pisadas.py <ficha _sheet.tres>` busca en qué pasos se apoya un pie y lo escribe en `footfalls`. Ahí `WalkerSprite` avisa con `stepped`. Quien arrastra un pie lleva `drags_a_foot` en su ficha: pisa solo con el otro.

**Tamaño parejo:** `tamano.py` controla que cada uno mida lo mismo en todas las direcciones, quieto, caminando y corriendo, y que las cosas
quietas midan lo que pide su lista. Con `--corregir <ficha>` lleva cada dirección al tamaño común, con su tranco. `hoja.py` y los que pasan al
juego lo corren solos. Anota las hojas parejas en `tamanos.json`, y una prueba del juego falla con una hoja que no esté anotada. Con 10 % de
diferencia salta casi siempre; con 5 %, menos de la mitad de las veces.

**Cambiar una sola dirección:** `cambiar_vista.py` pone otro dibujo en una dirección de un animal que ya está en el juego, con el color de las demás.

**Gestos cortos, sin filmar:** `armar_poses.py` pone una detrás de otra unas pocas poses fijas, con los pies en el mismo lugar (agacharse, estirar la mano, hablar), y
`accion_al_juego.py` las pasa al juego igual que un video. Cada pose se dibuja de una vez desde el diseño: retocar otra pose deja brazos o armas de más.

Si el video trae algo inventado que no se mueve (una piedra en el piso), `sacar_ajeno.py` lo borra.
De pie, un gesto mide lo mismo que su hoja de caminar: si no, falla una prueba. Para poses de 1024 es `--escala .25`; para videos con `--cuerpo 400`, `.482`.

**Acciones para la pelea:** `filmar_accion.py` filma la acción avanzando de verdad de un lado al otro del cuadro, y
`accion.py` mide qué pies apoyan, propone las fases (aviso, impulso, aire, impacto, recuperación) y avisa si un pie apoyado se corre.
Vale para cualquiera: el cuerpo solo avanza en el aire o dando pasos. `accion_al_juego.py <video> <nombre> [--golpe]` la pasa al juego. Con `--en-mano` se dice qué tiene en la mano, con `--cuadros 0-20,34-40` qué cuadros usar con `--golpe-en` en cuál pega,
con `--amagues` en cuáles amaga, y con `--en-el-lugar` da un paso y vuelve sin ir hasta el otro. Si lo que tiene en la mano es más ancho que él de alto, `--escala` cambia en la misma proporción. Antes
saca solo lo que inventa el video: fondo que se cuela, estelas que se quedan, objetos ajenos (un guante de boxeo, en serio) y cuadros sucios. Mirar
la lámina que deja `--mirar`. En `--quien` va quién es ("young explorer man…"); sin eso, un animal. Lo que no vuelve a la pose del principio, como caer, lleva `--libre`.
Se filma con 8 pasos y la LoRA rápida: comparado cuadro por cuadro con 20 pasos, cara, manos y armas salen iguales y tarda casi la mitad (94 s contra 167). Si una toma sale mal, `--rapido no`.
Para que no aparezca un segundo objeto, no pedir que algo le pegue: pedir que se encoja de dolor.

### Que la cara y las manos no se deformen

Un video largo inventa la cara. Por eso primero se dibujan quietas las poses que importan, y el video solo las une:

1. `pose_clave.py <salida> <hoja> <cuadro> "<qué rehacer>" 7 21`: toma la postura de un cuadro y dibuja de nuevo la cabeza, las manos o el arma. Se elige la
   mejor semilla (40 s cada una).
2. `entre_poses.py <salida> <hoja> <pose A> <cuadro A> <pose B> <cuadro B> <largo> <desde> <hasta> "<acción>"`: filma el paso de una a otra, del mismo tamaño.
3. `empalmar.py <salida.webp> <video:desde-hasta> …`: une los pedazos. Avisa si en el corte el cuerpo no coincide.
4. `accion_al_juego.py … --paleta <diseño> <poses…>`: todos los cuadros quedan con los colores del diseño aprobado, sin ruido ni cambios de tono. El golpe cae
   en el cuadro en que la garra o el arma llega más adelante y en alto.
5. `parecido.py <personaje> <hojas…>`: busca en cada cuadro la cabeza del diseño y dice si la hoja está bien. Las cabezas de cada uno están en `parecido.json`.

**Nada de más ni de menos** (`ajeno.py`, lo llama solo `accion_al_juego.py`): no deja pasar un cuadro con algo que no está en las poses (una planta inventada), con el
fondo colado en el rastro de un arma, o al que le falta algo en el golpe. Se arregla sacando esos cuadros (`--cuadros`) o filmando de nuevo. Si es a propósito, como algo que se lanza, `--igual`.
`ajeno.py <fichas>` revisa hojas ya hechas. **En el pedido no se nombra lo que se golpea:** el modelo lo dibuja. Borrarlo después a mano puede llevarse el arma.
No mira si las rodillas se doblan: en la silueta no se distingue, eso se ve en `revision.png`.

`contacto.py` mide a qué altura y hasta dónde llega el golpe; lo llama solo `accion_al_juego.py`.

## Cosas quietas y pisos

    objetos.py --lista herramientas\objetos.json --salida objetos-mapa [--solo tree_3,rock_1]
    objetos.py --lista herramientas\sotobosque.json --salida sotobosque
    pisos.py

Cada cosa se describe en la lista: qué es (`pide`), su `alto` o `ancho` en el juego y, si es adorno, cuánto `apagar` el color. Lo ya dibujado no se
repite. Mirar solo `revision.png`. `pisos.py` escribe directo en `modules/world/view/ground/`.

La ruina por dentro va en este orden, y lo elegido se copia a `modules/ruins/view/pictures/`:

    objetos.py --lista herramientas\ruina.json --salida ruina
    muros.py
    ruina.py
    muros.py --pisos
    ruina_detalles.py

`muros.py` pide las paredes, puertas y relieves de frente, y los inclina para las dos caras que se ven (`_left` y `_right`): así los tramos y la esquina
empalman solos; con `--pisos` hace los pisos, la tapa de los muros y las huellas de botas. `ruina_detalles.py` saca de los dibujos que ya están los signos tallados, las rajaduras, los arrastres y lo chiquito. `ruina.py` deja al ras los pozos y las losas, y saca del mismo dibujo lo que tiene dos estados, como la palanca. El diseño del Enraizado
está en `tomado.json`.

`raiz_guia.py` hace la raíz que lleva a la raíz madre, sin usar la placa.

`recuerdos.py` hace las láminas de los recuerdos de la planta (`modules/journey/view/memories/`) y el croquis de la mochila, a tinta sobre papel.

`fondo.py` hace un fondo de pelea. La guía dice dónde va el horizonte y los dos lugares donde paran; con `--gastar` esos lugares quedan aclarados
de a poco, sin borde.

## Sonidos

`sonidos.py` genera la música y los efectos de `sonidos.json` con Stable Audio 3 Medium (con `--modelo open-1.0`, el anterior), de a uno y al
final de la cola. Sin `--enviar` solo revisa el pedido. `escuchar.py` los mide y arma una página para elegir: las mediciones encuentran
cortes, silencios y saturación, pero no dicen si suena bien.

## Colores y lados

- `tono.py <ficha>`: lleva cada cuadro de una hoja de caminar o correr a los colores del dibujo quieto. El video los corre a rosado o a verde. Con
  `--patas-traseras`, de espaldas, saca la franja blanca de las patas. Solo cambia colores.
- `accion_al_juego.py --aclarar <desde> <hasta>`: lo mismo en una acción de pelea, para los cuadros en el aire, que salen oscuros.
- `lados.py`: los lados del aldeano que no son espejos. Va siempre después de `hojas_del_juego.py`; si no, la lanza vuelve a cambiar de mano y falla una prueba.
