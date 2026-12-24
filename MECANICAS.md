# Mecánicas

Qué hace hoy cada mecánica de *El último rastro*, con qué reglas y cómo se amplía. Está escrito para que lo lea una IA que
va a programar acá. Las reglas de código están en [AGENTS.md](AGENTS.md).

**Cómo usar este archivo**

- Los números son los de hoy y se van a ajustar. **El que vale es el del código o la ficha**, que se nombra en cada sección.
- Casi todo lo nuevo es **contenido**: una ficha `.tres`, sin tocar código. Cada sección dice cuál.
- Si cambiás una regla o sumás una mecánica, actualizá este archivo en la misma entrega.
- Los textos, los animales, las cartas y las historias actuales son ejemplos para probar las mecánicas.

## 1. De qué se trata

Un explorador infectado por una planta busca su cura y descubre que la plaga puede llegar a toda la humanidad. La planta y todo lo infectado son un mismo
ser. En la selva viven tribus que eran un solo pueblo y se dividieron por ella: los Odrakai la mantienen dormida, los Nairuma la combaten y los Varkai
se apartan.

**La vuelta del juego:** llegar a una zona → elegir en el mapa qué juntar, a quién acercarse y qué evitar → resolver los
encuentros con cartas u opciones → preparar cartas en el campamento → leer las señales de la planta hasta dar con la raíz madre → zona nueva.

### Decisiones de diseño que no se cambian sin preguntar

1. **Es un juego de cartas y de rol, no de supervivencia.** El mapa es para elegir; lo importante se juega en los encuentros.
2. **Las peleas son por turnos** y en su propia escena. No en tiempo real, ni en un recuadro.
3. **Es para gente que no juega mucho.** Todo se tiene que entender mirando, sin tutorial.
4. **El juego nunca recomienda qué carta usar.** Cuándo rinde más se descubre probando; desde ahí la regla queda escrita en la carta.
5. **Las reglas son agnósticas.** Miran datos ("si es de otro bando", "si va a golpear"), nunca nombres ("si es un jaguar").
   Animales y personas usan las mismas.
6. **Del enemigo se ve el gesto y la vida.** Qué va a hacer se lee en su cuerpo, no en un cartel. Lo único que se avisa es "¡Te puede tumbar!".
7. **La sorpresa es parte de la gracia.** Lo incierto dice "Puede salir bien o mal". En las historias no se anticipa lo que se gana.
8. **La confianza de las tribus no muestra un número.** Se dice con palabras y se nota en cómo te tratan.
9. **Las consecuencias tienen que tener sentido.** Una tribu solo reacciona a lo que alguno de los suyos vio.
10. **Antes de inventar una mecánica, mirar cómo la resuelven otros juegos.** Cada sección dice cuál se tomó de modelo.

## 2. Mapa y movimiento

*Módulos `world`, `actors`.*

- Mapa isométrico de 84 × 84 m, distinto según una semilla (`Map Seed` en `Main`). Tiene río, sendero, árboles y cosas.
- Se camina con WASD o, en una pantalla táctil, con la palanca (sección 22). Con Shift, o moviendo apenas la palanca, se va despacio (`is_quiet`, al 45 %) y no se hace ruido. Lo que choca se rodea: `WorldModule.find_way` da el próximo punto y `trace_way` el camino entero.
- Cada mapa nuevo publica `MapGeneratedEvent`, y **cada módulo limpia lo suyo** al escucharlo.
- Los lugares únicos son un `ThingKind` con `Amount`.
- **Cada cosa dice en su ficha cómo responde a quien la pisa** (`Contact`): frena (`SOLID`), se sube por sus accesos (`RAISED`), se aparta y tapa los pies (`SOFT`), o
  queda debajo de los pies (`FLAT`). Vale igual para el explorador, los animales y la gente. Lo blando es solo dibujo: no frena ni esconde; se inclina entero, según el `Bend` de su ficha, y más si quien pasa corre. Cuánto en general, y cuánto lo mece el viento: `Strength` y `Wind` del nodo `SoftThings` de `map.tscn`.
- El pasto tapa apenas la suela, y en la tierra quedan huellas que se borran (`SteppedFloor`). Es igual para todos, y solo dibujo.
- **Lo duro no se atraviesa** (árboles, tocones, rocas, troncos caídos, chozas, ruinas, columnas, frutales, carpa, fogata); lo blando sí
  (plantas, hojarasca, raíz guía). Vale igual para el explorador, los animales y la gente. La forma es la base del
  dibujo y está en `Bases` de su ficha.
- **A lo elevado se sube por sus accesos** (`RaisedGround`): una escalera o una rampa. El resto del borde frena, de abajo y de arriba. Ahí todos van a la mitad de
  velocidad (`GetPaceHandler`) y se los dibuja más arriba según cuánto subieron; las distancias no cambian. Hoy solo la plataforma donde se entra a la ruina, con dos rampas.
- **La zona tiene rincones** (`ZoneArea`, y su tipo en `AreaType`): claros, selva cerrada, pasos. Los lugares únicos van en los rincones que los aceptan (`Hosts`), y algunos
  se repiten poco. Lo que haga falta para seguir se marca con `Is Always There`: hay uno en cada zona. Hoy, la flor de luna.
- **Lo que hace falta nunca queda de paso.** El comienzo, la salida y el rincón apartado (`Is Aside`) se eligen juntos (`ShapeZone`), para que pasar por él sea por lo menos el doble de
  largo que ir derecho. En 40 mapas: 17 s derecho y 39 s buscando la flor (medianas, corriendo). Se lo sospecha desde lejos por lo que nombra `Heralds` de su ficha: columnas sueltas al costado del camino que de verdad se camina, cada vez
  más seguidas, con piedras viejas en el piso. Siempre hay una donde ese camino se aparta del que va derecho a la salida, y desde ahí se ve la siguiente (`test_ruin_signs.gd`).
- **Nada duro tapa el paso entre dos rincones** (`ShapeZone.is_in_the_way`): árboles, rocas y columnas sueltas caen al costado.
- Al armar el mapa se saca lo que deje un lugar encerrado, así que siempre se llega a todo. Delante de los lugares queda un claro.
- El explorador va siempre a 4 m/s y se lo ve corriendo. La gente y el jaguar caminan o corren según a cuánto van: es solo el dibujo.
- **Solo se dibuja lo cercano a la cámara** del sotobosque y de las sombras de lo quieto: van en pedazos (`Patches`) que se muestran un poco antes de entrar en la pantalla.
- El sotobosque (`UndergrowthView`) es adorno: no frena, no se junta y deja libre lo que sí. Es más denso al pie de los árboles.
  Sigue más allá del borde del mapa, donde no se camina.
- Lo alto se vuelve medio transparente si tapa al explorador o a quien avisa, persigue o pelea (`SeeThrough`); si son varios, cada uno un poco más. Solo dibujo: choca y se junta igual.
- Las sombras cambian con la hora: largas a la mañana y a la tarde, cortas al mediodía y casi nada de noche. Son solo dibujo. La sombra nace donde pisa y tiene el ancho del cuerpo; una prueba lo mide en todas las hojas.

**Usar algo con E** (módulo `targets`). *Modelo: Stardew Valley y Zelda.* Hay **un solo objetivo a la vez** y se elige en un solo lugar, `ChooseTargetHandler`: el contorno, el cartel y la tecla
leen ese. Gana lo que está más cerca y hacia donde mira el explorador, midiendo desde los pies hasta donde toca el piso, sin importar si es una
planta o una persona. Girar alcanza para elegir otra cosa. No cambia por diferencias chicas, y al apretar E queda fijo hasta soltarla. Lo que ahora no
se puede hacer se resalta apagado y dice por qué. El campamento no entra: va con C.

**Ampliar:** algo nuevo que se use con E se ofrece con `TargetsModule.add_offer` (qué hay al alcance), escucha `TargetUsedEvent`, escribe su cartel con
`TargetView.describe` y dice cuál es su dibujo con `TargetView.show_as`. Falla una prueba si otro archivo lee la tecla. Otra cosa del mapa es una ficha `ThingKind` y su escena, sumadas a `Things` en `map.tscn`.

## 3. Recursos

*Módulo `gathering`.*

- Se mantiene E con algo elegido (sección 2): a 1,4 m, o a 0,8 m del borde si es ancho. Cuesta energía y empuja el reloj, según su `ResourceSourceType`. Soltar cancela y no cuesta nada.
- Hay poco suelto, y a propósito. La madera sale de los troncos caídos: los árboles vivos no se talan.
- Ejemplos: un tronco da 2 de madera por 12 de energía y 1 h 30; una hierba, 1 por 2 de energía y 10 min.
- De noche, juntar cuesta el doble de energía.
- Hay un solo inventario. Cada recurso puede tener un tope (`Max Carried`).

- **Cada trabajo dice en su ficha con qué movimiento se hace y qué se tiene en la mano** (`Gesture` y `Held`), igual que cada carta (`Animation` y `Held`). Los movimientos se
  comparten por familia: talar, picar, cortar, agacharse (`pick_up`), estirar la mano (`reach`) y cargar agua (`fill`). Con cada golpe, lo que se trabaja se sacude. Falla una prueba si un trabajo no tiene su movimiento.
