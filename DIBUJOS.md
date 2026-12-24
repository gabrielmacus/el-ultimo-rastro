# Dibujos y sonidos

Cuándo pedirlos, cómo seguir mientras no están y qué mandar en el pedido. Cómo se hacen está en
[comfy/herramientas/LEEME.md](comfy/herramientas/LEEME.md).

## Cuándo hace falta

**Sí:** un personaje, un animal, un objeto o un lugar del mapa, algo nuevo que hace el explorador, una carta, un recurso, un estado, un
símbolo o una pantalla.
**No:** si solo cambian números, textos o reglas, o si sirve un dibujo que ya está. Otra tribu, por ejemplo, se tiñe: no se dibuja.

## No esperes al dibujo

Se construye con un provisorio y el definitivo entra después, sin tocar las reglas:

| Qué | Provisorio | Definitivo |
|---|---|---|
| Animal en el mapa | copiar `modules/animals/view/feline.tscn`, con sus colores | un `WalkerSprite` llamado `Shape` en su escena |
| Animal o persona en la pelea | su escena en `Fighters` de `encounters.tscn`, como `puma_fighter.tscn` | sumar la ruta de la dibujada a `Drawn Fighters` |
| Cosa del mapa | una escena con un `Shape` de formas simples (`rock_shape.gd`) | un `StillSprite` llamado `Shape` |
| Lugar | nada: usa `Usual Picture` de `places.tscn` | su dibujo en `Pictures` |
| Carta | en `Animation` de su ficha, el movimiento que más se le parezca | su movimiento en `Clips` de `explorer_drawn.tscn`; si es el de otra carta con otro objeto, `movimiento_objeto`, como `shoot_mud` |
| Trabajo en el mapa | el `Gesture` de otro que se le parezca, con lo mismo en la mano | un `WorkDrawing` en `Works` de `player.tscn` |
| Recurso o carta | un `Picture` de otra que se le parezca | su dibujo en `Picture`, de 144 × 144 y fondo transparente |
| Estado | `Color` de su ficha | todavía no llevan dibujo |
| Sonido | una ficha `SoundType` sin archivos: queda mudo | sus archivos en `Files` |

**Lo que avisa solo.** Fallan las pruebas si un trabajo del mapa no tiene su movimiento, si una carta o un recurso no tiene dibujo, si una cosa del mapa no tiene `Contact`, si una hoja de caminar no mide lo mismo en todas las
direcciones o no tiene sombra con cuerpo, y si una acción no tiene una fase por cuadro.
También falla si una vista pinta con formas de Godot algo que no está declarado: ni en la tabla de **Pendientes** ni entre lo que se pinta a
propósito (`tests/architecture/test_drawn_with_shapes.gd`). Probar una mecánica con formas simples está bien: alcanza con sumar su renglón a esa tabla.
La lista de todo lo que sigue con provisorio sale al correr las pruebas, sin hacerlas fallar. Para verla sola:
`godot --headless --path . -s addons/gut/gut_cmdln.gd -gconfig= -gtest=res://tests/architecture/test_pending_drawings.gd -gexit`

## Qué mandar en el pedido

1. Nombre, y para qué sirve en el juego.
2. Dónde se ve: mapa, pelea, lugar o pantalla.
3. Tamaño real, en metros.
4. Qué movimientos hace. En la pelea, uno por jugada, más quieto, golpe recibido y caída.
5. Cómo responde a quien la pisa: frena, se sube, se aparta o queda debajo.
6. Qué lleva en la mano.
7. En qué se distingue de lo que ya hay.
8. La rama y la ruta de su ficha.

**A quién:** los dibujos, al hilo del proyecto "Generar sprites con ComfyUI"; los sonidos, al de audio. Si no tenés acceso a los hilos, dejalo en
**Pendientes**, abajo.

## Estilo ya decidido

- Pixel art, a 256 píxeles por cuadro. Se camina en 8 direcciones.
- El pie que apoya no se mueve.
- Nadie se traslada hacia donde no camina su dibujo.
- Mide lo mismo en todas las direcciones.
- Nada flota ni parece una calcomanía: todo apoya, tiene sombra y responde a quien lo pisa. La sombra sale sola: no se pinta.
- El objeto en la mano es el de la carta o el trabajo.
- Pantallas: "Cuaderno de explorador", papel gastado y tinta. Sale todo de un tema, `shared/view/theme`.
- Los símbolos se distinguen por la forma, no solo por el color.

## Cuánto tarda la placa

Medido en una RTX 3090, sin contar los intentos que salen mal:

| Qué | Tiempo |
|---|---|
| Alguien que camina en 8 direcciones | unos 25 min |
| Una acción de pelea, de 1,5 a 3 s | unos 3 min, más 2 si lleva otro objeto en la mano |
| Pelea completa de un animal | de 15 a 20 min |
| Volver a teñir una tribu | nada |

## Pendientes

Lo que hoy se ve con formas simples, y está bien que sea así hasta que tenga su dibujo. **Lo provisorio se declara acá**, un renglón por
archivo y con las tres columnas; la prueba lee esta misma tabla. Se borra al entregar el dibujo. Cuando se pida, van además los ocho datos de arriba.

