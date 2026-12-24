class_name ClashFighter
extends RefCounted
## Uno de los que pelean en el mapa: pone su dibujo de pelea en lugar del de caminar, del mismo tamaño, y lo saca al irse.

var type: AnimalType
var drawing: DrawnFighter
var seconds := 0.0   # desde que se plantó
var waited := randf()   # desde que atacó por última vez
var is_beaten := false
var has_fallen := false

var _view: Node2D
var _walker: WalkerSprite
var _last_move: AnimalMove


func _init(view: Node2D, walker: WalkerSprite, its_type: AnimalType, scene: PackedScene) -> void:
	_view = view
	_walker = walker
	type = its_type
	drawing = scene.instantiate()
	view.add_child(drawing)
	drawing.stand_on_map(walker, DayModule.get_day.handle().minutes_since_dawn())
	walker.hide()


func is_gone() -> bool:
	return not is_instance_valid(drawing) or drawing.is_queued_for_deletion()


func warn(move: AnimalMove) -> void:
	_last_move = move
	drawing.take_pose(move.animation + FighterView.READY)


## Algo que le dé el tiempo de hacer, y si puede, distinto de lo último. null = nada.
func pick_move(time_left: float) -> AnimalMove:
	var able := type.moves.filter(func(move: AnimalMove) -> bool:
		return drawing.act_length(move.animation) + ClashStage.WARNS_FOR <= time_left)
	var others := able.filter(func(move: AnimalMove) -> bool: return move != _last_move)
	return (others if not others.is_empty() else able).pick_random() if not able.is_empty() else null


## El golpe con el que tumba a alguien.
func strongest_move() -> AnimalMove:
	var strongest := type.moves[0]
	for move in type.moves:
		if move.damage > strongest.damage:
			strongest = move
	return strongest


func fall() -> void:
	if has_fallen:
		return
	has_fallen = true
	drawing.act_last()


## Queda tirado un rato y después se va.
func rest() -> void:
	FallenBody.rest(_view)


func leave() -> void:
	if is_gone():
		return
	drawing.queue_free()
	_walker.show()
