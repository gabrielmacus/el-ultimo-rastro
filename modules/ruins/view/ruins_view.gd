class_name RuinsView
extends Node2D
## Las ruinas en pantalla: arma cada una por dentro, hace correr lo que pasa ahí y cuenta con temblores, polvo y piedras cuánto se
## despertó.

const FADE := 0.55          # segundos
const SHAKES := 7.0         # píxeles
const FALLS := 11.0
const NEAR_EXIT := 3.2      # metros
const SIGN_UP := 124.0      # píxeles del piso al cartel: arriba de la puerta
const TAKES := 0.7           # segundos que se lo ve sacando algo
const PUSHES := &"reach"      # el movimiento de bajar una palanca o empujar la columna
const GRINDS := 2.2          # píxeles que tiembla mientras se cierran las paredes
const SEES_SLEEPERS := 2.5   # metros alrededor de la sala donde duermen
const COLLAPSES := 4.5       # píxeles que tiembla mientras se cae
const DUST_EVERY := 1.6      # segundos
const THUD := 14.0           # píxeles que sacude la sala al frenarse de golpe
const LOOKS_AT := 0.55       # segundos que la cámara se queda mirando cada cosa
const WAKES := Color(1.0, 0.55, 0.35)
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

var _gesture := &""          # lo que se lo ve hacer con las manos, y dónde
var _hands_at: Vector2       # metros
var _knows_of_sleepers := false
var _has_seen_closing := false
var _dust_in := 0.0
var _took := 0.0            # de 0 a 1
var _views: Dictionary[RuinData, RuinView] = {}

@onready var _exit_sign: Label = $ExitSign


func _ready() -> void:
	_exit_sign.hide()
	curtain.hide()
	targets.describe(OfferTreasuresHandler.KIND, func(id: int) -> TargetText:
		var treasure := RuinsModule.find_ruin.treasure(id)
		return null if treasure == null or treasure.is_taken else TargetText.new(treasure.type.verb))
	targets.describe(OfferMechanismsHandler.KIND, _describe_mechanism)
	EventBus.subscribe(RuinCollapsingEvent, _on_collapsing)
	EventBus.subscribe(ChamberClosedEvent, _on_chamber_closed)
	EventBus.subscribe(ChamberFreedEvent, _on_chamber_freed)
	EventBus.subscribe(MechanismUsedEvent, _on_mechanism_used)
	EventBus.subscribe(MapGeneratedEvent, _on_map_generated)
	EventBus.subscribe(RuinDugEvent, _on_dug)
	EventBus.subscribe(ActorSentEvent, _on_sent)
	EventBus.subscribe(TreasureTakenEvent, _on_taken)
	EventBus.subscribe(BelongingsFoundEvent, _on_belongings_found)
	EventBus.subscribe(RuinChangedEvent, _on_changed)
	EventBus.subscribe(RuinLeftEvent, _on_left)


func _exit_tree() -> void:
	EventBus.unsubscribe(RuinCollapsingEvent, _on_collapsing)
	EventBus.unsubscribe(ChamberClosedEvent, _on_chamber_closed)
	EventBus.unsubscribe(ChamberFreedEvent, _on_chamber_freed)
	EventBus.unsubscribe(MechanismUsedEvent, _on_mechanism_used)
	EventBus.unsubscribe(MapGeneratedEvent, _on_map_generated)
	EventBus.unsubscribe(RuinDugEvent, _on_dug)
	EventBus.unsubscribe(ActorSentEvent, _on_sent)
	EventBus.unsubscribe(TreasureTakenEvent, _on_taken)
	EventBus.unsubscribe(BelongingsFoundEvent, _on_belongings_found)
	EventBus.unsubscribe(RuinChangedEvent, _on_changed)
	EventBus.unsubscribe(RuinLeftEvent, _on_left)


