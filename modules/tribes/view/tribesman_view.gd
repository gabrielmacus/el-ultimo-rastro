class_name TribesmanView
extends CharacterBody2D
## Alguien de una tribu en pantalla: pregunta a las reglas hacia dónde va, choca y avisa dónde quedó. Mientras no sea
## hostil, se le puede hablar una vez.

const LOOKS_FROM := 5.0   # metros: parado, mira al explorador si lo tiene cerca

@export var body_radius := 0.3   # metros

var tribesman_id: int
var tribe: TribeType
var is_posted := false   # cuida un lugar: con ellos se habla ahí
var explorer_id: int   # con quién hablaría

var _place_id := 0   # 0 = no se le puede hablar
var _has_met := false
var _has_fallen := false

@onready var _shape: TribesmanSprite = $Shape
@onready var _alert: MapSign = $Alert


func _ready() -> void:
	($Collision as CollisionPolygon2D).polygon = IsoProjection.circle_to_screen(body_radius)
	_shape.wear(tribe)
	EventBus.subscribe(AnimalLeftEvent, _on_left)
	EventBus.subscribe(ClashEndedEvent, _on_clash_ended)
	EventBus.subscribe(AnimalCrushedEvent, _on_crushed)
	EventBus.subscribe(OptionChosenEvent, _on_option_chosen)
	EventBus.subscribe(MarkNoticedEvent, _on_mark_noticed)


func _exit_tree() -> void:
	EventBus.unsubscribe(AnimalLeftEvent, _on_left)
	EventBus.unsubscribe(ClashEndedEvent, _on_clash_ended)
	EventBus.unsubscribe(AnimalCrushedEvent, _on_crushed)
	EventBus.unsubscribe(OptionChosenEvent, _on_option_chosen)
	EventBus.unsubscribe(MarkNoticedEvent, _on_mark_noticed)


func _physics_process(delta: float) -> void:
	if _has_fallen or ClashStage.holds(tribesman_id):
		return
	velocity = IsoProjection.to_screen(
		AnimalsModule.guide_animal.handle(tribesman_id, delta) + ActorsModule.get_condition.slips(tribesman_id))
	# Pudo caer recién
	if _has_fallen:
		return
	move_and_slide()
	var position_now := IsoProjection.to_world(global_position)
	ActorsModule.place_actor.handle(tribesman_id, position_now)
	var mood := AnimalsModule.get_mood.handle(tribesman_id)
	_shape.feel(tribesman_id)
	_shape.walk(velocity)
	if velocity.is_zero_approx() and mood != Mood.Kind.CLASHING:
		_look_at_explorer(position_now)
	_shape.is_fighting = mood == Mood.Kind.CLASHING and _shape.speed == 0
	var rival := AnimalsModule.get_rival.handle(tribesman_id)
	if mood == Mood.Kind.CLASHING and rival != 0 and velocity.is_zero_approx():
		_shape.face(position_now.direction_to(ActorsModule.get_position.handle(rival)))
	ClashStage.follow(self, _shape, tribesman_id, tribe.fighter, mood)
	if mood in [Mood.Kind.ROAMING, Mood.Kind.GREETING] and not ActorsModule.get_condition.is_held(tribesman_id):
		TribesModule.notice_mark.handle(tribesman_id, explorer_id)
	_open_to_talk(mood, position_now)
	_show_sign(mood)


func _look_at_explorer(place: Vector2) -> void:
	var explorer := ActorsModule.get_position.handle(explorer_id)
	if place.distance_to(explorer) <= LOOKS_FROM and not place.is_equal_approx(explorer):
		_shape.face(place.direction_to(explorer))


func _open_to_talk(mood: Mood.Kind, place: Vector2) -> void:
	var is_open := not _has_met and not is_posted and not ActorsModule.get_condition.is_held(tribesman_id) and mood in [Mood.Kind.ROAMING, Mood.Kind.GREETING] \
		and TribesModule.get_attitude.of_person(tribesman_id, explorer_id) != Attitude.Kind.HOSTILE
	if is_open and _place_id == 0:
		_place_id = PlacesModule.add_place.handle(tribe.meeting, place)
		TargetView.show_as(OfferPlacesHandler.KIND, _place_id, _shape)
	elif not is_open and _place_id != 0:
		PlacesModule.remove_place.handle(_place_id)
		_place_id = 0
	PlacesModule.move_place.handle(_place_id, place)


func _show_sign(mood: Mood.Kind) -> void:
	var is_greeting := mood == Mood.Kind.GREETING and not _has_met
	_alert.tell(MapSign.Kind.TALK if is_greeting else AnimalView.sign_of(mood, tribesman_id))


# Se queda mirándole la marca
func _on_mark_noticed(event: MarkNoticedEvent) -> void:
	if event.tribesman_id != tribesman_id:
		return
	var seen := MarkGlyph.new()
	seen.level = InfectionModule.get_infection.handle(explorer_id)
	seen.position = Vector2(0, -92)
	seen.z_index = 10
	seen.glow = InfectionView.PAIN
	add_child(seen)
	seen.pulse()
	seen.create_tween().tween_callback(seen.queue_free).set_delay(MarkNoticedEvent.STARES)


func _on_option_chosen(event: OptionChosenEvent) -> void:
	if event.place.id == _place_id:
		_has_met = true
		_place_id = 0


func _on_left(event: AnimalLeftEvent) -> void:
	if event.animal_id != tribesman_id:
		return
	PlacesModule.remove_place.handle(_place_id)
	if not _has_fallen:
		set_physics_process(false)   # puede quedar un cuadro más
		queue_free()


func _on_clash_ended(event: ClashEndedEvent) -> void:
	if event.loser_id == tribesman_id:
		_fall()


func _on_crushed(event: AnimalCrushedEvent) -> void:
	if event.animal_id == tribesman_id:
		_fall(event.hazard)


# Si estaba peleando, cae el dibujo que se veía
func _fall(pit: HazardData = null) -> void:
	_has_fallen = true
	if pit != null:
		FallenBody.drop(self, _shape, pit)
		return
	if ClashStage.lay(tribesman_id):
		return
	_shape.stop()
	FallenBody.lay(self, _shape.picture)
