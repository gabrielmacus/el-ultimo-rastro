class_name AnimalView
extends CharacterBody2D
## Un animal en pantalla: pregunta a las reglas hacia dónde va, choca y avisa dónde quedó.

## Lo que se le ve arriba, para saber en qué anda.
const SIGNS: Dictionary[Mood.Kind, MapSign.Kind] = {
	Mood.Kind.WARNING: MapSign.Kind.WATCHING,
	Mood.Kind.CHASING: MapSign.Kind.HUNTING,
	Mood.Kind.CLASHING: MapSign.Kind.HUNTING,
}

@export var body_radius := 0.35   # metros

var animal_id: int
var type: AnimalType

var _has_fallen := false

@onready var _shape: Node2D = $Shape
@onready var _walker := _shape as WalkerSprite   # nulo si todavía se lo dibuja con formas
@onready var _alert: MapSign = $Alert

var _hideout: Hideout   # nulo si no acecha


func _ready() -> void:
	if type.pounces_from > 0:
		_hideout = Hideout.new()
		add_child(_hideout)
	($Collision as CollisionPolygon2D).polygon = IsoProjection.circle_to_screen(body_radius)
	EventBus.subscribe(ActorSentEvent, _on_sent)
	EventBus.subscribe(AnimalLeftEvent, _on_left)
	EventBus.subscribe(ClashEndedEvent, _on_clash_ended)
	EventBus.subscribe(AnimalCrushedEvent, _on_crushed)


func _exit_tree() -> void:
	EventBus.unsubscribe(ActorSentEvent, _on_sent)
	EventBus.unsubscribe(AnimalLeftEvent, _on_left)
	EventBus.unsubscribe(ClashEndedEvent, _on_clash_ended)
	EventBus.unsubscribe(AnimalCrushedEvent, _on_crushed)


func _physics_process(delta: float) -> void:
	if _has_fallen or ClashStage.holds(animal_id):
		return
	velocity = IsoProjection.to_screen(
		AnimalsModule.guide_animal.handle(animal_id, delta) + ActorsModule.get_condition.slips(animal_id))
	# Pudo caer recién
	if _has_fallen:
		return
	move_and_slide()
	ActorsModule.place_actor.handle(animal_id, IsoProjection.to_world(global_position))
	var mood := AnimalsModule.get_mood.handle(animal_id)
	if _walker != null:
		_walker.is_sunk = ActorsModule.get_condition.is_held(animal_id)
		_walker.is_lame = ActorsModule.get_condition.is_lame(animal_id)
		_walker.walk(velocity)
		_face_rival(mood)
		_walker.is_fighting = mood == Mood.Kind.CLASHING
		ClashStage.follow(self, _walker, animal_id, type, mood)
	else:
		_move_shape(mood)
	_show_mood(mood)
	_hide_away()


func _face_rival(mood: Mood.Kind) -> void:
	var rival := AnimalsModule.get_rival.handle(animal_id)
	if mood == Mood.Kind.CLASHING and rival != 0 and velocity.is_zero_approx():
		_walker.face(ActorsModule.get_position.handle(animal_id).direction_to(ActorsModule.get_position.handle(rival)))


func _move_shape(mood: Mood.Kind) -> void:
	if absf(velocity.x) > 1:
		_shape.scale.x = signf(velocity.x) * _shape.scale.y
	# Al pelear con otro se le va encima y vuelve
	_shape.position.x = 0.0
	if mood == Mood.Kind.CLASHING:
		_shape.position.x = signf(_shape.scale.x) * maxf(0, sin(Time.get_ticks_msec() * 0.012)) * 14


func _show_mood(mood: Mood.Kind) -> void:
	SeeThrough.keep_seen(self, SIGNS.has(mood))   # que un árbol no esconda a quien ataca
	_alert.tell(sign_of(mood, animal_id))


## Vale para animales y gente. En una pelea entre ellos se ve solo al empezar.
static func sign_of(mood: Mood.Kind, id: int) -> int:
	if not SIGNS.has(mood) or (mood == Mood.Kind.CLASHING and not ClashStage.is_alerting(id)):
		return MapSign.NONE
	return SIGNS[mood]


# Escondido, en lugar del cuerpo se ven hojas y ojos
func _hide_away() -> void:
	if _hideout == null:
		return
	_hideout.is_hidden = AnimalsModule.get_mood.is_hidden(animal_id)
	_hideout.is_moving = not velocity.is_zero_approx()
	_hideout.looks = global_position.direction_to(IsoProjection.to_screen(ActorsModule.get_position.handle(
		AnimalsModule.get_mood.target_of(animal_id)))) if _hideout.is_hidden else Vector2.ZERO
	_shape.visible = not _hideout.is_hidden


# Apareció en otro lado, no lo caminó
func _on_sent(event: ActorSentEvent) -> void:
	if event.actor_id == animal_id:
		global_position = IsoProjection.to_screen(event.position)
		reset_physics_interpolation()


func _on_left(event: AnimalLeftEvent) -> void:
	if event.animal_id == animal_id and not _has_fallen:
		set_physics_process(false)   # puede quedar un cuadro más
		queue_free()


func _on_clash_ended(event: ClashEndedEvent) -> void:
	if event.loser_id == animal_id:
		_fall()


func _on_crushed(event: AnimalCrushedEvent) -> void:
	if event.animal_id == animal_id:
		_fall()


# Si estaba peleando, cae el dibujo que se veía
func _fall() -> void:
	_has_fallen = true
	if ClashStage.lay(animal_id):
		return
	if _walker != null:
		_walker.stop()
		FallenBody.lay(self, _walker.picture, _walker.sheet.falls_on_back)
	else:
		FallenBody.lay(self, _shape)
