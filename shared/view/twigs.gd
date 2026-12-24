class_name Twigs
extends RefCounted
## Las ramitas quebradas con que los varkai marcan el piso: una V que apunta hacia algo. Provisorio.

const LONG := 0.55        # metros
const BARK := Color("e0c48a")


## Suma una, en metros, a lo que se va a dibujar.
static func add(to: Mosaic, place: Vector2, toward: Vector2) -> void:
	var tip := place + toward * LONG
	for side: float in [-2.5, 2.5]:
		to.line(IsoProjection.to_screen(tip), IsoProjection.to_screen(tip + toward.rotated(side) * LONG), BARK, 3)
