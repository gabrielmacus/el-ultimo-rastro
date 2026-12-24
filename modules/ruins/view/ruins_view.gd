class_name RuinsView
extends Node2D
## Las ruinas en pantalla: arma cada una por dentro, hace correr lo que pasa ahí y cuenta con temblores, polvo y piedras cuánto se
## despertó.

const FADE := 0.55          # segundos
const SHAKES := 7.0         # píxeles
const FALLS := 11.0
const NEAR_EXIT := 3.2      # metros
const TAKES := 0.7           # segundos que se lo ve sacando algo
const DUST := Color(0.62, 0.55, 0.44, 0.75)

@export var explorer: PlayerView
@export var hazards: HazardsView
@export var targets: TargetView
@export var notice: NewsNotice
## Los botones del celular: bajo tierra no se acampa.
@export var touch: TouchControls
## Tapa la pantalla al pasar de afuera a adentro.
@export var curtain: ColorRect
@export var types: Array[RuinType] = []
## Cómo se ve cada cosa que se puede sacar.
@export var pictures: Dictionary[TreasureType, Texture2D] = {}
## Lo que cae cuando se derrumba un paso.
@export var rubble: Array[Texture2D] = []

var _taking: TreasureData   # lo que se lo ve sacar
var _took := 0.0            # de 0 a 1
var _views: Dictionary[RuinData, RuinView] = {}

@onready var _exit_sign: Label = $ExitSign


func _ready() -> void:
	_exit_sign.hide()
	curtain.hide()
	targets.describe(OfferTreasuresHandler.KIND, func(id: int) -> TargetText:
		var treasure := RuinsModule.find_ruin.treasure(id)
		return null if treasure == null or treasure.is_taken else TargetText.new(treasure.type.verb))
	EventBus.subscribe(MapGeneratedEvent, _on_map_generated)
	EventBus.subscribe(RuinDugEvent, _on_dug)
	EventBus.subscribe(ActorSentEvent, _on_sent)
	EventBus.subscribe(TreasureTakenEvent, _on_taken)
	EventBus.subscribe(RuinChangedEvent, _on_changed)
	EventBus.subscribe(RuinLeftEvent, _on_left)


func _exit_tree() -> void:
	EventBus.unsubscribe(MapGeneratedEvent, _on_map_generated)
	EventBus.unsubscribe(RuinDugEvent, _on_dug)
	EventBus.unsubscribe(ActorSentEvent, _on_sent)
	EventBus.unsubscribe(TreasureTakenEvent, _on_taken)
	EventBus.unsubscribe(RuinChangedEvent, _on_changed)
	EventBus.unsubscribe(RuinLeftEvent, _on_left)


func _physics_process(delta: float) -> void:
	RuinsModule.run_ruins.handle(delta)
	_show_taking(delta)
	var ruin := RuinsModule.find_ruin.handle(explorer.explorer_id)
	var is_near := ruin != null and ActorsModule.get_position.handle(explorer.explorer_id).distance_to(ruin.way_out) < NEAR_EXIT
	_exit_sign.visible = is_near
	if touch != null:
		touch.offer(&"camp", ruin == null)
	if is_near:
		_exit_sign.text = exit_words(ruin)
		_exit_sign.reset_size()
		_exit_sign.position = IsoProjection.to_screen(ruin.way_out) - Vector2(_exit_sign.size.x / 2, 96)


## Antes de salir se sabe qué se lleva y que no se vuelve.
static func exit_words(ruin: RuinData) -> String:
	if ruin.carried.is_empty():
		return "Salida"
	var names := ruin.carried.map(func(treasure: TreasureData) -> String: return treasure.type.display_name)
	return "Salir con %s\nLa entrada se va a venir abajo" % " y ".join(names)


func _on_map_generated(event: MapGeneratedEvent) -> void:
	for view: RuinView in _views.values():
		remove_child(view)
		view.queue_free()
	_views.clear()
	RuinsModule.dig_ruins.handle(event.map, types)


func _on_dug(event: RuinDugEvent) -> void:
	var view := RuinView.new()
	view.ruin = event.ruin
	view.pictures = pictures
	view.rubble = rubble
	_views[event.ruin] = view
	add_child(view)


func _on_sent(event: ActorSentEvent) -> void:
	if event.actor_id != explorer.explorer_id:
		return
	curtain.show()
	curtain.modulate.a = 1
	var tween := curtain.create_tween()
	tween.tween_interval(0.1)
	tween.tween_property(curtain, "modulate:a", 0.0, FADE)
	tween.tween_callback(curtain.hide)


func _on_taken(event: TreasureTakenEvent) -> void:
	_views[event.ruin].show_taken(event.treasure)
	_taking = event.treasure
	_took = 0
	hazards.shake(SHAKES + 2 * event.ruin.awake)
	_shed_dust(event.treasure.position, 40)
	notice.tell("Tenés " + event.treasure.type.display_name, "Es tuya cuando salgas de acá. Algo se movió en la ruina", Ink.GREEN)


# Ya es suyo desde que apretó: es solo dibujo, y si sale caminando se corta
func _show_taking(delta: float) -> void:
	if _taking == null:
		return
	_took += delta / TAKES
	if _took >= 1 or not explorer.velocity.is_zero_approx():
		_taking = null
		explorer.stop_working()
		return
	explorer.work(_taking.type.gesture, _taking.position - IsoProjection.to_world(explorer.global_position), _took)


func _on_changed(event: RuinChangedEvent) -> void:
	_views[event.ruin].change(event.position, event.is_open)
	hazards.shake(FALLS)
	_shed_dust(event.position, 60)
	_shed_dust(ActorsModule.get_position.handle(explorer.explorer_id), 30)


func _on_left(event: RuinLeftEvent) -> void:
	for treasure in event.ruin.treasures:
		_views[event.ruin].show_taken(treasure)
	if event.was_thrown_out:
		notice.tell("Saliste a la rastra", "Lo que habías sacado quedó adentro", Ink.RED)
	elif event.ruin.awake > 0 and not (event.resources.is_empty() and event.cards.is_empty()):
		hazards.shake(FALLS)
		notice.tell("Saliste con lo tuyo", "La entrada se vino abajo atrás tuyo", Ink.GREEN)


# Cae del techo
func _shed_dust(place: Vector2, amount: int) -> void:
	var dust := CPUParticles2D.new()
	dust.amount = amount
	dust.lifetime = 1.1
	dust.one_shot = true
	dust.explosiveness = 0.55
	dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	dust.emission_rect_extents = Vector2(90, 30)
	dust.direction = Vector2.DOWN
	dust.spread = 12
	dust.gravity = Vector2(0, 160)
	dust.initial_velocity_min = 20
	dust.initial_velocity_max = 60
	dust.scale_amount_min = 2
	dust.scale_amount_max = 4
	dust.color = DUST
	dust.position = IsoProjection.to_screen(place) + Vector2.UP * 80
	dust.z_index = 1
	dust.finished.connect(dust.queue_free)
	add_child(dust)
	dust.emitting = true