- Ningún gesto dura menos de 0,7 segundos reales, aunque el trabajo sea de pocos minutos: el reloj avanza lo mismo. Lo juntado se ve un instante en la mano y va a la mochila.
- Armar el campamento y prender el fuego se hacen agachado; al hablar se levanta la mano, y al entrar a un lugar se la estira mientras se tapa la pantalla. No demoran nada.

**Ampliar:** `ResourceType` (qué es) y `ResourceSourceType` (de dónde sale y cuánto cuesta).

## 4. Energía y tiempo

*Módulos `energy`, `day`.*

- La energía va de 0 a 100. Se recupera durmiendo, descansando o comiendo (fruta +10, carne +25, agua +5).
- El día empieza a las 6:00 y corre solo mientras se está en el mapa: 14 minutos reales por día (`Real Minutes Per Day` en
  `Daylight`). Se frena en el campamento, la pelea, los lugares y la mochila.
- Además, cada trabajo lo empuja lo que dice su ficha.
- Atardece a las 18:00 y es de noche desde las 20:00: se ve poco y algunos animales ven más lejos.

**Para sumar algo que lleve tiempo:** poné los minutos en su evento y que `day` lo escuche. No adelantes el reloj desde otro módulo.

## 5. Campamento

*Módulo `camp`.*

- C (mantener) lo arma en un lugar despejado. Lleva 1 h 30. Hay uno solo: queda donde se armó y volver a entrar es gratis.
- Fogata: 2 de madera, dura hasta el amanecer. Sin madera se arma igual, sin fuego. El fuego aleja a los animales, no a la gente.
- Dormir se puede desde las 18:00: da 100 de energía con fuego y 50 sin fuego, pero **no da vida**: para eso hacen falta remedios, o cazar y cocinar. Descansar 1 h: 10 o 5 de energía.
- **Cocinar** (`Cooks` en `camp.tres`): con fuego, la carne se come cocinada ahí mismo. Da su energía y además vida (`Health When Cooked`). Cruda, solo energía. No toca la marca: eso es de los remedios.
- **Cura la pierna** (sección 20): descansar o dormir saca la renguera.
- **Preparar** (`Brews` en `camp.tres`): con fuego, y si se aprendió cómo, se hace algo que se guarda. Hoy, el remedio: 2 hierbas curativas y 1 venenosa (sección 11).
- Ahí se fabrican cartas (`RecipeType`) y se arreglan las que tienen `Repair Cost`. Si a algo le queda un cuarto de sus usos o menos (`needs_repair`), arreglarlo es lo primero de la lista.

**Ampliar:** los números en `camp.tres`; las recetas, en `Recipes` de `camp.tscn`.

## 6. Cartas

*Módulo `cards`.*

- **El mazo es el personaje.** Arma, cura y defensa son la misma clase, `CardType`; no importa si se fabricó, se ganó o se regaló.
- Cada carta tiene `Uses` (0 = no se gasta). Al terminarse se pierde, salvo que se pueda arreglar: entonces pega la mitad.
- **Lo que quedó sin filo se ve**: la hoja mellada y con óxido en la carta y en la mano (`worn_blade.gdshaderinc`, que reconoce el metal por su color), y pega con un golpe sordo (`Blunt` en `sounds.tres`).
  Al volver al mapa, el explorador lo levanta y lo mira, una sola vez (`WornToolView`).
- `Copies`: un objeto puede dar varias cartas que comparten el desgaste. El machete da 3, con 12 usos, y se afila con 1 piedra.
- **Contra un gesto:** `Counters` nombra un gesto (golpear, saltar, rodear, rugir). Si el enemigo está por hacerlo, la carta
  hace el doble de daño, suma `Counter Damage` y le saca `Counter Prevents` % al golpe. Con 100, el enemigo pierde la jugada.
- **La regla se descubre jugando** (`LearnRuleHandler`). La carta dice lo que hace siempre y una
  pista (`Hint`), que orienta sin decir la respuesta. La primera vez que se juega en su momento se lee la regla entera, y desde ahí queda escrita en esa carta contra
  cualquier rival. Es de cada explorador, y no se pierde al cambiar de zona ni al caer. El efecto es el mismo se sepa o no.
- El texto se escribe solo desde los datos (`CardText`). **No escribas reglas a mano en una carta.**

**Ampliar:** una ficha `CardType`. Un efecto nuevo es un dato en `CardType`, aplicado en `PlayCardHandler` y escrito en `CardText`.
**Cuidado:** una carta que no aporta en su turno empeora el mazo. Simulá la pelea con y sin ella.

## 7. La pelea

*Módulo `encounters`. Modelos: Slay the Spire, SteamWorld Quest, Midnight Suns; y para varios bandos, Into the Breach.*

**Turno:**

1. Cada enemigo elige una jugada (`AnimalMove`) distinta de la anterior y muestra su gesto con el cuerpo, sin cartel.
2. El explorador tiene 4 cartas en la mano y juega 2, más una por cada enemigo extra. Puede cambiar 1 carta por turno.
3. Lo que no se juega queda en la mano; al empezar el turno solo se repone lo que falta.
4. Los enemigos actúan. Lo que se frena (`Block`) se reparte entre los golpes y dura ese turno.

**Contra varios:** entran hasta 3. Las cartas que lastiman piden contra quién; las de defensa valen contra todos los que van
contra el explorador.

**De distinto bando (pelea de a 3):**

- En cada turno, cada uno elige al azar a quién ataca: el explorador o alguien de otro bando. Se ve debajo de su vida.
- Un estado con `Turns Away` (asustado) manda al enemigo contra otro, si hay. Si no hay, pierde la jugada.
- Si tumban al que alguien iba a atacar, ese pierde la jugada.
- Lo que deja el que cae es del explorador, lo haya tumbado quien lo haya tumbado.

**Con un compañero** (`EncounterData.ally`). *Modelos: invitados de Final Fantasy, Osty de Slay the Spire 2, aliados de Griftlands.*

- Entra solo: el más cercano que confíe en el explorador, a menos de 7 m, si ninguno de los enemigos es de su bando y no les
  escapa (`Company.ally_against`). Uno a la vez. Vale para gente o animales: usa la misma ficha que cuando está en contra.
- Actúa por su cuenta, antes que los enemigos, y se ve su gesto. El explorador no lo maneja.
- Los enemigos eligen al azar entre él y el explorador, y se ve contra quién van. Asustar a uno lo manda contra el compañero.
- Las cartas que cuidan (frenar, curar) preguntan para quién son. Lo que frenan vale solo para ese.
- Si cae (`AllyFellEvent`) muere, y no deja nada. Si el explorador huye o pierde, él sigue peleando en el mapa.
- Su tribu lo recuerda (`Deed`): ganar juntos +1, que caiga y ganar igual +1, huir y dejarlo solo -2. Si ya lo estaban
  atacando cuando entró el explorador, ganar vale +2 (`SAVED`) en lugar de +1.

**Finales** (`EncounterEndedEvent`):

| Final | Qué pasa |
|---|---|
| Ganar | Lo que deja cada uno (`Loot`) y elegir 1 de 3 cartas, o ninguna (`Rewards`) |
| Huir | Te alcanza solo el más fuerte de los que iban contra vos, y pasa 1 h. Si quedan dos bandos, siguen peleando en el mapa, con la vida que les queda, hasta que uno cae |
| Perder | Despertás a la mañana siguiente en el campamento, sin la mitad de los recursos, y la marca avanza un paso. Con la marca al máximo, es la última caída (sección 9) |

**Estados** (`StatusType`): valen igual para los dos lados.

| Estado | Efecto |
|---|---|
| Envenenado | Pierde N de vida por turno, y no se va solo |
| Débil | Pega la mitad |
| Atrapado | No puede pegar |
| Asustado | Una acción menos; un enemigo no ataca, o ataca a otro |
| Al acecho | Su próximo golpe suma N |

Un golpe frenado entero no deja su estado.

**La pantalla** (`battle_view.gd`): las reglas resuelven todo de una vez y publican eventos; la vista los pone en fila y los
anima de a uno. Todo `await` tiene que terminar siempre, o la pelea se traba: no esperes nada entre crear un `Tween` y su `finished`.

**Quien pelea dibujado** (`DrawnFighter`): el pie que apoya no se mueve. El cuerpo avanza solo en los cuadros de aire, o corriendo con
su tranco si el otro está más lejos que un salto creíble; así le llega justo, esté donde esté: en el cuadro del golpe, la garra o la
punta queda encima del cuerpo del otro (`strikes_from`, `reach` y `fronts` de su `ActionSheet`, que los mide `contacto.py`). Una prueba lo mira en todos los pares. El golpe se siente en el cuadro que dice
su ficha, y el sonido de la jugada empieza un poco antes. Es una regla para todos: la ficha dice qué hace el cuerpo, no quién es.
El que queda sin vida cae ahí mismo. A quien lo esperan firme (`Stays`), llega igual aunque le ganen de mano. El que avisa que va a rodear va y vuelve caminando una vez, sin salir de su círculo, y espera agazapado (`Circles` en su
`FighterClip`), o se mece en guardia (`Sways`); quien lo ataca le llega donde esté. Quien no salta se acerca caminando y pega plantado (`Walks Up`), y el que no trae su propia vuelta gira y vuelve a su lugar caminando. Lo que sale del piso a los pies del otro es `Sprouts`. **Nadie se traslada para donde no camina el dibujo**: ni en la pelea ni en el mapa. Ir de costado o para atrás pide una hoja hecha para eso. Si alguno de la pelea no tiene dibujo, se ven todos con las formas provisorias.

