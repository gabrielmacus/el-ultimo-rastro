# Instrucciones para agentes de IA

El último rastro: RPG isométrico 2D en la jungla, con combate por turnos. Godot 4.7, GDScript. Respondé en
**español**. En el mapa ya tienen sprite el explorador, la gente de las tribus, el jaguar, el puma y el ocelote (`WalkerSprite`), y las cosas
y los lugares (`StillSprite`). En la pelea están dibujados todos (`DrawnFighter`); quien se sume sin dibujo se ve con formas de colores (greyboxing).

La forma de organizar el código sale de otro proyecto, Catalyst; no hace falta tenerlo. Solo eso: sus físicas y su sistema de materiales no se copian.

**Antes de tocar una mecánica, leé [MECANICAS.md](MECANICAS.md):** qué hace cada una, con qué reglas y cómo se amplía. Si tu
cambio modifica una mecánica o suma otra, actualizalo en la misma entrega.

**Antes de proponer algo, leé [DECISIONES.md](DECISIONES.md):** qué ya se decidió, qué se rechazó y qué sigue abierto. Si se decide
algo nuevo, sumalo.

**Si lo que sumás se ve o se oye y no tiene dibujo o sonido, leé [DIBUJOS.md](DIBUJOS.md).**

## Trabajar de a dos

- No se trabaja directo en `main`. Todo lo de Gabriel va en su rama, `gabriel`; lo demás, en una rama por tarea salida de `main` actualizada.
- Antes de empezar en `gabriel`, traerle lo nuevo de `main` (`git merge`).
- Antes de juntar: todas las pruebas pasan y el juego arranca.
- No se reescribe el historial: ni `push --force`, ni `rebase` o `amend` de algo que ya se subió.
- Un conflicto en una escena (`.tscn`) o una ficha se resuelve preguntando, no eligiendo un lado.
- Quién toca qué está en [EMPEZAR.md](EMPEZAR.md).

## Estructura

```
main.tscn, main.gd        arranque: registra los módulos
modules/<módulo>/
  <módulo>_module.gd      crea los datos y los casos de uso
  models/                 estado, repositorios y la clase de cada ficha
  definitions/            fichas (.tres): los datos de cada recurso, planta o cosa del mapa
  use_cases/<caso>/       el handler y sus eventos, juntos
  view/                   nodos, escenas y dibujo
shared/                   EventBus, IsoProjection, GameTime, y en view/ el sprite de quien camina y el tema de la interfaz
tests/                    mismas carpetas que modules/ y shared/
addons/gut/               GUT 9.7.1 (de terceros, no se toca)
```

| Módulo | Se ocupa de |
|---|---|
| `actors` | Quienes se mueven: posición, velocidad, hacia dónde miran, y con qué empieza un explorador |
| `world` | Generar el mapa a partir de una semilla: terreno y qué cosas hay; y por dónde se pasa (`find_way`) |
| `targets` | Lo que se usa con E: elige una sola cosa entre todo lo que está al alcance, la resalta y avisa cuando se usa |
| `gathering` | Recursos, de dónde se sacan y el inventario |
| `energy` | La energía de cada explorador: se gasta al juntar y se recupera durmiendo o comiendo |
| `day` | El reloj: corre solo al caminar y cada trabajo lo empuja lo que dice su ficha |
| `camp` | El campamento, uno solo, que queda donde se arma; la fogata dura una noche: fabricar, descansar, y dormir desde el atardecer |
| `cards` | El mazo de cada explorador, cómo se fabrican las cartas y cómo se gastan |
| `health` | La vida de exploradores y animales |
| `hazards` | Los peligros del entorno, que valen igual para cualquiera: pozos tapados, piedras que ruedan y piso flojo. Avisa a quién le tocó y cada módulo aplica lo suyo |
| `ruins` | Las ruinas que se recorren por dentro: las salas, lo que se puede sacar y cómo despiertan |
| `animals` | Todos los que andan por el mapa, animales y gente, con las mismas reglas: cada uno mira a quién tiene cerca y reacciona según lo que le provoca (`Feeling`, que sale de su carácter, su bando y sus enemigos). También sus peleas entre ellos (`Clash`) |
| `encounters` | La pelea, contra uno o varios (`FoeData`), que si son de distinto bando también se pegan entre ellos, y a veces con un compañero al lado (`ally`): turnos, mano de cartas, y ganar, huir o perder. Se ve en su propia escena, `battle.tscn` |
| `infection` | La infección del explorador: la planta le habla, escucharla en una pelea da una carta y cuesta vida máxima, y la flor de luna la hace retroceder |
| `lore` | Lo que las tribus le enseñan al explorador, que no se pierde: leer rastros y trampas, conocer las plantas |
| `places` | Los lugares del mapa donde se elige qué hacer. Lo que pasa lo aplica cada módulo al escuchar `OptionChosenEvent` |
| `clues` | Las pistas sobre el origen de la plaga: cuál se encuentra en cada lugar, qué preguntas responden y lo que el explorador va entendiendo |
| `language` | El idioma de las tribus: palabras que se aprenden, el cuaderno y los intercambios |
| `tribes` | Las tribus: dos por zona, una con aldea y otra de paso. Cada una recibe al explorador según lo que piensa de él (`OpinionData`): la primera impresión sale de su vínculo con la planta (`Bond`) y de si él lleva raíces, y después suma o resta lo que él hace (`Deed`). Cómo camina y pelea su gente está en `animals` |
| `journey` | La dificultad, y el viaje de zona en zona: las raíces del piso, que son señales de la planta, la raíz madre y los recuerdos de la planta. Un mapa nuevo limpia lo del anterior: cada módulo escucha `MapGeneratedEvent` |
| `stories` | Las historias (misiones secundarias): personas con nombre que siguen de una zona a otra. Cada encuentro es un lugar de `places`, y lo que se elige decide el paso siguiente |
| `backpack` | La mochila: qué se lleva, para qué sirve y usarlo |
| `audio` | Música, ambiente y efectos. Solo escucha: los demás módulos no saben que hay sonido. No tiene reglas, así que no se registra |

