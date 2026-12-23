class_name SourceResult
extends RefCounted
## Lo que la pantalla necesita para ofrecer algo que está al alcance.

var id: int
var type: ResourceSourceType
var position: Vector2
var fits: bool   # ¿entra en el inventario?
var has_energy: bool   # ¿alcanzan las fuerzas?
var energy_cost: int   # lo que cuesta ahora


func _init(source_id: int, source: SourceData, has_room: bool, has_enough_energy: bool, cost: int) -> void:
	id = source_id
	type = source.type
	position = source.position
	fits = has_room
	has_energy = has_enough_energy
	energy_cost = cost