**Sumar un peleador dibujado:** en `encounters.tscn`, su escena de formas en `Fighters` y la **ruta** de la dibujada en `Drawn Fighters`. Nada más: qué imágenes usa se lee de esa escena,
y se cargan y se sueltan solas (`DrawnCast`, sección 23). Ninguna otra escena ni ficha del juego tiene que nombrar sus hojas, o quedan cargadas siempre: lo mira una prueba.

Cada carta se juega con su objeto en la mano (`Held`), y lo que se lanza o atrapa se ve llegar hasta el otro (`Thrown`): la red cae encima, las raíces brotan del piso.
**Lo que alcanza a todos** se ve en todos: reculan a la vez, en el cuadro del golpe, menos los que no tienen miedo (`Fearless`).
**Amagar** (`feints` de la `ActionSheet`): en esos cuadros el otro se echa atrás, sea quien sea. Hoy, la antorcha, dos veces. Es solo dibujo.

**Aprendiendo las reglas**, sin saber ninguna al empezar (victorias en la 1.ª, 2.ª y 5.ª pelea; entre paréntesis, sabiendo todo desde el principio): jaguar 52, 64 y 76 % (83 %);
puma 94, 96 y 99 % (100 %); dos cuidadores 75, 90 y 91 % (94 %); jaguar + puma 8, 15 y 22 % (26 %). Quien juega así elige por lo que ve, sin contar números.

**Medido** con el mazo inicial y leyendo las cartas: jaguar 91 % de victorias, jaguar + aldeano 91 %, dos aldeanos 95 %,
jaguar + puma 34 %, tres aldeanos 49 %. Jugando al azar, contra el jaguar, 29 %. Con un cuidador al lado: jaguar 100 %
(al azar 90 %), jaguar + puma 85 %; pero si no se lo cuida, muere en el 43 % de las victorias contra el jaguar y en el 74 %
contra los dos. Sin jugar cartas, el compañero no gana solo. Es difícil a propósito: invita a prepararse.

## 8. Quienes andan por el mapa

*Módulo `animals`. Modelo: Don't Starve.*

Animales y gente de las tribus usan **la misma regla**, `GuideAnimalHandler`. Cada uno mira a quién tiene cerca y actúa según
lo que ese otro le provoca (`Feeling`):

| Lo que provoca | Qué hace | Cuándo |
|---|---|---|
| `ATTACKS` | Persigue | Carácter `HUNTS`, o el otro es de un bando enemigo |
| `GUARDS` | Avisa, y ataca si se acercan a menos de `Space` | Carácter `DEFENDS` |
| `AVOIDS` | Escapa | Carácter `FLEES` |
| `GREETS` | Se acerca a saludar | Gente que confía en el explorador |
| `IGNORES` | Sigue de largo | Mismo bando, o gente que duda del explorador |

- El bando es `Side` y los enemigos son `Enemies`, en la ficha. Los del mismo bando no se pelean.
- Hoy: jaguar persigue; puma, Odrakai y Nairuma se defienden; ocelote y Varkai escapan. Odrakai y Nairuma son enemigos.
- **Pelea entre ellos** (`Clash`): al acercarse a 3 m se plantan frente a frente y pelean 8 s. Gana al azar, con más chance el que tiene más vida en ese momento, y queda con la
  mitad. El otro cae: el cuerpo se ve un rato y deja algo para juntar. A la mañana aparece otro. Pasa solo a menos de 13 m del explorador, y después hay 4 h del juego sin otra.
- **Se ve con los dibujos de la pelea** (`ClashStage`, en `encounters.tscn`): se miden, chocan y se pegan de cerca dos o tres veces, se
  separan de un salto, a veces cambian de lado caminando (`CIRCLES`), y vuelven a chocar. Los tiempos nunca son iguales. Las reglas deciden quién cae casi 3 s antes del
  final (`ClashDecidedEvent`): desde ahí espera agachado, contesta poco, y cae siempre por el último golpe. Vale para cualquier par que esté en `Drawn Fighters`.

- **Acechar** (`Stalk`, ánimo `LURKING`): el que tiene `Pounces From` en su ficha no corre de entrada. Si hay pasto alto cerca se mete, se arrastra de pasto en pasto, quieto de a
  ratos, y salta cuando está a esa distancia; ahí persigue como siempre. Escondido no se lo ve: solo ojos ámbar que parpadean, hojas que se mueven y un ruido. No sale del
  pasto, así que pasar lejos alcanza. Sin pasto cerca, persigue de entrada. Una vez que saltó no se vuelve a esconder. Acecha igual a un explorador que a un animal. Hoy, el jaguar: ve a 9 m
  (12 de noche) y salta a 3.
- **El que escapa mira a todos los que lo asustan**, no solo al más cercano, y no cambia de rumbo por poco: si no, entre dos iba y
  venía sin parar. Si está acorralado, lo alcanzan.
- **Nadie queda trabado** (`Steering.unstick`): si camina 1,5 s sin alejarse ni medio metro, prueba otro rumbo, nunca el mismo, un momento y después
  sigue con lo suyo. Vale para todos y para todo lo que hagan.

**Acción y consecuencia.** Nadie actúa solo: `Company` decide a quién ayuda cada uno y si le conviene pelear.

| Pasa esto | Consecuencia |
|---|---|
| A uno lo están peleando | Los suyos a menos de 9 m van a ayudarlo (`Walks Together`), salvo los que escapan de todos |
| Algo persigue al explorador | El que confía en él y está a menos de 9 m se cruza y lo pelea. Si igual lo alcanza, entra a la pelea de su lado |
| El otro lado suma más de 1,5 veces su aguante | No se le planta. Si ya estaba peleando, abandona y escapa |
| El explorador huye o cae y deja a su compañero (`fights_on`) | Él y los que quedan en pie siguen peleando, y ninguno abandona. El explorador puede volver a entrar. Si ganó, no sigue nadie |
| Cae el que ayudaban | El que ganó sigue contra los demás |
| Uno deja de estar por otra cosa (un pozo, lo venciste vos, cambia el mapa) | La pelea se cierra en el momento: el otro termina su movimiento y sigue con lo suyo. El golpe que venía no cuenta |
| Un animal gana (`Eats Prey`) | Se queda comiendo 45 min del juego y después no busca al explorador por un rato, salvo que lo toque |
| El explorador pelea con uno de una tribu | Entran los suyos que estén a menos de 7 m, hasta 3 en total |
| El explorador levanta lo que dejó uno de una tribu | Si alguno de ellos lo ve, es un robo (`LOOTED`) |

Al sumar algo que pasa en el mapa, recorré la tabla: quién lo ve, a quién le importa y qué hace. No esperes a que te lo pidan.

- **Contacto con el explorador** a menos de 1 m: `ExplorerCaughtEvent`. Entran también los hostiles que ya peleaban o
  perseguían a menos de 7 m, hasta 3. Un amistoso cercano entra del lado del explorador; si lo estaban
  atacando, además se lo cuenta como salvado (`saved`).
- Después de una pelea, los que quedan en pie se alejan y por un rato ignoran al explorador, salvo que los toque.
- El fuego aleja a quien tenga `Fears Fire`.

**Ampliar:** otro animal es una ficha `AnimalType` con sus jugadas y dos escenas (mapa y pelea). Ver la tabla de AGENTS.md.

## 9. La infección

*Módulo `infection`. Modelo: los tratos de Slay the Spire y The Binding of Isaac.*

- **El explorador empieza infectado** (`Infection` en `starting_kit.tres`, 2 hoy) y no sabe qué es la marca que tiene. Va de 1 a 5, y cada paso más allá del que trae le saca 2 de vida máxima.
- **Sube con cada zona nueva, con cada caída y al dejar crecer a la planta. Nunca por el tiempo que pasa.** Un remedio la baja un paso, pero nunca del todo.
- **Con la marca en el máximo, la próxima caída es la última** (`TakeRootHandler`): las raíces lo tapan y queda como los cuerpos del camino. Se nota antes: la marca no deja de latir y,
  apenas se queda quieto, unas raíces le buscan los pies (`BodyRoots`). Qué pasa después lo dice la dificultad (`DifficultyType`), que se elige al empezar y por ahora solo cambia esto:
  - **Normal:** repite la zona en otro mapa, con todo lo aprendido y lo que lleva encima, y la marca un paso más abajo: siempre hay una caída que avisa.
  - **Difícil:** se empieza de cero.
  - Al repetir un mapa con `Map Seed` no se pregunta: es normal.
- El explorador ya está infectado, así que la planta nunca le ofrece infectarse: le pide que la **deje crecer** (`plant_first`, `plant_offer` y `plant_price` en los textos).
- Se ve en la marca de arriba (`MarkView`), que crece un brote por paso.
- **Se siente, sin una palabra** (`InfectionView`): al empezar despierta en el piso y se encuentra la marca en el brazo (5 s; al repetir un mapa con `Map Seed` no sale). Cuando empeora se dobla, late dos
  veces y se oscurece; cuando afloja se mira el brazo y la marca se achica. El juego se frena un momento y cualquier tecla lo saltea. En una pelea no pasa: ahí ya se ve.
