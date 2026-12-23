class_name WildPlant
extends Resource
## Ficha de una planta de adorno: no choca, no se junta y las reglas no saben que está.

@export var picture: Texture2D
## Probabilidad de que haya una en cada metro cuadrado, según el terreno.
@export var chances: Dictionary[Terrain.Kind, float] = {}
## Cuánto más probable es al pie de un árbol.
@export var by_a_tree := 2.0
## Cómo responde a quien la pisa: `FLAT`, como la hojarasca, o `SOFT`.
@export var contact := Contact.Kind.UNSET
## Si es blanda, cuántos píxeles se le inclina la punta cuando alguien pasa.
@export var bend := 16.0
## Son hojas secas sueltas: ahí el pasto no tapa la suela ni quedan huellas.
@export var is_litter := false