func _physics_process(delta: float) -> void:
	RuinsModule.run_ruins.handle(delta)
	RuinsModule.run_chamber.handle(delta)
	RuinsModule.run_collapse.handle(delta)
	RuinsModule.keep_watch.handle()
	_show_taking(delta)
	var ruin := RuinsModule.find_ruin.handle(explorer.explorer_id)
	var is_near := ruin != null and ActorsModule.get_position.handle(explorer.explorer_id).distance_to(ruin.way_out) < NEAR_EXIT
	_exit_sign.visible = is_near and not ruin.carried.is_empty()   # si no, alcanza con ver la puerta
	if ruin != null and ruin.chamber != null and ruin.chamber.state == ChamberData.State.CLOSING:
		_grind(ruin.chamber, delta)
	if ruin != null and not _knows_of_sleepers and ruin.collapse == null:
		_warn_of_sleepers(ruin)
	if ruin != null and ruin.collapse != null:
		_rain_dust(delta)
	if touch != null:
		touch.offer(&"camp", ruin == null)
	if _exit_sign.visible:
		_exit_sign.text = exit_words(ruin)
		_exit_sign.reset_size()
		_exit_sign.position = IsoProjection.to_screen(ruin.way_out) - Vector2(_exit_sign.size.x / 2, SIGN_UP + _exit_sign.size.y)


## Antes de salir se sabe qué se lleva y que no se vuelve.
static func exit_words(ruin: RuinData) -> String:
	var names := ruin.carried.map(func(treasure: TreasureData) -> String: return treasure.type.display_name)
	return "Salir con %s\nLa entrada se va a venir abajo" % " y ".join(names)


func _on_map_generated(event: MapGeneratedEvent) -> void:
	for view: RuinView in _views.values():
		remove_child(view)
		view.queue_free()
	_views.clear()
	_has_seen_closing = false
	RuinsModule.dig_ruins.handle(event.map, types)


func _on_dug(event: RuinDugEvent) -> void:
	var view := RuinView.new()
	view.ruin = event.ruin
	view.pictures = pictures
	view.rubble = rubble
	view.explorer = explorer
	_views[event.ruin] = view
	add_child(view)
	var mural := view.find_child(RoomDressing.MURAL, true, false) as Node2D
	if event.ruin.type.mural != null and mural != null:
		var spot: Vector2 = mural.get_meta(&"foot")
		TargetView.show_as(OfferPlacesHandler.KIND, PlacesModule.add_place.handle(event.ruin.type.mural, spot), mural)
	if event.ruin.type.passage != null:
		var tunnel := RootTunnel.new()
		tunnel.ruin = event.ruin
		view.add_child(tunnel)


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
	_use_hands(event.treasure.type.gesture, event.treasure.position)
	hazards.shake(SHAKES + 2 * event.ruin.awake)
	_shed_dust(event.treasure.position, 40)
	if event.ruin.collapse == null:
		notice.tell("Tenés " + event.treasure.type.display_name, "Es tuya cuando salgas de acá. Algo se movió en la ruina", Ink.GREEN)


# No es de la ruina: queda todo como estaba, y es suyo desde ya
func _on_belongings_found(event: BelongingsFoundEvent) -> void:
	for ruin in _views:
		if event.treasure in ruin.treasures:
			_views[ruin].show_taken(event.treasure)
	_use_hands(event.treasure.type.gesture, event.treasure.position)
	var names := event.treasure.type.cards.map(func(card: CardType) -> String: return card.display_name)
	if not names.is_empty():
		notice.tell("Encontraste: " + ", ".join(names), "Está en tus cartas", Ink.GREEN)


func _use_hands(gesture: StringName, place: Vector2) -> void:
	_gesture = gesture
	_hands_at = place
	_took = 0


static func _describe_mechanism(id: int) -> TargetText:
	var mechanism := RuinsModule.find_ruin.mechanism(id)
	if mechanism == null:
		return null
	if mechanism.is_column():
		return TargetText.new("Empujar la columna rota")
	return TargetText.new("Bajar la palanca: " + (
		mechanism.word.meaning.display_name.to_lower() if LanguageModule.knows_word.handle(mechanism.word) else "no entendés el signo"))


# Tiembla y cae polvo de donde avanzan
func _grind(chamber: ChamberData, delta: float) -> void:
	hazards.shake(GRINDS)
	_dust_in -= delta
	if _dust_in > 0:
		return
	_dust_in = DUST_EVERY / chamber.hurry
	for side: int in [-1, 1]:
		_shed_dust(chamber.center + chamber.across * side * chamber.half, 14)