Probar el juego: F5 en Godot. WASD o flechas para caminar (con Shift, despacio y sin ruido), E (mantener) para juntar, C (mantener) para acampar, I para la mochila, N para otro mapa.
Para repetir un mapa, poné su número en `Map Seed` del nodo `Main`.
Para ver la noche enseguida, bajá `Real Minutes Per Day` del nodo `Daylight`.
Correr las pruebas: `godot --headless --fixed-fps 60 --path . -s addons/gut/gut_cmdln.gd`. Si se agregó una clase nueva, antes
`godot --headless --path . --import`.

## Reglas

1. **Ir por partes.** Hacé solo lo pedido; lo demás se propone y se espera aprobación.
2. **Nada de git sin permiso:** ni `commit` ni comandos destructivos (`checkout --`, `restore`, `reset`).
3. **Siempre `class_name` y nombre corto.** Las rutas `res://` quedan para escenas y recursos.
4. **Una clase por archivo**, con su nombre en snake_case.
5. **Las dependencias entran por `_init`.** Un handler no busca nada por su cuenta.
6. **El handler es el caso de uso** y su método es `handle`. Ningún handler usa otro: se encadenan por eventos
   (`EventBus`). Los que escuchan eventos se suscriben en el `register()` de su módulo.
7. **Las reglas miran datos y estados, nunca nombres.** "Si tiene vida", no "si es jaguar".
8. **Estado o evento:** lo que dura (la posición) es estado en un repositorio; lo que pasa una vez (empezó a
   caminar) es evento. Nunca un evento por cuadro.
9. **Ningún dato nuevo sin una mecánica que lo use.**
10. **Lo mínimo que funciona**, sin abstracciones que nadie pidió. Tests primero.
11. **APIs de Godot verificadas** contra la versión 4.7 antes de entregar.
12. Comentarios breves en castellano; nombres de código en inglés.
13. **Todo con tipos.** Godot marca error si falta alguno (`untyped_declaration`).
14. **La pantalla no decide.** Solo `view/` usa nodos, escenas o input (lo controla `tests/architecture/`).
    Cambiar una forma por un sprite solo toca `view/`.
15. **Las reglas miden en metros.** Solo `IsoProjection` conoce los píxeles. Un tile es un metro cuadrado.
16. **Un módulo no toca el estado de otro.** Escucha sus eventos o usa una consulta pública de su módulo.
    Lo que se paga se descuenta así: quien cobra avisa el costo en su evento y `gathering` lo resta.
17. **Cada mecánica trae su prueba** y una forma de verla en el juego.
18. **Acción y consecuencia.** Antes de entregar una mecánica, preguntate quién más está ahí: quién lo ve, a quién le
    importa y qué haría. Lo obvio va incluido, no se espera a que lo pidan (los de una tribu se ayudan, el que cazó come).
    Siempre con una regla general, no con un caso puntual. Lo grande se propone.