- **Desde el paso 3 le va ganando** (`EdgeRoots`, `RunSpasmsHandler`): unas raíces entran desde los bordes de la pantalla, más con cada paso, y cada tanto un espasmo lo dobla y lo frena 0,7 s. Sale cada 60 s de
  caminar en el paso 3, 45 en el 4 y 32 en el 5, un cuarto más o menos. Nunca con alguien que le avisa, lo acecha o lo persigue, ni atrapado, ni adentro de una ruina, ni en una pelea.
- La primera vez que el explorador está por perder (mitad de la vida, o un turno que lo puede tumbar), la planta le habla.
- Desde ahí puede **escucharla** en una pelea: crece una raíz, pierde 2 de vida máxima y recibe la carta Raíces (2 usos).
  Hasta 5 veces. Por ahora no se ven en el cuerpo: esperan su dibujo.
- La **flor de luna** la baja un paso, con la carta que haya dado, y devuelve los 2 de vida.
- Desde el paso 3 se le nota, y cambia la primera impresión de las tribus.

**Los textos de historia** están juntos en `shared/texts/story_text.tres`, para editarlos sin tocar nada más. Desde código, `StoryText.line(clave)`.

## 10. Lugares

*Módulo `places`. Modelo: Curious Expedition.*

- Con E se entra al lugar elegido (sección 2), a 3 m o menos. Se ve una escena con un texto y hasta 3 opciones.
- **`PlaceType`**: texto, opciones, intercambios y, si es alguien con nombre, `Person`.
- **`PlaceOption`**: lo que cuesta (`Resources`, `Energy`, `Minutes`), cómo tiene que tratarte la tribu (`Least`, y `Most`: a un amigo no se le roba), si hay que saber dónde está la
  ruina (`Needs Ruin`) y si anticipa lo que se gana (`Tells Gains`).
  También cuánta confianza ganada pide (`Earned`), si es de día o de noche (`Hour`) y si tiene que haber alguien vigilando o nadie (`Watch`).
- **`PlaceOutcome`**: lo que pasa. Con más de uno, sale uno al azar según `Weight` y la opción dice "Puede salir bien o mal".
  Puede dar recursos, cartas, vida, energía, palabras, confianza (`Trust`), enojo de otras tribus (`Upsets`), el rastro a la ruina (`Shows Ruin`), una emboscada (`Ambush`), enojar a los que vigilan (`Angers`), una pista (`Clues`), el paso a otra zona
  (`Opens Way`) o el paso siguiente de una historia (`Next Step`).
- Se elige **una sola vez**, salvo donde vive gente (`Is Lived In`): ahí se puede volver, y cada opción se hace una vez por lugar. Irse sin elegir no lo gasta. En un lugar se puede salir lastimado, pero nunca caer.
- **La gente se acuerda** (`RemembersHandler`). Lo que pasa puede dejar un recuerdo (`Remember`), que va de zona en zona: abre opciones (`After`), cierra otras (`Unless`), cambia lo que se lee al volver
  (`Again`, vale lo último de la lista) y hace que salgan los que se escondían (`Hides Until`). Poné `Remember` solo si se enteran.
- `places` no aplica nada: publica `OptionChosenEvent` y **cada módulo aplica lo suyo**.

**Ampliar:** una ficha `PlaceType`; lo que se ve detrás va en `Backdrops` de `places.tscn` (sin uno propio, el claro de la selva). Un efecto nuevo es un dato en `PlaceOutcome`, un módulo que lo aplique al escuchar
`OptionChosenEvent`, y su texto en `PlaceText`.
**Límite:** `Ambush` acepta solo animales que estén en `Animals` de `animals.tscn`. Con gente de una tribu, falla.

## 11. Tribus

*Módulo `tribes`.*

| Tribu | Vínculo con la planta (`Bond`) | Sin raíces | Con raíces |
|---|---|---|---|
| Los Odrakai | `TENDS` | Desconfían | Confían |
| Los Nairuma | `BURNS` | Confían | Desconfían |
| Los Varkai | `HIDES` | Dudan | Dudan |


Las fichas conservan el nombre de antes: `tender` son los Odrakai, `burner` los Nairuma y `hidden` los Varkai.

**Cada una sabe algo que hace falta, y pide algo.** Se consigue ayudando, con un cambio que duele, o robando con riesgo:

| Tribu | Qué sabe | Qué pide | El otro camino |
|---|---|---|---|
| Odrakai | Remedios: achican la marca y dan vida. La vida casi no se consigue de otro modo | 2 hierbas venenosas, para dormir una raíz | Pagar con 5 de vida, o robarle dos |
| Nairuma | Los signos: hacen falta para las palancas, los intercambios y los ecos | Que le cuentes dónde está la ruina. Enoja a los Odrakai | Pagar una fruta por un signo, o robar una tablilla |
| Varkai | Rastros y trampas: muestran el camino a la ruina (`RuinTrack`) | Que le cuentes por dónde andan los otros. Enoja a las otras dos | Pagar 2 fibras por el rastro, o robar una red |

- **Cada una tiene su aldea** (`Village` en su ficha y su escena en `Villages` de `tribes.tscn`). El mapa solo guarda el lugar y lo que frena; `TribesView` pone la de la dueña:

| Aldea | Cómo se la ve | Cómo se la trata |
|---|---|---|
| Nairuma | Abierta: fuego grande, humo y piedras con signos | Te llaman ellos. Contar algo al fuego enseña una palabra y abre copiar las piedras; quemar raíces da una antorcha y enoja a los Odrakai |
| Varkai | Chozas tapadas de hojas, redes, cenizas, y ojos que miran hasta que uno se arrima. El papelito se ve recién a 5 m | No hay nadie hasta que se deja algo y uno se aleja. Después se come con ellos (cerbatana y el rastro) o se aprende a atar una red |
| Odrakai | Hileras de plantas, cuencos y raíces. Sin fuego | Nadie habla. Sentarse en silencio da un poco de vida y abre mostrarles la marca (remedio); llevar agua da hierbas; de noche se puede robar |

- **Además de dar, enseñan** (módulo `lore`). Lo aprendido no se pierde, aunque después se enojen, y se nota en el mundo, no en un cartel. Nadie está obligado: sin eso se puede todo, pero cuesta más.

| Quién | Cómo se aprende | Qué cambia |
|---|---|---|
| Varkai (`TRAIL`) | Salir a poner trampas con ellos, en su aldea | Las ramitas que rodean cada pozo se ven desde lejos, y las huellas de todos duran 40 s en lugar de 5, también en el pasto |
| Odrakai (`PLANTS`) | Llevarles agua a las plantas | Cada hierba da 2 en lugar de 1, y se puede preparar el remedio en el campamento |
| Nairuma | Contar algo al fuego, copiar las piedras | Los signos (sección 13) |

- Robar en una aldea cierra puertas: si te ven, la próxima vez, también en otra zona, se lee distinto y la confianza baja 3.
- Las tres andan por cada zona: una dueña, con aldea y 3 personas, y las otras de paso, con 2 cada una. Cada mañana se repone la gente que falta.
- La dueña nunca se repite en la zona siguiente. En la primera es una que sepa achicar la infección (`TribeType.has_cure`): hoy, los Odrakai. El remedio se ve adelante de las chozas
  (`RemedyStand`), y aunque desconfíen hay tres maneras de conseguirlo: ayudarlos, pagar con sangre o robarlo.
- **Le miran la marca** (`NoticeMarkHandler`): la primera vez que uno lo tiene a menos de 6 m se queda quieto 1,8 s y la señala. Los que cuidan a la planta la reconocen siempre; los demás, desde el paso 3.
- **La aldea queda de paso** entre el comienzo y la salida (`Is On The Way` en su rincón). Medido en 40 mapas: 11 s corriendo desde el comienzo (de 7 a 15), y pasar por ahí alarga el viaje 2 s (mediana; 10 s en el peor).
- Los de la aldea no se alejan de ella, y los de la misma tribu caminan juntos.
- A quien no sea hostil se le puede hablar una vez. Cada tribu tiene su encuentro (`Meeting`, un `PlaceType`).

## 12. Confianza

*Módulo `tribes`.*

Opinión = primera impresión (+2, 0 o -2, por las raíces) + confianza (de -5 a +5, por lo que hizo el explorador).

| Opinión | Trato (`Attitude`) | Efecto |
|---|---|---|
| 4 o más | Sos uno de los suyos (`KIN`) | Además, dan sin pedir nada a cambio |
| 2 o 3 | Confían (`FRIENDLY`) | Se acercan a saludar, hablan, intercambian y ayudan en las peleas |
| de -1 a 1 | Dudan (`NEUTRAL`) | Dejan pasar y se les puede hablar |
| -2 | Desconfían (`WARY`) | Dejan pasar, pero no hacen tratos ni curan. Todavía se los puede ayudar |
| -3 o menos | Te quieren lejos (`HOSTILE`) | Avisan, atacan, y no hablan |

| Lo que pasó (`Deed`) | Confianza |
|---|---|
| Intercambiar con ellos | +1 |
| Vencer a quien peleaba con uno de los suyos | +2 |
| Vencer a uno de sus enemigos | +1 |
| Vencer a uno de los suyos | -1 |
| Elegir algo en un lugar | Lo que diga `Trust` (compartir comida +2, robar y que te vean -3) |

