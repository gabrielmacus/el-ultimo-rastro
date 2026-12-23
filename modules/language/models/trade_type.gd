class_name TradeType
extends Resource
## Ficha de un intercambio que ofrece una tribu: piden una cosa y dan otra.

@export var asks: ResourceType
@export var amount := 1
@export_group("Lo que dan")
@export var resources: Dictionary[ResourceType, int] = {}
@export var card: CardType
@export_group("Cuándo lo ofrecen")
## Cuántas palabras hay que saber para que lo ofrezcan.
@export var words_needed := 0