| Archivo | Qué es | Quién lo pidió |
|---|---|---|
| `mark_glyph.gd` | La marca de la infección: crece un brote por paso, de 1 a 5. Quieta, con un latido. Al lado de la vida (74 × 74 píxeles), sobre el antebrazo del explorador (unos 14 de largo) y arriba de quien se la mira | hilo del mapa y la ruina |
| `infection_view.gd` | Gestos prestados del explorador, animados. Despertar en el piso y levantarse: el dibujo parado, acostado; en una dirección. Mirarse el brazo: el de estirar la mano. Doblarse agarrándose el brazo: el de juntar del piso. En dos direcciones, con los pies en el mismo punto que al caminar | hilo del mapa y la ruina |
| `edge_roots.gd` | Las raíces que entran desde los bordes de la pantalla con la infección avanzada. Tres imágenes, una por paso (3, 4 y 5), transparentes en el medio, que se estiren a cualquier pantalla. Se achican y agrandan un instante con el espasmo. El espasmo usa el gesto prestado de doblarse | hilo del mapa y la ruina |
| `mural_shape.tscn` | La pared tallada, de cerca: la planta dormida con máscaras encima, y al lado sin algunas y con las hojas caídas. Quieta, de frente. Hoy se ve un relieve de la ruina, chico | hilo del mapa y la ruina |
| `rooted_body_shape.tscn` | Tres enraizados del camino, quietos, apoyados en el pasto: distintos entre sí (uno sentado contra un tronco, uno caído, uno con la mano hacia la puerta de la ruina). Hoy usan dos poses del que duerme en la ruina | hilo del mapa y la ruina |
| `root_hole.gd` | El túnel del fondo de la ruina: un hueco en el piso entre raíces, por donde se pasa a otra zona. Quieto, visto desde arriba en isométrico, de unos 1,5 m de ancho (90 × 50 píxeles), con el borde hundido en el piso de piedra. También falta tapado por el derrumbe, y de cerca: hoy se ve el mismo hueco | hilo del mapa y la ruina |
| `remedy_stand.gd` | El remedio de los Odrakai en su aldea: un cuenco con la hierba, que brilla apenas. Quieto, uno solo, de unos 34 × 40 píxeles, apoyado en el piso al lado del fuego. También falta el dibujo del remedio en la mochila (`remedy.tres`), que usa el de la hierba | hilo del mapa y la ruina |
| `tribesman_sprite.gd` | La ropa propia de cada una de las tres tribus: hoy es el mismo dibujo teñido. Caminar y correr, en las mismas direcciones y medidas que `tribesman.png`. Y quedarse mirando la marca, señalándola | hilo del mapa y la ruina |
| `pit_view.gd` | El pasadizo tapado para siempre cuando se derrumba la ruina: hojas y cinco piedras prestadas del mapa. Quieto, un dibujo solo. 88 × 44 píxeles del juego (1,7 m de ancho). Queda debajo de los pies | hilo del mapa y la ruina |
| `walker_sprite.gd` | Estar en un pozo: se usa el dibujo de caminar, hundido y recortado por el hueco. Vale para el explorador, la gente y los animales. Faltan: caer, golpearse, levantarse dolorido, forcejear y trepar, animados en 4 direcciones; y tendido, quieto, en una. Hoy el golpe es el mismo dibujo acostado y teñido de rojo. El hueco mide 75 × 38 píxeles del juego. Pisa el fondo, no el borde | hilo del mapa y la ruina |
| `hut_1.png` y `hut_2.png` (`modules/tribes/view/villages`) | La aldea de cada tribu: hoy son las dos chozas de siempre, recortadas, con cosas prestadas alrededor. Nairuma: abierta, un fuego grande y piedras con signos. Varkai: chozas tapadas de hojas, redes, cenizas; se tiene que ver recién de cerca. Odrakai: hileras de plantas, cuencos y raíces, sin fuego. Quietas, una por tribu, y las mismas de cerca | hilo del mapa y la ruina |
| `villager_shape.gd` | La gente de las tribus vista de cerca, al hablar: una figura por tribu, de cuerpo entero, quieta, del alto del explorador. Los nairuma, sentados al fuego; los varkai, a medio salir de las hojas | hilo del mapa y la ruina |
| `worn_tool_view.gd` | El explorador en el mapa levantando un arma y mirándole la hoja: hoy es el gesto de estirar la mano con el dibujo de la carta encima. Animado, 1 a 2 segundos, en una dirección. Y el machete sin filo, en la carta y en la mano: hoy es un efecto que oscurece y mella el metal | hilo del mapa y la ruina |
| `body_roots.gd` | Las raíces que se le suben al explorador cuando la marca le gana, y las que le buscan los pies antes de la última caída. Falta además su pose quedando enraizado: hoy se funde con la imagen de los cuerpos del camino | hilo del mapa y la ruina |
| `twigs.gd` | El rastro que muestran los varkai: ramitas quebradas en el piso, que llevan a la ruina o rodean un pozo | hilo del mapa y la ruina |