- **Solo cuenta lo que vieron.** Vencer a alguien cuenta si hay uno de esa tribu, en pie, a menos de 13 m. Robar sin que nadie se
  despierte no cambia nada. Al escribir una opción, poné `Trust` solo si la tribu se entera, y que el texto lo diga.
- **Uno y los suyos son cosas distintas.** Lo que pasa a solas con uno lo sabe ese, y te trata distinto ya. Los demás se enteran si alguno lo vio, o cuando él lo cuenta: a la mañana siguiente, o al
  pasar de zona. Si ya no está, no cuenta nada (`NewsData`).
- **Los pedidos chocan** (`Upsets`): lo que se cuenta a una tribu enoja a otra cuando se entera, en ese mismo momento.
- La confianza va con el explorador de zona en zona.
- Se ve en un aviso al volver al mapa, con el motivo (`NewsNotice`), y en la pestaña "Tribus" de la mochila.

**Ampliar:** un `Deed` nuevo se avisa en `RememberDeedHandler` y se escribe en `OpinionText`.

## 13. Idioma e intercambios

*Módulo `language`. Modelo: Chants of Sennaar.*

- Todas las tribus hablan el mismo idioma. Hay 10 palabras, una por recurso, con su símbolo y un gesto de pista.
- En "Intercambiar" hay 3 ofertas escritas en símbolos. Se elige una y se muestra lo que uno cree que piden. Acertar enseña
  las palabras; errar gasta paciencia (3).
- Las mejores ofertas piden saber cierta cantidad de palabras (`Words Needed`). Siempre hay una que no pide ninguna.
- También se aprende de los dibujos de la ruina y pidiéndole a alguien que enseñe.
- La pestaña "Cuaderno" traduce sola el texto de la ruina a medida que se aprende.

**Ampliar:** `WordType` para una palabra, `TradeType` para un intercambio.

## 14. Historias (misiones secundarias)

*Módulo `stories`. Modelos: King of Dragon Pass, Reigns.*

Gente con nombre que pide algo, y se acuerda de lo que elegiste zonas después. **No es una lista de encargos:** lo que importa
es la decisión y su consecuencia.

**Cómo funciona:**

- Una historia (`StoryType`) es una lista de pasos (`StoryStep`). Empieza por el primero.
- Cada paso es un encuentro: una persona espera cerca de la raíz madre, en el último cuarto del camino, con su nombre y una pluma.
- La escena del paso es un `PlaceType` común con `Person`. Todo lo de la sección 10 sirve: pedir recursos, dar cartas,
  cambiar la confianza de su tribu, emboscar.
- Cada `PlaceOutcome` dice en `Next Step` a qué paso va. Así se arman las ramas.
- `Zones Later` dice cuántas zonas después aparece ese paso. Con 0, en el mismo mapa, más adelante.
- **Un paso sin `Scene` es un final:** solo queda su nota. Un `Next Step` vacío termina la historia sin nota.
- Si el explorador pasa de largo, la persona lo espera en la zona siguiente, salvo que su paso tenga plazo
  (`Waits Zones`): ahí la historia sigue sola por `If Late`.
- `Note` es lo que el explorador anota al llegar al paso, en primera persona: qué pasó y a quién busca. Es la única guía del
  jugador, así que tiene que decir qué sigue. Se lee en la pestaña "Historias" de la mochila.

**Sumar una historia (sin código):**

1. Si hace falta, una ficha `PersonType` por persona en `modules/stories/definitions/people/`: nombre y tribu.
2. Una ficha `StoryType` en `modules/stories/definitions/`. Usá `yaras_brother.tres` como plantilla: los pasos, sus escenas,
   opciones y resultados van adentro como subrecursos.
3. En cada opción, `Tells Gains` en falso: se ve lo que se entrega, no lo que se gana.
   Para que un paso no espere siempre: `Waits Zones` (cuántas zonas espera desde que aparece) e `If Late` (a qué paso va si se
   vence). Al explorador no se le avisa antes.
4. Sumarla a `Stories` en `stories.tscn`.
5. Correr las pruebas: `test_stories.gd` controla que cada `Next Step` exista, que todos los pasos se alcancen y que tengan
   nota y persona.

**Mapa del ejemplo, "El hermano de Yara":**

```
start (Yara) ── prometer ──> brother (Tupa, 1 zona después)
             ├─ pedir algo ──> brother_paid (la misma escena de Tupa)
             └─ negarse ──> refused (final)
brother ── escucharlo / dejarlo en paz ──> return (Yara, 1 zona después)
        └─ obligarlo ──> forced (Yara, 1 zona después) ──> end_sorry | end_proud
brother, si pasan 2 zonas ──> claim (Yara) ──> end_admitted | otra vez brother | mentir
brother_paid, si pasan 2 zonas ──> claim_paid (Yara) ──> end_admitted | devolver las hierbas: end_returned | mentir
mentir, al azar ──> end_unsaid | end_caught
return ── la verdad ──> end_truth
       ├─ no lo encontré ──> end_unsaid
       └─ decir que murió ──> lie (Yara, 1 zona después) ──> end_lie_told | end_lie
```

**Límites de hoy:** un paso no puede depender de otra historia, de la confianza ni de ganar una pelea.
La ropa sale de la tribu: no hay un dibujo propio por persona.

## 15. El viaje

*Módulo `journey`.*

- **No hay un camino marcado.** Es una sola planta (`SpreadRootsHandler`): de la raíz madre salen raíces largas que llegan a las ruinas y a toda
  la zona, por debajo de la tierra y de la selva, y asoman de a tramos (`RootStretch`). Cada tramo sale de la tierra, se abre en raicitas y se vuelve a meter.
- Cerca de la raíz madre son más gruesas, asoman más seguido y se las ve salir de ella. La savia corre hacia allá. El juego no lo explica: se entiende mirando.
- Cambian según de quién es la tierra (`RootSoil`): con piedras arrimadas donde salen en la de los Odrakai, quemadas y con brotes nuevos en la de los
  Nairuma, finas y pocas en la de los Varkai.
- **El paso lo cuidan los que cuidan a la planta** (`GetGuardsHandler`): dos odrakai al lado de la raíz madre, sea de quien sea la tierra. No se mueven de ahí, y si uno cae, a la mañana hay otro.
  Se pasa de cualquiera de estas maneras; las que no van con la hora no se ven:

| Cómo | Qué pide | Qué cuesta |
|---|---|---|
| Pedir permiso | 2 de confianza ganada por lo que hizo (`Earned`): que se le note la infección no alcanza | Esos 2 de confianza |
| Apoyar una flor de luna | La flor. La misma también saca una raíz del cuerpo (sección 9): hay que elegir | La flor y 1 h |
| A la fuerza, de día | Ganarles a los dos. Después se pasa sin que nadie se oponga | 2 de confianza, y lo que piensen por los caídos |
| En la oscuridad, de noche | Nada, pero 2 de cada 5 veces lo descubren y pelean | 1 de confianza si sale mal |
| El túnel del fondo de la ruina | Llegar hasta la sala de la máscara. Lo tapa el derrumbe | 1 h 30 |

- **Nadie queda trabado:** de día se puede pelear, de noche probar suerte, y la ruina no depende de ninguna tribu. Lo mira `test_the_guarded_way.gd`.
- **De noche los guardias se guían por el oído:** a quien va despacio no lo ven, salvo que casi los toque. Con ellos se habla en la raíz, no de a uno.
- Un lugar vigilado (`Is Guarded` en su ficha) no se gasta hasta que se pasa.
- Al abrirla se ve un recuerdo de la planta, y se pasa a otra zona.
- **No se vuelve atrás.** El explorador conserva lo que lleva, su mazo, sus raíces, la confianza, las palabras y las historias.
  El campamento queda atrás.
- Los recuerdos (`MemoryType`, cada uno con su lámina en `Picture`) salen en orden; después se repite el último. Todavía no hay una última zona.

**Ampliar:** otra tierra es una ficha `RootSoil`, sumada a `Soils` en `root_signs.tscn`.

## 16. Mochila

*Módulo `backpack`.* Se abre con I y frena el juego. Pestañas: Cosas (usar comida, remedios y la flor), Cartas, Cuaderno,
Tribus, Historias y Rastro.

**Ampliar:** otra pestaña es una escena sumada a `Tabs` en `backpack.tscn`; el nombre del nodo es el título.

## 17. Las pistas y el dibujo antiguo

*Módulo `clues`. Modelos: Outer Wilds, Chants of Sennaar, Curious Expedition.*

Es la primera parte del camino a la pirámide. La historia de fondo, que el jugador descubre de a poco y **nunca se cuenta de entrada**:
hace siglos una civilización encerró a la planta debajo de una pirámide, porque no la pudo destruir. Las tribus descienden de
ella. Los Odrakai llevan raíces a propósito, para mantenerla dormida.

- Hay cuatro preguntas (`ClueQuestion`): qué es, dónde está, cómo se entra y qué enferma a la selva. Cada una se responde con 2 pistas (`Needed`), de cualquier origen.
- Un lugar dice en `Clues`, de cada `PlaceOutcome`, qué pistas puede dar. **Aparece una sola:** de las que faltan, la de la pregunta más
  atrasada; si da igual, la primera de la lista. Nunca se repite.
