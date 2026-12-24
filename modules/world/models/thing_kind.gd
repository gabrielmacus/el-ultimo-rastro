class_name ThingKind
extends Resource
## Ficha de algo que el mapa reparte solo (árboles, rocas, plantas): dónde aparece y cuánto.

const STEM := 0.3   # metros: lo que tapa un tronco, para cada lado

@export var id: StringName
## Cómo responde a quien la pisa o la toca.
@export var contact := Contact.Kind.UNSET
## Si es blanda, cuántos píxeles se le inclina la punta cuando alguien pasa.
@export var bend := 16.0
## Probabilidad de que haya una en cada metro cuadrado, según el terreno.
@export var chances: Dictionary[Terrain.Kind, float] = {}
## Metros libres hasta la cosa más cercana.
@export var spacing := 1.0
## Solo en las orillas: pegada a un lugar por donde se camina.
@export var only_on_shore := false
## Por dónde no se atraviesa: una base por cada dibujo que puede tener. Vacío = se pasa por encima, como el pasto.
@export var bases: Array[SolidBase] = []
## Si se puede subir encima: el borde frena, y se entra por sus accesos. No se espeja.
@export var raised: RaisedGround
## Si también se puede ver espejado.
@export var can_mirror := false
@export_group("Lo que tapa")
## Hasta cuántos metros por detrás tapa el piso, para quien mira. 0 = nada.
@export var hides_until := 0.0
## Desde cuántos: antes, solo el tronco. En algo sin copa, 0.
@export var hides_after := 0.0
## Cuántos metros para cada lado.
@export var hides_beside := 0.0
@export_group("Lugares únicos")
## Si es mayor que 0, hay exactamente esta cantidad, escondidas en cualquier lado donde se camine.
@export var amount := 0
## Si tiene que haber al menos una en todas las zonas, porque hace falta para seguir. Queda lejos del camino derecho a la salida.
@export var is_always_there := false
## Lo que se va encontrando de a poco por el paso que lleva hasta ahí, para que se lo sospeche desde lejos.
@export var heralds: ThingKind
## Si queda al costado de los caminos que más se hacen (al rincón apartado y a la salida), y no en un rincón propio.
@export var is_by_the_way := false
## Metros mínimos hasta el comienzo.
@export var far_from_start := 0.0
## Metros a su alrededor donde no crece nada. Adelante, por donde se entra, un poco más.
@export var clearing := 0.0
