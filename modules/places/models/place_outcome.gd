class_name PlaceOutcome
extends Resource
## Lo que pasa al elegir una opción. Cada módulo aplica lo suyo.

@export_multiline var text: String
## Cuánto pesa frente a las otras: 3 sale el triple que 1.
@export var weight := 1.0
@export_group("Lo que deja")
@export var resources: Dictionary[ResourceType, int] = {}
@export var cards: Array[CardType] = []
## Negativo = lastima, pero nunca tumba.
@export var health := 0
@export var energy := 0
## Lo que da la planta. Crece una raíz, con lo que cuesta.
@export var gift: CardType
## Cuántas palabras de las tribus se aprenden.
@export var teaches := 0
## Lo que le enseña esa gente. Se aprende una vez y no se pierde.
@export var lore := Lore.Kind.NONE
## Copia en el cuaderno lo que está escrito ahí.
@export var shows_writing := false
## Pistas que se pueden encontrar. Aparece una sola: la que haga más falta de las que no se tienen.
@export var clues: Array[ClueType] = []
## Cuánto más confía en el explorador la tribu de ahí. Negativo = menos.
@export var trust := 0
## Cuánto les duele a otras tribus, según su vínculo con la planta, cuando se enteran.
@export var upsets: Dictionary[Bond.Kind, int] = {}
## Muestra el rastro hasta la ruina de la zona.
@export var shows_ruin := false
## Lo que la gente de ahí va a recordar, aunque pasen zonas. Solo si se enteran.
@export var remember: StringName
## Si es de una historia, a qué paso va. Vacío = se termina ahí.
@export var next_step: StringName
## Al irse, pasa a la zona siguiente.
@export var opens_way := false
## Al irse, lo atacan los que vigilan el lugar.
@export var angers := false
## Al irse, lo ataca.
@export var ambush: AnimalType