- Las dan el templo derrumbado, las mochilas del campamento abandonado, la gente de las tres tribus, el santuario (al apoyar la mano), el túnel del fondo de la ruina, los enraizados del camino y la pared tallada.
- **Los enraizados del camino** (`rooted_body`, 3 por zona, al costado de los caminos que llevan a la ruina y a la salida: `Is By The Way`). No respiran ni se levantan. Al apoyar la mano se escucha su **eco**, su último
  momento cortado al medio: da una pista y una palabra, y saca 2 de vida. O se revisa lo que llevaban. Se elige una de las dos. Los tres ecos arman una sola escena. En la ruina, el que respira y le brilla algo es el que se levanta.
- **La pared tallada**, al fondo de la ruina (`Mural`), muestra una parte: la planta dormía con máscaras encima, y alguien se las lleva. No dice quién ni para qué.
- **La raíz madre no explica nada:** pasar de zona no da pistas, hay que mirar lo que hay en el camino. Lo que no depende de ninguna tribu alcanza para responder todo (lo controla `test_clues.gd`).
- La planta cuenta su versión, en la que es la víctima. Las demás pistas la contradicen, y el jugador saca la conclusión.
- Van con el explorador de zona en zona, y no se pierden al caer en una pelea.
- Se ven en la pestaña "Rastro" de la mochila: el dibujo antiguo, que se aclara por partes (`Part`); lo que el explorador busca
  (`Goals`, según cuántas preguntas respondió); y sus pistas. Una pregunta sin pistas no se muestra, para no adelantar nada.
- Una pista puede estar escrita con palabras de las tribus entre llaves ("{water}"): se traduce sola a medida que se aprenden.

**Ampliar:** una ficha `ClueType` sumada a `Clues` de algún lugar. Otra pregunta es una ficha `ClueQuestion`, sumada a `Questions` en
`clues_page.tscn`, con un objetivo más en `Goals`.
**Falta:** que responder todo abra el camino a la pirámide.

## 18. Cómo se conectan

Un módulo no llama a otro para cambiarlo: publica un evento y cada uno aplica su parte.

| Evento | Quiénes reaccionan |
|---|---|
| `MapGeneratedEvent` | Todos los que tienen algo en el mapa |
| `ExplorerCaughtEvent` | `encounters` empieza la pelea; `tribes` recuerda a quién se salvó |
| `AllyFellEvent` | `animals` lo saca del mapa; `tribes` lo recuerda si el explorador gana |
| `AnimalFellEvent` | `gathering` suma lo que deja; `animals` lo saca del mapa; `tribes` cambia la confianza |
| `EncounterEndedEvent` | `encounters` ofrece cartas; `animals` los aleja; `gathering`, `day` y `camp` aplican la derrota o la huida |
| `ResourceGatheredEvent` | `energy` y `day` cobran lo suyo; `hazards` suelta la piedra si lo que se sacó tenía una trampa (`Sets Off`) |
| `ActorFellEvent` | `actors` lo deja atrapado mientras cae; `hazards` y `audio` muestran la caída |
| `ExplorerBeatenEvent` | Lo mismo que perder una pelea: `day`, `gathering`, `camp` e `infection` |
| `RootedEvent`, `ZoneRepeatedEvent` | El explorador queda enraizado; si la zona se repite, `infection` lo suelta |
| `LoreLearnedEvent` | `world` muestra las huellas y `hazards` las señas de los pozos |
| `ActorStruckEvent` | `actors` lo deja rengo; `health` le saca vida; `animals` saca del mapa al que no aguantó |
| `RestedEvent`, `SleptEvent`, `WokeUpEvent` | `actors` cura la pierna; al despertar en el campamento, `ruins` saca al explorador de la ruina |
| `DwellerAppearedEvent`, `DwellerStirredEvent` | `animals` suma al que vive en la ruina, lo despierta o lo vuelve a dormir |
| `TargetUsedEvent` | `gathering` empieza a juntar; `places` abre el lugar; `ruins` saca lo que hay o baja una palanca |
| `MechanismUsedEvent` | `language` enseña la palabra, si era la palanca correcta |
| `OptionChosenEvent` | `gathering`, `energy`, `day`, `health`, `cards`, `infection`, `clues`, `language`, `tribes` y `stories` aplican lo suyo |
| `PlaceLeftEvent` | `animals` larga la emboscada; `journey` pasa de zona |
| `ItemUsedEvent` | `gathering`, `energy`, `health` e `infection` aplican lo que da |

El orden de `register()` en `main.gd` importa: un módulo va después de los que consulta, y los eventos llegan en ese orden.

## 19. Sonido

*Módulo `audio`.* Los archivos están en `modules/audio/files`.

- `AudioView` escucha lo que pasa y busca en la ficha general (`SoundSet`, `sounds.tres`) qué suena. No cambia nada del juego.
- Un sonido (`SoundType`) puede tener varios archivos: suena uno al azar, sin repetir el anterior y con el tono apenas cambiado.
- **Música:** una para explorar según la parte del día (`Exploring`; la de noche entra a las 20:00, de a poco) y otra para pelear. Al terminar la pelea se apaga, y al volver al mapa vuelve la de esa hora.
- La música con introducción se repite desde `Loop From`, en su ficha: la introducción suena una sola vez. El segundo lo da `al_juego.py`.
  Si hay varios temas se alternan, sin repetir dos veces seguidas el mismo.
- **Ambiente:** según la parte del día. Si amanece durante una pelea, se oye recién al volver al mapa.
- Música y ambiente pasan de uno a otro de a poco, y cada archivo vuelve a empezar encima de su propio final.
- **En la pelea** las reglas resuelven todo de una vez. Por eso el sonido sale con `BattleView.shown`, que avisa cuando cada cosa se ve y en cuántos segundos llega su golpe (`hits_in`).
- **Lo más fuerte cae en el cuadro del golpe.** Lo dice el dibujo de cada uno (`hit` de su `ActionSheet`), nunca un tiempo fijo. La ficha del sonido dice a los cuántos segundos del archivo está su golpe
  (`Hits At`), y `AudioView.play_toward` lo hace coincidir. Una prueba lo mira en todas las cartas y todos los ataques: a más de 30 milésimas, falla (`test_sound_on_time.gd`).
- **Un golpe son capas:** el aire y el arma (`Card Acts` del explorador, `Weapons` de los demás), el cuerpo que lo recibe (`Hurt`) o lo que lo frena (`Blocked`), y el quejido. Suenan juntas.
  `Card Acts` va por animación y, si depende de lo que tiene en la mano, con su nombre: `scare_mask`. Con cada golpe la música baja un instante (`Duck`, en su canal).
- **Voces:** cada animal ataca con la suya (`Voices` en `sounds.tres`). El que no tiene ataca en silencio: nadie usa la de otro. El Guardián no tiene voz: se oye la piedra que roza. En las peleas del mapa suenan igual, con `attacked` y `landed` de `ClashStage`.
- **Las tribus gritan al atacar, se quejan y saludan sin palabras.** El quejido (`Groans`) suena junto con el golpe, y el
  saludo (`Greetings`) cuando uno que confía en el explorador empieza a arrimarse (`AnimalGreetedEvent`). Vale para cualquiera que esté en esas listas.
- **También dicen palabras sueltas en español**, si no confían en el explorador (`ExplorerNoticedEvent`, que solo avisa: nadie cambia lo que hace). Al verlo (`Alarms`): "¡Forastero!".
  Si dudan de él y se arrima a 2,5 m (`Warnings`): "¡Fuera de acá!" o "¡Atrás!". Cuando empiezan a perseguirlo (`Charges`): "¡A él!", "¡Atrás!" o "¡Viene alguien!".
  De un grupo grita uno solo a la vez, cada grito espera 30 segundos para repetirse, y de lejos se oye más bajo. En la pelea no hablan.
  Por qué saben español (*propuesto por Claude, a confirmar por Rocío, que lleva la historia*): aprendieron unas pocas palabras por el trato con exploradores.
  Entre ellos hablan su idioma, y para intercambiar siguen haciendo falta los símbolos.
- **Al juntar** suena un golpe cada 45 minutos del juego, como mucho: un árbol son dos (`GatheringView.struck`). Si el trabajo está dibujado, suena en el cuadro en que pega.
- **Pasos:** uno por cada pisada del explorador (`WalkerSprite.stepped`), distinto en piso duro (`Hard Step`). A los demás no se los oye caminar.
- **Al empezar una pelea** la música del mapa se corta enseguida y el ambiente se apaga: la de pelea entra de golpe y llega a lo más intenso en 5 segundos.
- **Los peligros** (sección 21) suenan de donde vienen: el piso que tiembla, las hojas del pozo, el golpe, y el pasto donde alguien se escondió. A más de 14 m no se oyen.
- **Adentro de una ruina** (`RuinSound`, con su ficha `ruin_sounds.tres`) no hay música y casi no suena nada: goteras y, cada tanto, un golpe lejano. Así se siente lo fuerte. Las paredes
  raspan mientras avanzan, más rápido con cada palanca equivocada; la piedra se oye rodar más fuerte cuanto más cerca está.
- Hay tres canales, con su volumen en `default_bus_layout.tres`: música, ambiente y efectos. Un limitador en la salida evita que la mezcla sature.

