class_name AnimalView
extends CharacterBody2D
## Un animal en pantalla: pregunta a las reglas hacia dónde va, choca y avisa dónde quedó.

## Lo que se le ve arriba, para saber en qué anda.
const SIGNS: Dictionary[Mood.Kind, String] = {
	Mood.Kind.WARNING: "Grrr",
	Mood.Kind.CHASING: "!",
	Mood.Kind.CLASHING: "!!",
}

@export var body_radius := 0.35   # metros

var animal_id: int

var _has_fallen := false

@onready var _shape: Node2D = $Shape
@onready var _walker := _shape as WalkerSprite   # nulo si todavía se lo dibuja con formas
@onready var _alert: Label = $Alert


func _ready() -> void:
	($Collision as CollisionPolygon2D).polygon = IsoProjection.circle_to_screen(body_radius)
	EventBus.subscribe(AnimalLeftEvent, _on_left)
	EventBus.subscribe(ClashEndedEvent, _on_clash_ended)


func _exit_tree() -> void:
	EventBus.unsubscribe(AnimalLeftEvent, _on_left)
	EventBus.unsubscribe(ClashEndedEvent, _on_clash_ended)


func _physics_process(delta: float) -> void:
	if _has_fallen:
		return
	velocity = IsoProjection.to_screen(AnimalsModule.guide_animal.handle(animal_id, delta))
	# Pudo caer recién
	if _has_fallen:
		return
	move_and_slide()
	ActorsModule.place_actor.handle(animal_id, IsoProjection.to_world(global_position))
	var mood := AnimalsModule.get_mood.handle(animal_id)
	if _walker != null:
		_walker.walk(velocity)
		_walker.is_fighting = mood == Mood.Kind.CLASHING
	else:
		_move_shape(mood)
	_show_mood(mood)


func _move_shape(mood: Mood.Kind) -> void:
	if absf(velocity.x) > 1:
		_shape.scale.x = signf(velocity.x) * _shape.scale.y
	# Al pelear con otro se le va encima y vuelve
	_shape.position.x = 0.0
	if mood == Mood.Kind.CLASHING:
		_shape.position.x = signf(_shape.scale.x) * maxf(0, sin(Time.get_ticks_msec() * 0.012)) * 14


func _show_mood(mood: Mood.Kind) -> void:
	_alert.visible = SIGNS.has(mood)
	SeeThrough.keep_seen(self, _alert.visible)   # que un árbol no esconda a quien ataca
	if _alert.visible:
		_alert.text = SIGNS[mood]


func _on_left(event: AnimalLeftEvent) -> void:
	if event.animal_id == animal_id and not _has_fallen:
		set_physics_process(false)   # puede quedar un cuadro más
		queue_free()


func _on_clash_ended(event: ClashEndedEvent) -> void:
	if event.loser_id == animal_id:
		_has_fallen = true
		if _walker != null:
			_walker.stop()
			FallenBody.lay(self, _walker.picture, _walker.sheet.falls_on_back)
		else:
			FallenBody.lay(self, _shape)
