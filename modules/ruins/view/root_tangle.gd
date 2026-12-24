class_name RootTangle
extends Node2D
## Raíces que entran por las paredes de una sala, se abren en el piso y laten despacio.

const BEAT := 2.6      # segundos
const REST := Color(0.75, 0.85, 0.6)
const SAP := Color(1.0, 1.5, 0.7)
const FROM_WALL := 1.6   # metros

var room: Rect2        # metros
var floors := PackedVector2Array()  # dónde se abren en el piso
var walls := PackedVector2Array()   # de qué lugares de la pared del fondo cuelgan
var _time := 0.0


func _ready() -> void:
	for place in walls:
		var is_left := RuinData.is_on_top_wall(room, place)
		StoneWork.hang(self, "wall_roots", RuinData.foot_of_wall(room, place), is_left)
	for i in floors.size():
		StoneWork.lay(self, "floor_roots", floors[i]).flip_h = i % 2 == 1


func _process(delta: float) -> void:
	_time += delta
	modulate = REST.lerp(SAP, pow(maxf(0, sin(_time * TAU / BEAT)), 3))