# La primera vez que ve a uno durmiendo, cómo se pasa sin despertarlo
func _warn_of_sleepers(ruin: RuinData) -> void:
	for dweller in ruin.dwellers:
		if dweller.type.hears > 0 and ruin.rooms[RuinPlan.Room.LOOSE].grow(SEES_SLEEPERS).has_point(IsoProjection.to_world(explorer.global_position)):
			_knows_of_sleepers = true
			notice.warn("Están dormidos", "Despacio no te oyen: " + ("mové apenas la palanca" if TouchControls.is_used() else "mantené Shift al caminar"), Ink.RED)
			return


func _rain_dust(delta: float) -> void:
	hazards.shake(COLLAPSES)
	_dust_in -= delta
	if _dust_in <= 0:
		_dust_in = DUST_EVERY / 4
		_shed_dust(IsoProjection.to_world(explorer.global_position) + Vector2(randf_range(-4, 4), randf_range(-4, 4)), 10)


func _on_collapsing(event: RuinCollapsingEvent) -> void:
	_dust_in = 0
	_views[event.ruin].collapse()
	_look_at(_what_the_collapse_does(event.ruin))


# Lo que se cayó, quién despertó y por dónde se sale ahora
func _what_the_collapse_does(ruin: RuinData) -> PackedVector2Array:
	var places := PackedVector2Array()
	var fallen := ruin.halls[RuinPlan.Hall.OUT].ends
	places.append((fallen[0] + fallen[1]) / 2)
	for dweller in ruin.dwellers:
		if dweller.is_guardian():
			places.append(ActorsModule.get_position.handle(dweller.id))
			_light_up(places[-1])
	places.append(ruin.halls[RuinPlan.Hall.FAR].ends[0])
	return places


# Para que se vea a quien despierta aunque esté en lo oscuro
func _light_up(place: Vector2) -> void:
	var light := RuinView.glow(IsoProjection.to_screen(place) + Vector2.UP * 24, 1.1, WAKES, 1.3)
	add_child(light)
	var tween := light.create_tween()   # en pausa espera: se apaga cuando el juego sigue
	tween.tween_property(light, "energy", 0.0, 1.5)
	tween.tween_callback(light.queue_free)


# El juego se frena un momento y la cámara va a mirar
func _look_at(places: PackedVector2Array, moves: Node = null) -> void:
	var moment := CameraMoment.new()
	moment.camera = explorer.get_node("Camera")
	moment.moves = moves
	add_child(moment)
	moment.look(places, LOOKS_AT)


# La primera vez se ve qué se mueve y con qué se lo puede frenar
func _on_chamber_closed(event: ChamberClosedEvent) -> void:
	_dust_in = 0
	hazards.shake(SHAKES)
	if _has_seen_closing:
		return
	_has_seen_closing = true
	var chamber := event.ruin.chamber
	var back := -1 if chamber.across.dot(Vector2.ONE) > 0 else 1   # la que se ve de frente
	_look_at([chamber.center + chamber.across * back * chamber.half, chamber.mechanisms[0].position, chamber.column().position], _views[event.ruin].chamber_view)


# Un golpe seco y polvo de las dos: se frenaron
func _on_chamber_freed(event: ChamberFreedEvent) -> void:
	var chamber := event.ruin.chamber
	hazards.shake(THUD)
	for side: int in [-1, 1]:
		_shed_dust(chamber.center + chamber.across * side * chamber.half, 50)


func _on_mechanism_used(event: MechanismUsedEvent) -> void:
	_use_hands(PUSHES, event.mechanism.position)
	hazards.shake(SHAKES)
	if event.mechanism.is_column():
		_shed_dust(event.ruin.chamber.center, 50)
	elif not event.mechanism.is_right:   # pegan un tirón, y desde ahí vienen más rápido
		hazards.shake(THUD)
		for side: int in [-1, 1]:
			_shed_dust(event.ruin.chamber.center + event.ruin.chamber.across * side * event.ruin.chamber.half, 30)


# Ya es suyo desde que apretó: es solo dibujo, y si sale caminando se corta
func _show_taking(delta: float) -> void:
	if _gesture == &"":
		return
	_took += delta / TAKES
	if _took >= 1 or not explorer.velocity.is_zero_approx():
		_gesture = &""
		explorer.stop_working()
		return
	explorer.work(_gesture, _hands_at - IsoProjection.to_world(explorer.global_position), _took)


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
