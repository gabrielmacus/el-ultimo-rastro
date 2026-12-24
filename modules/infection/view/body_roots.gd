class_name BodyRoots
extends Node2D
## Las raíces que salen del piso y se le suben al explorador: apenas a los pies cuando la próxima caída es la última, y encima de todo
## cuando le ganan. Provisorias.

const COUNT := 26
const PIECES := 6
const WIDE := 56.0       # píxeles, a cada lado del cuerpo tendido
const FEET := 0.34       # hasta dónde llegan antes de la última caída
const BARK := Color("2a1d14")
const LIVE := Color("7a1f3d")   # la punta, como la marca

## De 0 a 1.
var grown := 0.0:
	set(value):
		if not is_equal_approx(grown, value):
			grown = value
			queue_redraw()


func _draw() -> void:
	if grown <= 0:
		return
	var all := Mosaic.new()
	var random := RandomNumberGenerator.new()
	random.seed = 9   # siempre las mismas
	var reach := lerpf(12, WIDE, grown)
	for i in COUNT:
		var along := reach * (2 * (i + random.randf()) / COUNT - 1)   # repartidas a lo largo, y cruzan de un lado al otro
		var from := Vector2(along, random.randf_range(6, 14))
		var over := Vector2(along + random.randf_range(-22, 22), -random.randf_range(8, 26))
		var starts := random.randf() * 0.5   # no brotan todas a la vez
		var part := clampf((grown - starts * grown) / 0.6, 0, 1)
		_grow(all, from, from + (over - from) * part, random.randf_range(3, 6))
	all.draw(self)


# Una raíz que se arquea por encima de lo que tapa
func _grow(all: Mosaic, from: Vector2, to: Vector2, thick: float) -> void:
	var last := from
	for i in range(1, PIECES + 1):
		var part := float(i) / PIECES
		var next := from.lerp(to, part) + Vector2(0, -sin(part * PI) * 9)
		all.line(last, next, BARK.lerp(LIVE, part * part), maxf(thick * (1 - part * 0.7), 1.5))
		last = next
