class_name HazardData
extends RefCounted
## Un peligro en un lugar: un pozo tapado, un piso flojo, una piedra que rueda.

const NOWHERE := Vector2.INF

var id: int
var type: HazardType
var position: Vector2             # metros
var side: StringName              # de qué bando es quien lo puso: los suyos saben dónde está. Vacío = de nadie
var is_open := false              # ya cedió: se ve
var leads_to := NOWHERE           # adónde se cae por ahí
var borne := 0.0                  # segundos que ya aguantó a alguien encima
var way := PackedVector2Array()   # por dónde rueda
var rolled := 0.0                 # metros que lleva
var waits := 0.0                  # segundos hasta arrancar
var struck: Array[int] = []       # a quiénes ya les tocó


func _init(new_id: int, hazard_type: HazardType, place: Vector2) -> void:
	id = new_id
	type = hazard_type
	position = place
	waits = hazard_type.warns_for
