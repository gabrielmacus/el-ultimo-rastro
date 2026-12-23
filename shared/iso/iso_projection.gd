class_name IsoProjection
extends RefCounted
## Pasa de metros (el plano donde viven las reglas) a píxeles (la pantalla) y al revés. Es el único lugar que
## conoce la escala: un metro cuadrado es un rombo de 64 × 32 píxeles.

const HALF_TILE := Vector2(32, 16)
const TALL := 39.0   # píxeles que mide un metro de alto


static func to_screen(meters: Vector2) -> Vector2:
	return Vector2(meters.x - meters.y, meters.x + meters.y) * HALF_TILE


static func to_world(pixels: Vector2) -> Vector2:
	var scaled := pixels / HALF_TILE
	return Vector2(scaled.y + scaled.x, scaled.y - scaled.x) / 2


## Píxeles que sube en pantalla algo que está a esa altura.
static func rise(meters: float) -> float:
	return meters * TALL


## Hasta dónde tapa el piso que tiene atrás algo de esa altura.
static func behind(meters: float) -> Vector2:
	return to_world(Vector2.UP * rise(meters))


## Un círculo apoyado en el piso, como se ve en pantalla (una elipse). Sirve de base para los choques.
static func circle_to_screen(radius_meters: float, points: int = 16) -> PackedVector2Array:
	var outline := PackedVector2Array()
	for i in points:
		outline.append(to_screen(Vector2.from_angle(TAU * i / points) * radius_meters))
	return outline