## Qué crear y dónde

| Querés agregar... | Creás... | Dónde |
|---|---|---|
| guardar un botón del celular donde no sirve | `TouchControls.offer(acción, false)`, y `true` al volver | la `view/` del módulo que lo sabe |
| algo que el jugador puede hacer | un handler y sus eventos | `modules/<módulo>/use_cases/<caso>/` |
| una reacción a algo que pasó | un handler suscripto al evento | el módulo que reacciona |
| algo que se usa con E | ofrecerlo en `TargetsModule.add_offer`, escuchar `TargetUsedEvent`, y en la vista `TargetView.describe` (el cartel) y `TargetView.show_as` (qué dibujo se resalta) | el módulo que lo ofrece |
| un recurso | una ficha `ResourceType`, con su descripción y su dibujo (`Picture`), y sumarla a las listas de `inventory.tscn` y `backpack.tscn` | `modules/gathering/definitions/resources/` |
| algo de donde sacarlo (y cuánta energía y tiempo cuesta) | una ficha `ResourceSourceType`, con su `Gesture` (el movimiento) y `Held` (lo que tiene en la mano) | `modules/gathering/definitions/sources/` |
| cómo se ve un trabajo en el mapa | dos hojas, hacia abajo y hacia arriba, con `accion_al_juego.py --en-mano`; en un `WorkDrawing` sumado a `Works` de `player.tscn` con el nombre de su `Gesture`. Los gestos cortos se arman con poses fijas (`armar_poses.py`). Falla una prueba si muestra otra herramienta | `modules/actors/view/work/` |
| una carta (arma, cura, lo que sea) | una ficha `CardType`, con su dibujo (`Picture`), su `Animation` (el movimiento) y `Held` (lo que tiene en la mano). Si el explorador tiene un dibujo de ese movimiento con ese objeto, como `shoot_blowgun` en `Clips` de `explorer_drawn.tscn`, se ve ese. Si lanza o atrapa, el dibujo de lo que llega va en `Thrown` de esa escena, con el nombre de `Held` | `modules/cards/definitions/cards/` |
| otro animal | una ficha `AnimalType` con su carácter (`Temper`: persigue, se defiende o escapa, y vale contra cualquiera), su bando (`Side`), sus enemigos (`Enemies`) y sus jugadas (`AnimalMove`), su escena, y sumarlos a `Animals` en `animals.tscn`; y su escena de pelea, sumada a `Fighters` en `encounters.tscn` | `modules/animals/` y `modules/encounters/view/` |
| algo nuevo que una carta puede hacer | un dato en `CardType`, aplicarlo en `PlayCardHandler` y escribirlo en `CardText` | `modules/cards/` y `modules/encounters/` |
| un estado (envenenado, débil...) | una ficha `StatusType`, y sumarla a `Statuses` de una carta o a `On Itself` / `On Explorer` de la jugada de un animal. El texto se escribe solo (`StatusText`) | `modules/cards/definitions/statuses/` |
| las cartas que se ganan al vencer a un animal | `Rewards` en su ficha | `modules/animals/definitions/` |
| contra qué rinde más una carta | `Counters` en su ficha, que nombra un gesto (`Gesture`) y no un animal, y `Hint`, la pista que se lee hasta descubrirlo (corta, sin decir la regla); el texto de la regla se escribe solo (`CardText`) | `modules/cards/definitions/cards/` |
| un gesto nuevo | sumarlo a `Gesture` y a `CardText.WHEN`, y ponerlo en `Gesture` de la jugada del animal | `modules/cards/` y la ficha del animal |
| cómo se ve jugar una carta o un ataque | una animación en el nodo `Animations` de `explorer_fighter.tscn` o del animal, con una marca `hit` cuando llega el golpe; la ficha la nombra en `Animation` | `modules/encounters/view/` |
| el dibujo de alguien en la pelea | cada acción se filma con `comfy/herramientas/filmar_accion.py` y pasa al juego con `accion_al_juego.py`, que la limpia, mide los pies y escribe su ficha (`ActionSheet`: qué hace el cuerpo en cada cuadro). Su escena es un `DrawnFighter`, como `jaguar_drawn.tscn`: en `Clips`, qué pedazo de qué hoja va con cada animación (la que falta usa `idle`). Si lleva colores propios, `--teñir` deja además su máscara, y los colores van en el material de `Picture`: otra tribu es copiar `tender_drawn.tscn` y cambiar `cloth` y `feathers`. Su ruta se suma a `Drawn Fighters` en `encounters.tscn`, y se carga sola cuando hace falta. Se ve solo si todos los de la pelea tienen dibujo | `modules/encounters/view/` |
| un arma que da varias cartas | `Copies` en su ficha: comparten el desgaste, y se arregla en el campamento con `Repair Cost` | `modules/cards/definitions/cards/` |
| lo que da la planta | `Gift` en `battle.tscn` | `modules/encounters/view/` |
| cómo se fabrica una carta | una ficha `RecipeType`, y sumarla a `Recipes` en `camp.tscn` | `modules/cards/definitions/recipes/` |
| algo con lo que se empieza | sumarlo a `starting_kit.tres` | `modules/actors/definitions/` |
| algo que se cocina en la fogata | `Health When Cooked` en su ficha, y sumarla a `Cooks` en `camp.tres` | `modules/gathering/definitions/resources/` |
| algo que se prepara en la fogata y se guarda | una ficha `BrewType` con lo que lleva y lo que hay que saber (`Lore`), y sumarla a `Brews` en `camp.tres` | `modules/camp/definitions/brews/` |
| algo que enseña una tribu | sumarlo a `Lore`, ponerlo en `Lore` de lo que pasa en un lugar (`PlaceOutcome`) y su texto en `PlaceText`; quien lo usa pregunta `LoreModule.knows` | `modules/lore/` y el módulo que lo usa |
| algo que cambie con la dificultad | un dato en `DifficultyType`; quien lo usa pregunta `JourneyModule.get_difficulty` | `modules/journey/definitions/difficulties/` |
| algo que se usa desde la mochila (comida, remedio) | lo que da, en el grupo `Usarlo desde la mochila` de su ficha. Un efecto nuevo es un dato más, sumado a `CanUseHandler` e `ItemText`, y un módulo que escucha `ItemUsedEvent` | `modules/gathering/definitions/resources/` |
| algo que aparece en el mapa | una ficha `ThingKind`, con su `Contact` (cómo responde a quien la pisa; si falta, falla una prueba), su escena, y sumarlas a `Things` en `map.tscn` | `modules/world/definitions/` y `view/` |
| que esa escena se pueda juntar | un nodo `GatherableView` adentro, con su ficha | la escena |
| otra ruina por dentro | una ficha `RuinType`, sumada a `Types` en `ruins.tscn`, con su puerta (`ThingKind`) en el mapa | `modules/ruins/definitions/` |
| algo que se saca de una ruina | una ficha `TreasureType`, con su `Gesture` y su `Held`, puesta en la ruina, y su dibujo en `Pictures` de `ruins.tscn` | `modules/ruins/definitions/treasures/` |
| algo dibujado adentro de una ruina | la imagen en `modules/ruins/view/pictures/` (con `mipmaps/generate=true` en su `.import`) y `StoneWork`: `stand` si está parado (dónde se apoya sale de su dibujo, no se escribe), `lay` si va en el piso, `hang` si cuelga de una pared (`_left` o `_right` según para dónde mira). Solo se cuelga donde la pared está entera (`is_tall`) | `modules/ruins/view/` |
| un peligro del entorno | una ficha `HazardType`. Si aparece en el mapa, con su motivo (`Motive`) y su señal (`Sign Shown`). Su dibujo, en `HazardsView`. Tiene que avisar antes | `modules/hazards/definitions/` |
| alguien que vive adentro de una ruina | una ficha `AnimalType` con sus dos escenas, como cualquier otro, puesta en `Guardian` o `Sleepers` de la ruina. Si duerme y oye: `Hears`. Si no se rinde: `Never Gives Up`. Si no se lo puede asustar: `Fearless` | `modules/ruins/definitions/dwellers/` |
| que alguien aceche escondido | `Pounces From` en su ficha: a cuántos metros salta | `modules/animals/definitions/` |
| un lugar único del mapa | una ficha `ThingKind` con `Amount`. Si va al costado de los caminos y no en un rincón propio, `Is By The Way` | `modules/world/` |
| que la gente de un lugar recuerde algo | `Remember` en lo que pasa; en otras opciones, `After` o `Unless`, y en el lugar, `Again` con lo que se lee al volver | `modules/places/definitions/` |
| un lugar donde se elige | una ficha `PlaceType` con su `Verb` (el cartel), sus opciones y lo que puede pasar; su dibujo; su escena como `shrine.tscn`; sumarlo a `Pictures` en `places.tscn` y al mapa como lugar único | `modules/places/` |
| cómo crecen las raíces del piso en la tierra de una tribu | una ficha `RootSoil` con su `Bond`, y sumarla a `Soils` en `root_signs.tscn` | `modules/journey/definitions/soils/` |
| una pista | una ficha `ClueType` con su pregunta, y sumarla a `Clues` en lo que pasa (`PlaceOutcome`) en algún lugar. Ver MECANICAS.md | `modules/clues/definitions/clues/` |
| una palabra de las tribus | una ficha `WordType` (símbolo, gesto y qué nombra), y sumarla a `Words` en `notebook.tscn` | `modules/language/definitions/words/` |
| un lugar vigilado | `Is Guarded` en su `PlaceType`, con `Text Alone` para cuando no queda nadie. En sus opciones, `Watch`, `Hour` y `Earned`; lo que enoja a los que vigilan, `Angers` en lo que pasa | `modules/places/definitions/` |
| un intercambio | una ficha `TradeType`, y sumarla a `Trades` del lugar | `modules/language/definitions/trades/` |
| algo que una tribu recuerda | un `Deed` con lo que vale, avisarlo en `RememberDeedHandler` y escribirlo en `OpinionText`. Si es una opción de un lugar, alcanza con `Trust` en lo que pasa (`PlaceOutcome`). Solo cuenta lo que alguno de ellos vio | `modules/tribes/` |
| otra tribu | una ficha `TribeType` con su vínculo con la planta (`Bond`), quién pelea (`AnimalType`, con su escena sumada a `Fighters`) su encuentro y su aldea (`PlaceType`, sumados a `Pictures`; la aldea, además, con su escena en `Villages` de `tribes.tscn`, como `nairuma.tscn`), y sumarla a `Tribes` en `tribes.tscn` y en `tribes_page.tscn` | `modules/tribes/definitions/` |
| una historia (misión secundaria) | una ficha `StoryType` con sus pasos, y sumarla a `Stories` en `stories.tscn`. Ver MECANICAS.md | `modules/stories/definitions/` |
| alguien con nombre | una ficha `PersonType` con su tribu | `modules/stories/definitions/people/` |
| un recuerdo de la planta | una ficha `MemoryType`, y sumarla a `Memories` en `journey.tscn` | `modules/journey/definitions/memories/` |
| un lugar que lleve a otra zona | `Opens Way` en lo que puede pasar (`PlaceOutcome`) | la ficha del lugar |
| lo que dice la planta | las listas de `PlantVoice` | `modules/infection/view/` |
| que algo del mapa no se atraviese | su base en `comfy/herramientas/bases.json`, dibujada sobre la imagen, y correr `bases.py <lamina.png>`: escribe `Bases` en la ficha y deja una lámina para mirarla. Sin `Bases`, se pasa por encima | `modules/world/definitions/` |
| que alguien duerma y se levante | en su escena, `SleeperSprite` en lugar de `WalkerSprite`, con su ficha `RestSheet`: las poses dormido (una o varias), inquieto, levantándose y aturdido. Ver `taken.tscn`. Se arma con `comfy/herramientas/descanso.py` | `view/` de su módulo |
| que alguien corra | otra hoja y su ficha `WalkSheet`, puesta en `Faster` de la de caminar: cambia sola desde `Faster From` metros por segundo | `view/` de su módulo |
| el sprite de alguien que camina | una hoja (quieto y 10 pasos por fila; 8 direcciones, o una que se espeja; si lleva algo en una mano, `Carries On One Side` y ninguna espejada: falla una prueba), su ficha `WalkSheet` con el largo de paso medido (`comfy/herramientas/zancada.py <ficha>`: así no patina), el control de que mida lo mismo en todas las direcciones (`comfy/herramientas/tamano.py`; sin él falla una prueba) y un nodo `WalkerSprite` llamado `Shape` en su escena, como `jaguar.tscn`. Otra tribu no necesita dibujo: se tiñe con `Cloth` y `Feathers` de su ficha | `view/` de su módulo |
| un cartel, botón o texto en pantalla | nada propio: el estilo sale del tema, nombrándolo en `Theme Type Variation` (`MainButton`, `Title`, `Hint`, `Learned`, `Sign`...). Desde código, `Ink.write(texto, estilo)`. Los colores, tamaños y papeles se cambian en `comfy/herramientas/papel.py`, que escribe todo el tema. Falla una prueba si una pantalla trae letra o cajas propias | `shared/view/theme/` |
| un símbolo arriba de alguien en el mapa | un nodo `MapSign` y `tell(cuál)`. Uno nuevo es otro dibujo en `SIMBOLOS` de `papel.py` y su nombre en `MapSign.Kind`, en el mismo orden | `shared/view/` |
| el dibujo de algo quieto (una planta, un lugar) | un nodo `StillSprite` llamado `Shape` en su escena, con una o varias imágenes en `Pictures`. La sombra sale sola de su silueta (`ShadowLayer`), según la hora: no la pintes en el dibujo. También se oscurece solo el piso donde se apoya (`grounded.gdshader`). Se dibuja con `comfy/herramientas/objetos.py` | `view/` de su módulo |
| algo que se hace con una tecla | el mismo gesto con el dedo: un botón en `TouchControls`, que manda la misma acción | `shared/view/` |
| mucho dibujo quieto repartido por el mapa | ponerlo en un `Patches` con `at(lugar)`: solo se dibuja lo cercano | `view/` de su módulo |
| lo que anuncia un lugar desde lejos | `Heralds` en su `ThingKind` | `modules/world/definitions/` |
| que un árbol no esconda a alguien | `SeeThrough.keep_seen(nodo, true)`, y `false` cuando deja de importar | `view/` de su módulo |
| algo a lo que se sube caminando (una plataforma) | en `comfy/herramientas/bases.json`, su `raised`: borde, alto y accesos (escalera o rampa: pie, arriba y ancho de 1,3 m o más), y correr `bases.py`, que lo escribe en `Raised` de su `ThingKind`. El borde frena solo, menos en los accesos. En su escena, el piso va en un `StillSprite` con `Z Index` -3 y lo que está parado encima, aparte, como `moon_ruin.tscn` | `modules/world/definitions/` y `view/` |
| una planta de adorno, blanda: no se junta ni frena | una ficha `WildPlant`, con `Contact` en `SOFT` (se aparta y tapa los pies) o `FLAT` (queda debajo de los pies), y en `Bend` cuánto se inclina, sumada a `Plants` del nodo `Undergrowth` de `map.tscn` | `modules/world/view/undergrowth/` |
| algo que pase con cada pisada (un sonido, polvo) | escuchar la señal `stepped` de `WalkerSprite`; qué piso hay ahí lo dice `SteppedFloor.kind_at` (`FloorKind`); en qué pasos pisa está en `Footfalls` de su ficha (`comfy/herramientas/pisadas.py <ficha>`) | `view/` |
| el sprite de otra cosa | un nodo que reemplaza a su `...Shape` y escucha los mismos eventos | `view/` de su módulo |
| un sonido, u otra versión de uno | el archivo en `Files` de su ficha `SoundType`: con varios suena uno al azar. Sin archivos queda mudo | `modules/audio/definitions/sounds/` |
| qué suena en un momento | su lugar en la ficha general, `sounds.tres` (`SoundSet`): las cartas van por su `Animation` (o `animación_objeto`, como `scare_mask`), con qué pega cada uno en `Weapons`, y juntar por su `ResourceSourceType` | `modules/audio/definitions/` |
| un efecto (un golpe, un arma, una piedra) | una receta en `comfy/herramientas/capas.py`, y en su ficha `Hits At`: a los cuántos segundos cae el golpe. Falla una prueba si no coincide con el dibujo | `modules/audio/definitions/sounds/` |
| la voz de un animal o de una tribu | una ficha `SoundType`, sumada a `Voices` (ataca), `Groans` (recibe un golpe), `Greetings` (saluda), `Alarms` (ve al explorador y no confía), `Warnings` (duda y se le arrima) o `Charges` (lo persigue) de `sounds.tres` junto a su `AnimalType`. Sin voz propia queda en silencio | `modules/audio/definitions/` |
| un momento nuevo que suene | un dato en `SoundSet`, y que `AudioView` escuche su evento. En la pelea no se usa el `EventBus`, que avisa antes de que se vea: se usa `shown` de `BattleView` | `modules/audio/` |
| algo que se dibuja en todo el mapa | que comparta imagen y material, y que lo quieto se pinte una vez. Ver "Que ande rápido" en MECANICAS.md | `view/` de su módulo |
| otra parte del juego | un módulo, registrado en `main.gd` | `modules/` |
