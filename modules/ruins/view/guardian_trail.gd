class_name GuardianTrail
extends Node2D
## Lo que delata a la estatua que se movió: su pedestal vacío y las marcas de haberse arrastrado hacia donde está ahora.

const SINK := 8.0         # píxeles
const BASE := 0.32        # metros
const STEP := 0.9         # metros del pedestal a la primera marca

var ruin: RuinData

var _stood := 0


func _ready() -> void:
	y_sort_enabled = true


func _physics_process(_delta: float) -> void:
	for dweller in ruin.dwellers:
		if dweller.is_guardian() and dweller.stands != _stood:
			_stood = dweller.stands
			_redo(dweller)


func _redo(guardian: DwellerData) -> void:
	for child in get_children():
		child.queue_free()
	if guardian.stands == 0:
		return
	add_child(StoneWork.solid(StoneWork.stand("empty_pedestal", SINK), guardian.places[0], IsoProjection.circle_to_screen(BASE)))
	var first := ruin.halls[RuinPlan.Hall.ROLLING].ends
	var is_on_top := RuinData.is_on_top_wall(ruin.rooms[RuinPlan.Room.DOOR], guardian.places[0])
	_scrape(guardian.places[0] + (Vector2.DOWN if is_on_top else Vector2.RIGHT) * STEP, not is_on_top)
	_scrape(first[0], _runs_along_x(first))
	for which: RuinPlan.Hall in [RuinPlan.Hall.IN, RuinPlan.Hall.OUT]:
		var ends := ruin.halls[which].ends
		_scrape((ends[0] + ends[1]) / 2, _runs_along_x(ends))
	var place := guardian.places[guardian.stands]
	var middle := ruin.rooms[RuinPlan.Room.DEEPEST].get_center()
	var along_x := absf(middle.x - place.x) > absf(middle.y - place.y)
	_scrape(place + (Vector2(signf(middle.x - place.x), 0) if along_x else Vector2(0, signf(middle.y - place.y))) * STEP, along_x)


func _runs_along_x(ends: PackedVector2Array) -> bool:
	return absf(ends[1].x - ends[0].x) > absf(ends[1].y - ends[0].y)


func _scrape(place: Vector2, along_x: bool) -> void:
	StoneWork.lay(self, "drag_marks_down_right" if along_x else "drag_marks_down_left", place).z_index = -3
