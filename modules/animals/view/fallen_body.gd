class_name FallenBody
extends RefCounted
## Cómo queda en el mapa el que cae en una pelea con otro: tirado un rato, para que se vea quién fue, y después se va.

const FALL := 0.35   # segundos
const LASTS := 45.0
const ON_BACK := 42.0   # píxeles que sube al darse vuelta, para no quedar debajo del piso
const LYING := Color(0.6, 0.6, 0.6)


static func lay(view: Node2D, shape: Node2D, on_back := false) -> void:
	_let_go(view)
	var tween := view.create_tween()
	tween.tween_property(shape, "rotation", (-PI if on_back else -PI / 2) * signf(shape.scale.x), FALL).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.parallel().tween_property(shape, "modulate", LYING, FALL)
	if on_back:
		tween.parallel().tween_property(shape, "position:y", -ON_BACK, FALL)
	_fade(view, tween)


## En un pozo: queda abajo, sobre los pinchos.
static func drop(view: Node2D, shape: WalkerSprite, pit: HazardData) -> void:
	_let_go(view)
	shape.lie_in(pit.position, pit.hole())
	_fade(view, view.create_tween())


## El que ya tiene su dibujo de caído: solo queda ahí.
static func rest(view: Node2D) -> void:
	_let_go(view)
	_fade(view, view.create_tween())


static func _let_go(view: Node2D) -> void:
	view.set_physics_process(false)
	(view.get_node("Alert") as MapSign).tell(MapSign.NONE)
	(view.get_node("Collision") as CollisionPolygon2D).set_deferred("disabled", true)


static func _fade(view: Node2D, tween: Tween) -> void:
	tween.tween_interval(LASTS)
	tween.tween_property(view, "modulate:a", 0.0, 1.0)
	tween.tween_callback(view.queue_free)
