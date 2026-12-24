class_name ClashFighter
extends RefCounted
## Uno de los que pelean en el mapa: pone su dibujo de pelea en lugar del de caminar, del mismo tamaño, y lo saca al irse.

const TENSE := &"tense"
const HURT := &"scared"

var type: AnimalType
var drawing: DrawnFighter
var seconds := 0.0   # desde que se plantó
var is_beaten := false
var has_fallen := false

var _view: Node2D
var _walker: WalkerSprite


func _init(view: Node2D, walker: WalkerSprite, its_type: AnimalType, scene: PackedScene) -> void:
	_view = view
	_walker = walker
	type = its_type
	drawing = scene.instantiate()
	view.add_child(drawing)
	drawing.stand_on_map(walker, DayModule.get_day.handle().minutes_since_dawn())
	drawing.take_pose(TENSE)
	walker.hide()


func is_gone() -> bool:
	return not is_instance_valid(drawing) or drawing.is_queued_for_deletion()


## Le llegó un golpe. Si estaba atacando a la vez, no lo frena.
func feel(blow: ClashBlow) -> void:
	SoftThings.shake(_view, drawing.body_position(), signf(drawing.body_position().x - blow.attacker.drawing.body_position().x))
	if blow.is_last:
		fall()
	elif blow.share == 1:
		drawing.flinch()


## Va perdiendo: espera más agachado.
func weaken() -> void:
	is_beaten = true
	drawing.set_guard(HURT)


## Se quedó sin el rival que tenía.
func recover() -> void:
	if is_gone() or has_fallen:
		return
	drawing.rival = null
	if is_beaten:
		is_beaten = false
		drawing.set_guard(TENSE)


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
	_view.global_position = drawing.body_position() - _walker.floor_lift()   # sigue desde donde quedó
	_view.reset_physics_interpolation()
	drawing.queue_free()
	_walker.show()