**Ampliar:** ver la tabla de AGENTS.md. Los efectos se arman por capas con `capas.py`, de grabaciones reales (CREDITOS.md). La música, los ambientes y las voces se generan con `sonidos.py`, se miden con `escuchar.py` y los
elegidos pasan al juego con `al_juego.py`, en `comfy/herramientas/`.

## 20. La pantalla

- **Todo se ve como un cuaderno de explorador:** hojas de papel en pixel art, tinta marrón, y en rojo lo que se aprendió o avisa algo. Sale de un solo tema (`shared/view/theme`), con letra Alegreya: versalitas en títulos y botones, inclinada en las pistas.
- **En la pelea** cada uno tiene su vida encima, lo que pasa se escribe arriba a la izquierda y las cartas van abajo: nada las tapa. En el mapa, lo que se puede hacer con E va abajo al medio.
- **Los avisos del mapa salen de a uno** (`NewsNotice`). Lo urgente (`warn`) ocupa el lugar del que se ve y borra los que esperaban: nada viejo tapa ese momento. Lo de las tribus y las historias queda en la mochila.
- **Símbolos del mapa** (`MapSign`), uno por significado, para todos igual:

| Símbolo | Qué dice |
|---|---|
| Papelito con `?` | Un lugar donde se elige algo |
| Papelito con una pluma | Alguien de una historia |
| Papelito con un globo | Te viene a saludar |
| Un ojo, sin papel | Avisa: si te acercás más, ataca |
| Tres arañazos, sin papel | Persigue o pelea |

## 21. Peligros del entorno

*Módulo `hazards`. Modelos: Indiana Jones, Spelunky.*

Cosas del lugar que lastiman. **Todo avisa antes**, y para salvarse alcanza con mirar: nada pide reflejos.
Le pasa lo mismo al explorador, a los animales y a la gente.

| Peligro | Cómo avisa | Qué hace |
|---|---|---|
| Pozo de pinchos | Hojas juntas, con huesos y moscas | Saca 11 de vida (30 a los demás), deja rengo y atrapa: 2,9 s al explorador, 25 s a los otros. Queda abierto, y sigue siendo un pozo |
| Pasadizo a las catacumbas | Hojas que se mueven con el aire que sale de abajo | Saca 2 y el explorador cae, aturdido 0,7 s, en una sala de la ruina. Queda abierto: se puede bajar a propósito. Si la ruina se derrumba, se llena de piedras y ya no es un pozo |
| Piedra que rueda | El piso tiembla y se la oye 1,6 s antes | Saca 7 y deja rengo. No persigue: alcanza con correrse. Solo adentro de las ruinas |
| Paredes que se cierran | Se traban las puertas y tiembla 1,5 s antes | Dejan al explorador con 1 de vida, afuera; al resto lo aplastan. Solo adentro |
| Techo que se cae | Tiembla todo 2,5 s antes y caen piedras detrás | Persigue hacia la salida al que sacó la máscara. Saca 5 cada vez que lo alcanza, y le vuelve a dar ventaja. Solo adentro |
| Piso flojo | Una losa rajada, que tiembla y se raja más con alguien encima | Aguanta 0,6 s sumando las pasadas. Saca 2 y se cae a la sala de abajo. Solo adentro |

- **Al explorador un peligro lo deja con 1 de vida, salvo los pinchos** (`Is Deadly`). Si llega lastimado no los aguanta: queda tendido, se oscurece y es la misma derrota que en una pelea
  (`ExplorerBeatenEvent`), marca incluida. Con la vida completa nunca lo tumban, ni con la marca en el máximo. Un animal también puede caer, y deja lo mismo que si lo vencían.
- **La caída pesa**, igual para todos: 0,32 s cayendo cada vez más rápido (`ActorFellEvent`), golpe seco con tierra, sonido y sacudida, más suave cuanto más lejos, y recién ahí se pierde la vida.
  Queda tendido 0,8 s sin moverse, forcejea, trepa y sale rengo. El animal que sale se va y por un rato no busca a nadie (`LimpAwayHandler`). Con 30 de daño mueren el puma, el ocelote
  y la gente; el jaguar sale con 6. Quien baja a propósito a un pasadizo abierto no se golpea.
- **Un pozo abierto agarra siempre,** a cualquiera que pise el hueco, las veces que sea y lo haya abierto quien lo haya abierto. El que sale trepa por donde vino y queda parado
  afuera del borde. El que muere queda adentro, y lo que deja, en el borde. Los animales y la gente rodean el que ya se ve, salvo que persigan o escapen de alguien a menos de 3 m.
  Mientras está adentro nadie pelea, acecha ni conversa.
- **Los pozos se ven enteros:** nada de lo que está adelante los tapa. Cuánto tapa cada cosa del mapa lo dice `Lo que tapa` de su ficha (`ThingKind`), y alrededor se sacan plantas y raíces.
- **Rengo** va al 60 % de su velocidad hasta descansar, dormir o vendarse en el campamento.
- **No hay una cantidad fija de pozos** (`PlaceHazardsHandler`). Cada uno necesita un motivo para estar ahí (`Motive`): los de pinchos, un paso por donde se
  llega a la aldea; los otros, que abajo haya una sala. Y además lo pide el ritmo (`rhythm.tres`): por lo menos 26 m de calma entre uno y otro, y solo donde se
  caminan más de 34 m sin que pase nada. Siempre se puede pasar al costado.
- Los de la aldea saben dónde están los suyos y no caen, mientras estén tapados. Quien persigue al explorador, sí.

**Medido** en 120 zonas, por los caminos más cortos: algo a la vista cada 4 s; el rato más largo sin nada, unos 11 s en una zona típica y 22 s en la peor. De 0 a 4 pozos de
pinchos, casi siempre 1; pasadizo, en 62 de 120.

**Ampliar:** otro peligro es una ficha `HazardType`: el que atrapa, con sus segundos; el que rueda, con `Speed` y `Warns For`; el que cede, con `Bears`; el que
tira a otro lado, con `Drops`. Su dibujo va en `HazardsView`.

### Las ruinas por dentro

*Módulo `ruins`. Modelos: Indiana Jones, y Pharaoh's Tomb.*

- Se entra y se sale **caminando** hasta la boca, que siempre está en una pared del fondo, de las que se ven de frente. Por eso no lleva cartel; aparece uno solo si se lleva algo, para decir qué pasa al
  salir. Afuera todo queda como estaba. Adentro no se acampa y es siempre oscuro.
- **Se la reconoce desde afuera:** a los lados de la boca hay dos fuegos, prendidos de día y de noche, que se apagan cuando se viene abajo. El templo derrumbado es otro lugar, sin entrada: por eso no se llama ruina.
- Es una ronda de salas y una más abajo, en el medio (`RuinPlan`). La semilla decide tamaños y para dónde mira. Al fondo se llega por la sala que se cierra; el otro lado de la ronda
  está tapado. Al sacar la máscara se derrumba el paso por donde se llegó y se abre el tapado: **siempre hay salida** (una prueba lo mira en 300 semillas).
- **Tentar la suerte.** La flor de luna está a mitad de camino y alcanza para abrir la raíz madre. Al fondo está la carta difícil y un túnel que sale a otra zona (`Passage`), y abajo una ofrenda. Quien se va por el túnel se lleva lo que sacó. Cada cosa que se saca
  despierta a la ruina y ruedan piedras. Lo que lleva `Brings Down` en su ficha (la máscara) la derrumba, y además se aflojan losas. Se ve y se oye, sin barra ni cartel.
- **La sala que se cierra** (`ChamberData`, `RunChamberHandler`). Con un explorador en el medio se traban las puertas, tiembla 1,5 s y dos paredes avanzan de verdad: a 0,16 m/s, unos 28 s
  hasta alcanzarlo. Lo que tapan ya no se pisa. Mientras tanto no ruedan piedras. Se frenan de dos maneras:
  - **La palanca que corresponde.** Hay tres, cada una con una palabra de las tribus. En el piso está tallada la cosa que nombra la correcta, y en la sala anterior hay tres piedras con esos
    signos y su dibujo: quien no sabe el idioma lo puede deducir. Otra palanca les hace pegar un tirón de 20 cm y las apura un cuarto más. Acertar enseña la palabra. Da tiempo a probar las tres, aun rengo (lo mira una prueba).
  - **La columna rota.** Empujarla la deja atravesada, y traba las paredes cuando llegan.
  - Si no se frenan, el explorador sale a la rastra con 1 de vida y sin lo que había sacado. La sala vuelve a su lugar y se puede intentar de nuevo. Aplastan igual a cualquier otro.
- **La huida** (`CollapseData`). Al sacar la máscara la ruina se cae desde el fondo hacia la salida, a 2,2 m/s, y nunca queda a más de 7 m del que corre. Se escapa por una galería larga, que se abre
  recién ahí, marcada con luz que entra por el techo. Corriendo son unos 16 s y se sale sin un golpe; rengo y después de quedarse 3 s mirando, también se sale (60 semillas).
- **Cada sala se reconoce** (`RoomDressing`): la entrada, con estatuas, huesos y las huellas de otro que entró; la de las piedras escritas; la del altar, con fuegos; la de las raíces que laten; y la
  de abajo, inundada. Es solo dibujo, pero nada de lo que está parado se atraviesa: estatuas, braseros, altar, huesos, palancas y piedras escritas.
- **Nada flota** (`test_nothing_floats.gd`). El punto donde algo se apoya se mide en los píxeles de su dibujo (`StandingBase`), y el piso se oscurece ahí con la forma de su base. Las sombras salen
  de los fuegos de adentro, no del sol (`LitPlace`). El piso se oscurece contra las paredes, y lo colgado le hace sombra a la suya. Vale para todo lo que se sume con `StoneWork`.
- **Nada se encima** (`test_ruin_in_order.gd`, en 30 ruinas): lo sólido no pisa otra cosa ni una pared, lo que cuelga tiene una pared entera detrás, las raíces no tapan una losa floja, las piedras
  escritas no tapan lo que se saca, y a todo se llega.
- Una piedra que rueda puede abrir la pared rajada, más baja que las otras, y queda un paso.
- **Lo que se saca es del explorador recién al salir.** Si un peligro lo deja con 1 de vida, sale a la rastra y sin nada de eso.
- **La mochila del que no salió** (`Belongings`, en la entrada) se revisa una vez. No es de la ruina (`Is Left Behind`): lo que tiene es de uno ahí mismo y no despierta nada. Da una
  venda gastada, que cura menos que la común, y un dibujo (`SketchType`) de la sala que se cierra con una columna atravesada: se ve al sacarlo y queda en el Cuaderno. Ayuda a seguir, no
  alcanza para irse con eso.
- **Los peligros se entienden mirando:** primero se los ve sin riesgo, después avisan, y cada cosa que hace el explorador se nota enseguida. Camino a la sala hay unos pinchos ya cerrados, con
  huesos. La primera vez que se traban las puertas, y al derrumbarse todo, el juego se frena un momento y la cámara mira lo que importa (`CameraMoment`).
- Al salir con algo, la entrada se viene abajo, y también los pasadizos. Si se sale sin nada, se puede volver a entrar.

**Los que viven adentro** (`DwellerData`, `KeepWatchHandler`). Son fichas `AnimalType` comunes, del bando `ruin`: pelean y se mueven con las reglas de la sección 8. Al salir el explorador, cada uno vuelve a su lugar a dormir.

- **El Guardián.** Parece una estatua más de la entrada. Apenas nadie la ve (a más de 13 m de su lugar y del que elige) aparece en la sala del fondo, y nunca se la ve moverse: quedan su pedestal vacío y marcas de arrastre. Dormido no respira; al fondo se lo ve agarrado por las raíces. Al sacar la máscara
  se le encienden los ojos, despierta y persigue a 3,6 m/s: quien corre siempre escapa (se probó en 40 ruinas; lo más cerca que llega es 4,3 m). El derrumbe no lo frena.
- **Los enraizados.** Dos, dormidos en la sala de las raíces, que la primera vez avisa cómo pasar. Los despierta quien corre a menos de 4,5 m (`Hears`) durante 0,9 s o los toca; antes levantan la cabeza, y si vuelve el silencio se calman. Despacio no oyen. Tardan 1,8 s en
  levantarse, van lento (1,6 m/s) y no se rinden: después de una pelea que no terminó quedan aturdidos 4 s y siguen.
- A ninguno se lo asusta (`Fearless`): la carta se gasta y se lee "No le da miedo". Los enraizados se **afirman** (`rooted.tres`): cada golpe pega más fuerte que el anterior, así que conviene terminar rápido.
- La pelea se ve adentro de la ruina (`Underground Picture` de `battle.tscn`).

Simulado, 400 peleas por caso, con el mazo inicial y con uno mejorado (lanza, escudo y máscara de más): un enraizado, 100 y 100 % de victorias; dos, 75 y 91 %; el Guardián, 49 y 74 %; Guardián y un enraizado, 9 y 27 %.
Al Guardián conviene escaparle, y es a propósito.

**La máscara de piedra** (carta, 8 usos): asusta a todos los rivales a la vez. No se consigue en otro lado. Simulado, 400 peleas por caso, con el mazo inicial y con la máscara de más:
jaguar + puma, de 46 a 91 % de victorias; tres cuidadores, de 80 a 100 %. Con otra carta de más, jaguar + puma queda entre 70 y 76 %.

**Ampliar:** otra ruina es una ficha `RuinType` (qué se saca en cada sala, qué rueda, con cuánto despierta, lo que se cae en `Ceiling`, las paredes en `Walls` y las palabras de las palancas en `Signs`), sumada a `Types` en `ruins.tscn`. Algo para sacar es un `TreasureType`,
con su dibujo en `Pictures`, y dice con qué movimiento se saca (`Gesture`) y qué se tiene en la mano (`Held`), como lo que se junta.

## 22. Pantalla táctil

*`TouchControls`, en `shared/view`.* Aparece solo si la pantalla es táctil: una palanca donde se apoye el pulgar izquierdo y tres botones, Usar (mantener, como E), Acampar (mantener, como C) y
Mochila. Mandan las mismas acciones que el teclado, así que ninguna regla se entera. En pausa se guardan y se tocan los botones de cada pantalla.

Un botón que ahí no sirve se guarda (`TouchControls.offer`): adentro de una ruina no está Acampar. Se dibujan con las hojas y la letra del tema del cuaderno.

**Ampliar:** la tecla de un cartel se escribe con `TouchControls.key`, y un botón bajo se agranda con `TouchControls.fit`. Con el dedo no hay ayuda al pasar por encima: lo importante va escrito.

## 23. Que ande rápido, también en un celular

Todo esto es solo dibujo: se ve igual y ninguna regla cambia.

- **Lo que se pregunta en cada paso no recorre todo el mapa.** Lo hace cada uno que anda por ahí, y a veces por cada uno de los otros: 15 por 15 veces. Se guarda aparte lo poco que importa
  (`GetPaceHandler` guarda solo lo que se sube), o se pregunta algo más simple (`is_stuck`). Si un paso tarda más de 16 ms, Godot repite varios por cuadro y el juego cae a 4 por segundo.
  Lo cuida `test_step_time.gd`, en la primera zona y en la de cada tribu.
- **Los dibujos por cuadro los cuida `test_draw_calls.gd`:** no más de 150 al empezar y en cada aldea, sin contar a quienes caminan. Necesita una ventana: con `--headless` pasa sin medir. Se corre sin esa opción.

- **Lo que no cambia se pinta una sola vez.** El piso, de a pedazos, cuando se acerca la cámara (`PaintedGround`); el agua se mueve y va
  aparte, en bloques y solo donde hay (`WaterView`). Las plantas y las cosas quietas, ya apoyadas, en una sola imagen (`PaintedThings`).
  Las raíces del piso, cada tramo en la suya, cuando se acerca la cámara (`RootStretchView`); las gotas de savia de todas van juntas.
- **Todo lo que comparte imagen, material y color se dibuja junto.** Un `modulate`, un material o una luz distinta en cada cosa lo corta:
  por eso el viento viaja adentro de la imagen, y la luz de la noche se apaga de día. Una luz tiene que tocar toda la pantalla, aunque
  alumbre un poco (su imagen es negra alrededor): si toca una parte, corta los grupos. Las sombras se ordenan por imagen (`CastShadow`).
- **Medido** en 26 lugares de 3 zonas (dibujos por cuadro, sin animales): lo típico, 75; el peor, 130, igual de día que de noche. La meta es no pasar de 150.
- **Lo que se dibuja con formas de colores** (la ruina por dentro) se junta en una sola (`Mosaic`).
- **Los dibujos de pelea se cargan recién cuando hacen falta** (`DrawnCast`), de fondo: cuando alguien avisa, persigue, acecha o pelea. Si no llegaron, en el mapa sigue con su dibujo de caminar, y
  la pelea los espera con la pantalla tapada. Al empezar una pelea se suelta lo que no usa, y el resto a los 20 segundos sin que nadie lo pida. Lo que todavía se ve, un caído por ejemplo, dura hasta que se va.
  Medido en una PC, en memoria de imágenes: explorando 542 MB (antes 1287), en pelea entre 854 y 987, y otra vez 547 después de cinco peleas. La pelea se ve a los 0,4 s, que es lo que tarda en taparse la pantalla.
- **Nada guarda una imagen para siempre** si se puede soltar: `Footing` guarda la medida, no la imagen.
- **Lo tapado no se dibuja:** en una pelea o un lugar, el mapa se guarda (`MapCurtain`).
- Nada que copie la pantalla entera (`CanvasGroup`, `BackBufferCopy`, sombreadores que leen la pantalla): en un celular es carísimo.
- En el celular hay un tope de 60 cuadros por segundo (`run/max_fps.mobile`).
- **Para medir en el equipo:** en las versiones de prueba, tocar el reloj tres veces muestra la velocidad y botones para apagar de a una
  las cosas que más pesan (`SpeedMeter`). Lo nuevo que pese se suma a `Suspects` en `main.tscn`.

## 24. Lo que falta

- **Sin definir en el mapa:** la gente de las historias está quieta en su lugar; nadie la ataca ni la cuida.
- **Sin definir:** guardar la partida, la pirámide y los dos finales (ver DECISIONES.md), si se juega en grupo, y un comienzo que cuente quién es el explorador.
- **Descartado:** pelear en tiempo real, resaltar la carta que conviene, y mostrar por adelantado la jugada del enemigo a cambio de vida.
