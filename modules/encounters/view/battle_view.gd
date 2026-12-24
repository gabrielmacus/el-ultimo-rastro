class_name BattleView
extends Control
## La escena de pelea. Las reglas resuelven cada jugada de una vez y avisan por eventos; acá se ponen en fila y se
## muestran de a uno, con su animación. No decide nada.

signal closed
## Una carta sale de la mano.
signal card_thrown
## Se empieza a ver lo que contó este evento. Las reglas ya lo resolvieron hace rato: para acompañar lo que se ve, como
## el sonido, hay que escuchar esto y no el `EventBus`. `hits_in`: segundos hasta el cuadro del golpe, según su dibujo.
signal shown(event: GameEvent, hits_in: float)

const PATCH: Texture2D = preload("res://modules/encounters/view/patch.png")
const HURT := Color("ff6b57")
const HEALED := Color("8cf29a")
const INFECTION := Color("7dff6a")
## Con varios, cada uno tiene su lugar y pasa al frente cuando le toca.
const CROWD_CENTER := 270.0   # desde el medio de la pantalla
const CROWD_WIDTH := 580.0
const CROWD_FEET := -316.0
## Si uno ataca a otro, el atacado se para acá, adelante del explorador.
const DUEL_SPOT := Vector2(-110, -205)
## Con un compañero, él espera un paso atrás del explorador. El que actúa, o al que le pegan, pasa adelante.
const LEAD_SPOT := Vector2(-236, -212)
const REAR_SPOT := Vector2(-440, -290)
const REAR_SCALE := 0.85
const BY_THE_FIRE := 0.72    # cuánto aclaran los fuegos una pelea bajo tierra
const PATCH_REACH := 230.0   # del medio de la tierra dibujada a su borde
const PAIR_WIDTH := 205.0
const BEHIND := Color(0.55, 0.6, 0.55)
const READING_TIME := 0.7   # segundos
const LEARNING_TIME := 2.2   # para leer entera una regla recién descubierta

## Lo que da la planta.
@export var underground_picture: Texture2D   # el fondo de una pelea adentro de una ruina
@export var gift: CardType
@export var panel_scene: PackedScene
## Con cuál se pinta lo que hace el veneno.
@export var poison: StatusType

var animal_scenes: Dictionary[AnimalType, PackedScene] = {}
var light := Color.WHITE
var is_underground := false   # la pelea es adentro de una ruina
## Los que ya tienen dibujo, y el explorador. Se usan solo si lo tienen todos los de esta pelea: no se mezclan.
var drawn_scenes: Dictionary[AnimalType, PackedScene] = {}
var drawn_explorer: PackedScene
var minutes_since_dawn := DayData.MINUTES_PER_DAY / 6

var _animals: Dictionary[int, FighterView] = {}
var _panels: Dictionary[int, FoePanel] = {}
var _homes: Dictionary[int, Vector2] = {}   # dónde espera cada uno
var _sizes: Dictionary[int, Vector2] = {}   # su tamaño cuando está al frente
var _crowd_scale := 1.0
var _front := 0   # quién está al frente, si son varios
var _facing := 0   # contra quién va el del frente, si no es el explorador
var _ally: FighterView   # null = pelea solo
var _ally_id := 0
var _ally_name: String
var _my_panel: FoePanel   # para elegirse a uno mismo
var _leader := 0   # quién de los dos está adelante; 0 = el explorador
var _picking: CardData   # la carta a la que le falta contra quién, o para quién
var _explorer_id: int
var _steps: Array[Callable] = []
var _is_showing := true   # hasta begin()
var _was_countered := false   # la animación del animal ya muestra el golpe
var _learned: CardType   # la carta que se acaba de entender
var _infection := 0   # cuánto avanzó en quien pelea
var _is_swapping := false   # la carta que se elija se cambia, no se juega
var _gestures: Dictionary[int, StringName] = {}   # la animación de lo que se ve venir
var _lost_poses: Dictionary[int, StringName] = {}

@onready var _scenery: Control = $Scenery
@onready var _stage: Control = $Scenery/Stage
@onready var _explorer: FighterView = $Scenery/Stage/Explorer
@onready var _spot: Marker2D = $Scenery/Stage/AnimalSpot
@onready var _panels_place: Control = $Panels
@onready var _explorer_box: StatusBox = $ExplorerBox
@onready var _message: Control = $Message
@onready var _message_label: Label = $Message/Label
@onready var _continue: Button = $Continue
@onready var _flash: ColorRect = $Flash
@onready var _achievement: Label = $Achievement
@onready var _reward: RewardView = $Reward
@onready var _hand: HandView = $Hand
@onready var _actions: Control = $Actions
@onready var _plays: Label = $Actions/Plays
@onready var _end_turn: Button = $Actions/EndTurn
@onready var _swap: Button = $Actions/Swap
@onready var _flee: Button = $Actions/Flee
@onready var _veil: ColorRect = $Veil
@onready var _voice: Label = $Veil/Voice
@onready var _listen: Button = $Actions/Listen
@onready var _backdrop: Control = $Scenery/Backdrop
@onready var _drawn_backdrop: TextureRect = $Scenery/DrawnBackdrop


func _ready() -> void:
	var encounter := EncountersModule.get_encounter.handle()
	_explorer_id = encounter.explorer_id
	_draw_if_everyone_is_drawn(encounter)
	if is_underground:
		_go_underground()
	for foe in encounter.foes:
		_put_animal(foe, _animals.size(), encounter.foes.size())
	if encounter.ally != null:
		_put_ally(encounter.ally)
	# Nunca del todo a oscuras: hay que ver qué va a hacer
	_scenery.modulate = light.lerp(Color.WHITE, BY_THE_FIRE if is_underground else 0.35)
	_explorer_box.open("Vos", _health(_explorer_id), HealthModule.get_maximum.handle(_explorer_id))
	_flee.text = "Huir (%s)" % GameTime.duration(FleeHandler.MINUTES)
	if TouchControls.is_used():   # sin mouse no hay ayuda al pasar por encima
		_flee.text += "\nRecibís un golpe"
	_flee.tooltip_text = "Les das la espalda: el que pega más fuerte te alcanza, y después escapás"
	_hand.explorer_id = _explorer_id
	_listen.tooltip_text = CardText.in_full(gift, CardsModule.knows_rule.handle(_explorer_id, gift))
	_infection = InfectionModule.get_infection.handle(_explorer_id)
	_explorer.show_infection(_infection)
	_say("¡Te enfrentás a %s!" % " y ".join(encounter.foes.map(
		func(foe: FoeData) -> String: return "un " + foe.type.display_name.to_lower()))
		+ ("" if _ally == null else " Un %s pelea a tu lado." % _ally_name))
	_hand.chosen.connect(_on_card_chosen)
	_end_turn.pressed.connect(_on_end_turn_pressed)
	_swap.pressed.connect(_on_swap_pressed)
	_flee.pressed.connect(_on_flee_pressed)
	_listen.pressed.connect(_on_listen_pressed)
	_continue.pressed.connect(_on_continue_pressed)
	EventBus.subscribe(TurnStartedEvent, _on_turn_started)
	EventBus.subscribe(CardPlayedEvent, _on_card_played)
	EventBus.subscribe(RuleLearnedEvent, _on_rule_learned)
	EventBus.subscribe(CardSwappedEvent, _on_card_swapped)
	EventBus.subscribe(ActorHurtEvent, _on_hurt)
	EventBus.subscribe(StatusLeftEvent, _on_status_left)
	EventBus.subscribe(StatusResistedEvent, _on_status_resisted)
	EventBus.subscribe(ActorHealedEvent, _on_healed)
	EventBus.subscribe(AnimalActedEvent, _on_animal_acted)
	EventBus.subscribe(AnimalFellEvent, _on_animal_fell)
	EventBus.subscribe(AllyFellEvent, _on_ally_fell)
	EventBus.subscribe(EncounterEndedEvent, _on_ended)
	EventBus.subscribe(InfectionSpreadEvent, _on_infection_spread)
	EventBus.subscribe(PlantSpokeEvent, _on_plant_spoke)


func _exit_tree() -> void:
	EventBus.unsubscribe(TurnStartedEvent, _on_turn_started)
	EventBus.unsubscribe(CardPlayedEvent, _on_card_played)
	EventBus.unsubscribe(RuleLearnedEvent, _on_rule_learned)
	EventBus.unsubscribe(CardSwappedEvent, _on_card_swapped)
	EventBus.unsubscribe(ActorHurtEvent, _on_hurt)
	EventBus.unsubscribe(StatusLeftEvent, _on_status_left)
	EventBus.unsubscribe(StatusResistedEvent, _on_status_resisted)
	EventBus.unsubscribe(ActorHealedEvent, _on_healed)
	EventBus.unsubscribe(AnimalActedEvent, _on_animal_acted)
	EventBus.unsubscribe(AnimalFellEvent, _on_animal_fell)
	EventBus.unsubscribe(AllyFellEvent, _on_ally_fell)
	EventBus.unsubscribe(EncounterEndedEvent, _on_ended)
	EventBus.unsubscribe(InfectionSpreadEvent, _on_infection_spread)
	EventBus.unsubscribe(PlantSpokeEvent, _on_plant_spoke)


## Se abrió con el primer turno ya anunciado: mientras tanto se traían los dibujos.
func catch_up() -> void:
	_add(_show_turn)


## La pantalla ya se destapó: se muestra lo que haya en la fila.
func begin() -> void:
	await _wait(READING_TIME)
	_show_steps()


func _go_underground() -> void:
	_drawn_backdrop.texture = underground_picture
	_drawn_backdrop.show()
	_backdrop.hide()


func _draw_if_everyone_is_drawn(encounter: EncounterData) -> void:
	var everyone: Array[FoeData] = encounter.foes.duplicate()
	if encounter.ally != null:
		everyone.append(encounter.ally)
	if drawn_explorer == null or not everyone.all(func(foe: FoeData) -> bool: return drawn_scenes.has(foe.type)):
		return
	animal_scenes = drawn_scenes
	var place := _explorer.position
	_explorer.free()
	_explorer = drawn_explorer.instantiate()
	_explorer.name = "Explorer"
	_explorer.position = place
	_stage.add_child(_explorer)
	_explorer.light_from(minutes_since_dawn)
	_drawn_backdrop.show()
	_backdrop.hide()   # queda tapado: no hace falta pintarlo
	if encounter.foes.size() > 1:
		_add_patch(Vector2(CROWD_CENTER, CROWD_FEET), Vector2((CROWD_WIDTH / 2 + 30) / PATCH_REACH, 1.1))
	if encounter.ally != null:
		_add_patch(REAR_SPOT, Vector2(0.7, 0.75))


## La tierra donde para alguien, si no alcanza con la que trae el fondo.
func _add_patch(place: Vector2, size_there: Vector2) -> void:
	if is_underground:
		return   # ahí el piso es de piedra
	var patch := Sprite2D.new()
	patch.texture = PATCH
	patch.position = _stage.position + place
	patch.scale = size_there
	_scenery.add_child(patch)
	_scenery.move_child(patch, _stage.get_index())


func _put_animal(foe: FoeData, index: int, count: int) -> void:
	var animal: FighterView = animal_scenes[foe.type].instantiate()
	var panel: FoePanel = panel_scene.instantiate()
	_animals[foe.id] = animal
	_panels[foe.id] = panel
	_sizes[foe.id] = animal.scale
	_homes[foe.id] = _spot.position
	_lost_poses[foe.id] = &"scared"
	_panels_place.add_child(panel)
	panel.box.open(foe.type.display_name, _health(foe.id), HealthModule.get_maximum.handle(foe.id))
	panel.chosen.connect(_on_foe_chosen.bind(foe.id))
	if count > 1:
		var width := CROWD_WIDTH / count
		var x := CROWD_CENTER + (index - (count - 1) / 2.0) * width
		_homes[foe.id] = Vector2(x, CROWD_FEET)
		_crowd_scale = 1.55 / count
		panel.stand_over(_stage.position.x + x, width - 12)
	else:
		panel.stand_over(_stage.position.x + _spot.position.x, 300, true)
	animal.position = _homes[foe.id]
	animal.scale = _sizes[foe.id] * _crowd_scale
	_stage.add_child(animal)
	animal.light_from(minutes_since_dawn)
	_stage.move_child(animal, 0)
	var way := _spot.position - _explorer.position
	animal.ground_slope = way.y / way.x
	_explorer.ground_slope = way.y / way.x


## Se para de espaldas al jugador, igual que el explorador: es el mismo dibujo que en contra, dado vuelta.
func _put_ally(ally: FoeData) -> void:
	_ally = animal_scenes[ally.type].instantiate()
	_ally_id = ally.id
	_ally_name = ally.type.display_name.to_lower()
	_explorer.position = LEAD_SPOT
	_ally.position = REAR_SPOT
	_ally.scale *= Vector2(-REAR_SCALE, REAR_SCALE)
	_stage.add_child(_ally)
	_ally.light_from(minutes_since_dawn)
	_stage.move_child(_ally, 0)
	var way := _spot.position - LEAD_SPOT
	_explorer.ground_slope = way.y / way.x
	_ally.ground_slope = -way.y / way.x
	var panel: FoePanel = panel_scene.instantiate()
	_panels[_ally_id] = panel
	_panels_place.add_child(panel)
	panel.box.open(ally.type.display_name, _health(_ally_id), HealthModule.get_maximum.handle(_ally_id))
	panel.stand_over(_stage.position.x + REAR_SPOT.x, PAIR_WIDTH)
	panel.chosen.connect(_on_foe_chosen.bind(_ally_id))
	_my_panel = panel_scene.instantiate()
	_panels_place.add_child(_my_panel)
	_my_panel.stand_as_target(Rect2(
		_stage.position + LEAD_SPOT - Vector2(PAIR_WIDTH / 2 - 8, 250), Vector2(PAIR_WIDTH - 16, 240)))
	_my_panel.chosen.connect(_on_foe_chosen.bind(0))


## Cambian de lugar. Con 0, adelante va el explorador.
func _lead(id: int) -> void:
	if _ally == null or id == _leader:
		return
	_leader = id
	await _explorer.settle()
	await _ally.settle()
	var is_ally := id == _ally_id
	var apart := LEAD_SPOT.distance_to(REAR_SPOT)
	var time := maxf(_ally.step_time(apart), _explorer.step_time(apart))
	var tween := _moving(time)
	tween.tween_property(_ally, "position", LEAD_SPOT if is_ally else REAR_SPOT, time)
	tween.tween_property(_explorer, "position", REAR_SPOT if is_ally else LEAD_SPOT, time)
	# El de adelante se ve en su tamaño y el de atrás, un poco más chico
	var ally_size := _ally.scale.abs() * (1 / REAR_SCALE if is_ally else REAR_SCALE)
	tween.tween_property(_ally, "scale", ally_size * Vector2(-1, 1), time)
	tween.tween_property(_explorer, "scale", _explorer.scale * (REAR_SCALE if is_ally else 1 / REAR_SCALE), time)
	tween.tween_property(_explorer, "modulate", BEHIND if is_ally else Color.WHITE, time)
	_stage.move_child(_ally if is_ally else _explorer, -1)
	await tween.finished


## El que actúa, o contra el que se actúa, pasa al frente. Con 0, cada uno vuelve a su lugar.
func _step_up(id: int, against_id := 0) -> void:
	var is_there := id == _front or (id == _facing and id != 0)
	if _crowd_scale == 1.0 or (is_there and against_id in [0, _facing]):
		return
	_front = id
	_facing = against_id
	# Antes de crear el movimiento: si espera a mitad de camino, ya no sirve y la pelea queda trabada
	for animal: FighterView in _animals.values():
		await animal.settle()
	var places: Dictionary[int, Vector2] = {}
	var time := 0.0
	for other in _animals:
		places[other] = _spot.position if other == id else DUEL_SPOT if other == against_id and against_id != 0 else _homes[other]
		time = maxf(time, _animals[other].step_time(_animals[other].position.distance_to(places[other])))
	var tween := _moving(time)
	for other in _animals:
		var animal := _animals[other]
		var is_front := other == id or (other == against_id and against_id != 0)
		# El atacado mira al que viene
		animal.scale.x = absf(animal.scale.x) * (-1.0 if is_front and other != id else 1.0)
		tween.tween_property(animal, "position", places[other], time)
		tween.tween_property(animal, "scale", _sizes[other] * (1.0 if is_front else _crowd_scale) * Vector2(signf(animal.scale.x), 1), time)
		tween.tween_property(animal, "modulate", Color.WHITE if is_front or id == 0 else BEHIND, time)
		if is_front:
			_stage.move_child(animal, -1)
	tween.tween_property(_explorer, "modulate", BEHIND if against_id != 0 else Color.WHITE, time)
	await tween.finished


# Las provisorias frenan de a poco; quien corre va parejo, con su tranco
func _moving(time: float) -> Tween:
	var tween := create_tween().set_parallel()
	if time <= FighterView.STEP_TIME:
		tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	return tween


## Hace lo suyo, y se avisa cuánto falta para el golpe. Vuelve cuando llega.
func _act_out(fighter: FighterView, animation: StringName, color: Color, event: GameEvent) -> void:
	shown.emit(event, fighter.time_to_hit(animation))
	await fighter.act(animation, color)


# --- Lo que elige el jugador ---

func _on_card_chosen(card: CardData) -> void:
	if _is_showing:
		return
	if _is_swapping:
		EncountersModule.swap_card.handle(card)
	elif card.type.needs_target() and _animals.size() > 1:
		_pick_target(card)
	elif _ally != null and not card.type.attacks():
		_pick_friend(card)
	else:
		EncountersModule.play_card.handle(card)


## Falta decir contra quién va. Elegir otra carta también vale.
func _pick_target(card: CardData) -> void:
	_picking = card
	_plays.text = "%s: ¿contra quién?" % card.type.display_name
	_set_choosable(_animals.keys())


## Falta decir para quién es: uno mismo o el compañero.
func _pick_friend(card: CardData) -> void:
	_picking = card
	_plays.text = "%s: ¿para quién?" % card.type.display_name
	_set_choosable([_ally_id])
	_my_panel.set_choosable(true)


func _set_choosable(ids: Array[int]) -> void:
	for id in _panels:
		_panels[id].set_choosable(id in ids)
	if _my_panel != null:
		_my_panel.set_choosable(false)


func _on_foe_chosen(id: int) -> void:
	if not _is_showing and _picking != null:
		EncountersModule.play_card.handle(_picking, id)


# Otra vez el mismo botón: se arrepintió
func _on_swap_pressed() -> void:
	if not _is_showing:
		_set_swapping(not _is_swapping)


func _on_end_turn_pressed() -> void:
	if not _is_showing:
		EncountersModule.end_turn.handle()


func _on_flee_pressed() -> void:
	if not _is_showing:
		EncountersModule.flee.handle()


func _on_listen_pressed() -> void:
	if not _is_showing:
		InfectionModule.listen.handle(_explorer_id, gift)


func _on_continue_pressed() -> void:
	_continue.disabled = true
	closed.emit()


# --- Lo que pasó: cada evento es un paso de la fila ---

func _on_turn_started(_event: TurnStartedEvent) -> void:
	_add(_show_turn)


## Llega antes que la carta: la fila la muestra después.
func _on_rule_learned(event: RuleLearnedEvent) -> void:
	_learned = event.type


func _on_card_played(event: CardPlayedEvent) -> void:
	_add(_show_card.bind(event))


func _on_card_swapped(event: CardSwappedEvent) -> void:
	_add(_show_swap.bind(event))


func _on_hurt(event: ActorHurtEvent) -> void:
	# La vida se lee ahora: cuando le toque mostrarse, puede haber cambiado otra vez
	_add(_show_hurt.bind(event, _health(event.actor_id)))


func _on_status_left(event: StatusLeftEvent) -> void:
	_add(_show_status.bind(event))


func _on_status_resisted(event: StatusResistedEvent) -> void:
	_add(_show_resisted.bind(event))


func _on_healed(event: ActorHealedEvent) -> void:
	_add(_show_healed.bind(event, _health(event.actor_id)))


func _on_animal_acted(event: AnimalActedEvent) -> void:
	_add(_show_animal_act.bind(event))


func _on_animal_fell(event: AnimalFellEvent) -> void:
	_add(_show_fall.bind(event))


func _on_ally_fell(_event: AllyFellEvent) -> void:
	_add(_show_ally_fall)


func _on_ended(event: EncounterEndedEvent) -> void:
	_add(_show_ending.bind(event))


func _on_plant_spoke(_event: PlantSpokeEvent) -> void:
	_add(_show_voice.bind(PlantVoice.TEMPTATION))


func _on_infection_spread(event: InfectionSpreadEvent) -> void:
	_add(_show_infection.bind(event, _health(event.explorer_id), HealthModule.get_maximum.handle(event.explorer_id)))


func _add(step: Callable) -> void:
	_steps.append(step)
	if not _is_showing:
		_show_steps()


func _show_steps() -> void:
	_is_showing = true
	_actions.hide()
	for panel: FoePanel in _panels.values():
		panel.box.show_note("")
	_set_choosable([])
	while not _steps.is_empty():
		var step: Callable = _steps.pop_front()
		await step.call()
	await _settle()
	_is_showing = false
	var encounter := EncountersModule.get_encounter.handle()
	if encounter != null:
		_let_choose(encounter)


func _settle() -> void:
	await _explorer.settle()
	if _ally != null:
		await _ally.settle()
	for animal: FighterView in _animals.values():
		await animal.settle()


func _show_turn() -> void:
	for card in CardsModule.get_cards.handle(_explorer_id):
		if card.is_worn_out() and card.type.held not in _explorer.blunt:
			_explorer.blunt.append(card.type.held)
	var encounter := EncountersModule.get_encounter.handle()
	if encounter != null:
		_hand.deal(encounter.hand)


func _show_swap(event: CardSwappedEvent) -> void:
	await _hand.put_away(event.card)
	_show_turn()


func _show_card(event: CardPlayedEvent) -> void:
	var card := event.card
	_say("Jugaste %s%s." % [card.type.display_name, "" if event.for_id == 0 else " para el " + _ally_name])
	card_thrown.emit()
	await _hand.throw(card)
	await _lead(0)
	_was_countered = false
	if event.target_id != 0:
		await _step_up(event.target_id)
	if event.is_counter:
		await _show_counter(event)
		return
	await _explorer.settle()
	_explorer.holding = card.type.held
	if not event.was_worn:   # el último golpe con filo todavía lo tiene
		_explorer.blunt.erase(card.type.held)
	if card.type.reaches_all:
		await _show_to_all(event)
		return
	_explorer.rival = _animals.get(event.target_id)
	await _act_out(_explorer, card.type.act(false), card.type.color, event)
	if not card.type.statuses.is_empty():
		_lost_poses[event.target_id] = &"scared"
		await _animals[event.target_id].act(&"flinch")


## La carta que alcanza a todos: en el momento justo reculan a la vez, menos los que no le tienen miedo a nada.
func _show_to_all(event: CardPlayedEvent) -> void:
	var card := event.card.type
	var act := card.act(false)
	_act_out(_explorer, act, card.color, event)
	await _wait(_explorer.time_to_hit(act))
	var encounter := EncountersModule.get_encounter.handle()
	if encounter != null and not card.statuses.is_empty():
		for foe in encounter.foes:
			if not foe.type.fearless and _animals.has(foe.id):
				_lost_poses[foe.id] = &"scared"
				_animals[foe.id].act(&"flinch")
	await _settle()


## La carta contra el gesto indicado. Si lastima a uno, se mueven a la vez: el golpe llega en el mismo instante.
func _show_counter(event: CardPlayedEvent) -> void:
	var card := event.card.type
	var target_id := event.target_id
	await _settle()
	var act := card.act(true)
	_explorer.holding = card.held
	if not event.was_worn:
		_explorer.blunt.erase(card.held)
	if target_id == 0:
		await _act_out(_explorer, act, card.color, event)
	else:
		var animal := _animals[target_id]
		_explorer.rival = animal
		animal.rival = _explorer
		animal.is_awaited = _explorer.holds_with(act)
		_lost_poses[target_id] = &"stunned" if card.statuses.is_empty() else &"scared"
		_was_countered = true
		var reaction := StringName(_gestures[target_id] + FighterView.COUNTERED)
		var ahead := _explorer.time_to_hit(act) - animal.time_to_hit(reaction)
		if ahead > 0:
			_act_out(_explorer, act, card.color, event)
			await _wait(ahead)
			await animal.act(reaction)
		else:
			animal.act(reaction)
			await _wait(-ahead)
			await _act_out(_explorer, act, card.color, event)
	_celebrate(CardText.gains(card)[0])
	# Recién descubierta, se lee entera una vez; después queda escrita en la carta
	if _learned == card:
		_learned = null
		_say("%s. %s." % [card.display_name, CardText.rule(card)])
		await _wait(LEARNING_TIME)
	# Si además lastima, el paso siguiente ya da tiempo a leer
	elif card.damage + card.counter_damage == 0:
		await _wait(READING_TIME + 0.4)


## Lo que se logró, grande y con un destello: "¡Doble daño!".
func _celebrate(gain: String) -> void:
	_flash_in(Color("fff7cc"))
	_shake(12)
	_achievement.text = "¡%s!" % (gain[0].to_upper() + gain.substr(1))
	_achievement.show()
	_achievement.modulate.a = 1
	_achievement.scale = Vector2.ONE * 0.4
	var tween := _achievement.create_tween()
	tween.tween_property(_achievement, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_interval(0.8)
	tween.tween_property(_achievement, "modulate:a", 0.0, 0.25)
	tween.tween_callback(_achievement.hide)


func _flash_in(color: Color) -> void:
	_flash.color = Color(color, 0.6)
	_flash.create_tween().tween_property(_flash, "color:a", 0.0, 0.35)


func _show_hurt(event: ActorHurtEvent, health: int) -> void:
	var is_animal := event.actor_id != _explorer_id
	var is_ally := event.actor_id == _ally_id
	var fighter := _fighter(event.actor_id)
	if is_ally or not is_animal:
		await _lead(event.actor_id if is_ally else 0)
	else:
		await _step_up(event.actor_id)
	if event.is_poison:
		_say(("El veneno le hace %d." if is_animal else "El veneno te hace %d.") % event.amount)
	(_panels[event.actor_id].box if is_animal else _explorer_box).show_health(health)
	shown.emit(event, 0.0)
	_pop("-%d" % event.amount, fighter, poison.color if event.is_poison else HURT)
	if not event.is_poison:
		_shake(event.amount)
	if health <= 0:
		await fighter.act_last(poison.color if event.is_poison else Color.WHITE)
	elif is_animal and not is_ally and _was_countered:
		await fighter.settle()
	else:
		await fighter.act(&"hurt", poison.color if event.is_poison else Color.WHITE)
	await _wait(READING_TIME)


func _show_status(event: StatusLeftEvent) -> void:
	_pop("¡%s!" % event.type.display_name, _fighter(event.actor_id), event.type.color)
	await _wait(READING_TIME)


func _show_resisted(event: StatusResistedEvent) -> void:
	_pop("No le da miedo", _fighter(event.actor_id), Color.WHITE)
	await _wait(READING_TIME)


func _show_healed(event: ActorHealedEvent, health: int) -> void:
	(_explorer_box if event.actor_id == _explorer_id else _panels[event.actor_id].box).show_health(health)
	_pop("+%d" % event.amount, _fighter(event.actor_id), HEALED)
	await _wait(READING_TIME)


func _show_infection(event: InfectionSpreadEvent, health: int, maximum: int) -> void:
	_hand.close()
	_say("Las raíces crecen, y ahora las manejás vos.")
	_flash_in(INFECTION)
	_shake(10)
	_infection = event.level
	_explorer.show_infection(_infection)
	_explorer_box.show_maximum(maximum)
	_explorer_box.show_health(health)
	_pop("-%d para siempre" % event.health_cost, _explorer, INFECTION)
	await _explorer.act(&"hurt", INFECTION)
	await _wait(READING_TIME)
	await _show_voice(PlantVoice.whisper(_infection))
	_show_turn()


## La voz: todo se oscurece y se frena mientras habla.
func _show_voice(words: String) -> void:
	await _settle()
	_voice.text = words
	_veil.show()
	_veil.modulate.a = 0
	var tween := _veil.create_tween()
	tween.tween_property(_veil, "modulate:a", 1.0, 0.4)
	tween.tween_interval(1.2 + words.length() * 0.035)
	tween.tween_property(_veil, "modulate:a", 0.0, 0.4)
	await tween.finished
	_veil.hide()


func _fighter(actor_id: int) -> FighterView:
	if actor_id == _explorer_id:
		return _explorer
	return _ally if actor_id == _ally_id else _animals[actor_id]


func _show_animal_act(event: AnimalActedEvent) -> void:
	var animal := _fighter(event.animal_id)
	_hand.close()
	if event.animal_id == _ally_id:
		await _lead(_ally_id)
		await _step_up(event.target_id)
	else:
		var is_at_ally := event.target_id != 0 and event.target_id == _ally_id
		await _lead(_ally_id if is_at_ally else 0)
		await _step_up(event.animal_id, 0 if is_at_ally else event.target_id)
	_was_countered = false
	await animal.settle()
	animal.rival = _explorer if event.target_id == 0 else _fighter(event.target_id)
	if event.lost_move:
		shown.emit(event, 0.0)
		_say("No llega a atacar.")
		await animal.act(&"flinch")
		await _wait(READING_TIME)
		return
	_say("¡%s!" % event.move.display_name)
	await _act_out(animal, event.move.animation, Color.WHITE, event)
	if event.move.damage > 0 and event.damage == 0 and event.target_id in [0, _ally_id]:
		_say("¡Lo frenaste!")
		_pop("Frenado", _explorer if event.target_id == 0 else _ally, Color.WHITE)
		if event.target_id == 0:
			await _explorer.act(&"parry")
		await _wait(READING_TIME)


func _show_fall(event: AnimalFellEvent) -> void:
	var animal := _animals[event.animal_id]
	_hand.close()
	_panels[event.animal_id].box.show_statuses({})
	await _step_up(event.animal_id)
	var who := event.type.display_name.to_lower()
	if event.by == null:
		_say("Venciste al %s. Conseguiste %s." % [who, _loot(event.type)])
	else:
		_say("El %s venció al %s. Te quedás con %s." % [event.by.display_name.to_lower(), who, _loot(event.type)])
	await animal.leave(&"fall")
	await _wait(READING_TIME)
	if _animals.size() == 1:
		return
	_animals.erase(event.animal_id)
	_panels[event.animal_id].queue_free()
	_panels.erase(event.animal_id)
	var tween := animal.create_tween()
	tween.tween_property(animal, "modulate:a", 0.0, 0.3)
	tween.tween_callback(animal.queue_free)


func _show_ally_fall() -> void:
	_hand.close()
	_panels[_ally_id].box.show_statuses({})
	_say("El %s cayó peleando a tu lado." % _ally_name)
	await _ally.leave(&"fall")
	await _wait(READING_TIME)
	_panels[_ally_id].queue_free()
	_panels.erase(_ally_id)
	var fallen := _ally
	await _lead(0)
	_ally = null
	_ally_id = 0
	var tween := fallen.create_tween()
	tween.tween_property(fallen, "modulate:a", 0.0, 0.3)
	tween.tween_callback(fallen.queue_free)


func _show_ending(event: EncounterEndedEvent) -> void:
	shown.emit(event, 0.0)
	_hand.close()
	_explorer_box.show_statuses({})
	match event.result:
		EncounterResult.Kind.WON:
			await _show_reward()
		EncounterResult.Kind.FLED:
			await _lead(0)
			if _ally != null:
				_say("Escapaste. El %s se quedó peleando solo." % _ally_name)
			else:
				_say("Escapaste. Ellos siguen peleando." if event.are_rivals else "Escapaste. Por un rato no te van a buscar.")
			await _explorer.leave(&"run_away")
		EncounterResult.Kind.LOST:
			_say("Caíste. Despertás a la mañana siguiente, sin la mitad de lo que llevabas.")
			await _explorer.leave(&"fall")
	_continue.show()


## Elegir una de las cartas ganadas, o seguir sin ninguna.
func _show_reward() -> void:
	var cards := EncountersModule.get_reward.handle()
	if cards.is_empty():
		return
	await _wait(READING_TIME)
	_reward.offer(cards, _explorer_id)
	var chosen: CardType = await _reward.closed
	if chosen != null:
		EncountersModule.take_reward.handle(chosen)
		_say("%s ya está en tu mazo." % chosen.display_name)


func _let_choose(encounter: EncounterData) -> void:
	_message.hide()
	_step_up(0)
	_lead(0)
	if encounter.ally != null:
		_let_see_ally(encounter)
	for foe in encounter.foes:
		var panel := _panels[foe.id]
		var warning := ThreatText.at_a_glance(encounter, foe, _health(_explorer_id))
		panel.box.show_note(warning if warning != "" else ThreatText.against(encounter, foe),
				Ink.RED if warning != "" or foe.target_id == 0 else Ink.FAINT)
		panel.box.show_statuses(_describe(foe.statuses, StatusText.on_animal))
		_gestures[foe.id] = foe.next_move.animation
		_animals[foe.id].take_pose(
			_lost_poses[foe.id] if foe.lost_move else StringName(foe.next_move.animation + FighterView.READY))
	_explorer.take_pose(&"guarding" if encounter.block > 0 else &"idle")
	_explorer_box.show_note(ThreatText.over_explorer(encounter, _health(_explorer_id)))
	_explorer_box.show_statuses(_describe(encounter.statuses, StatusText.on_explorer))
	_plays.text = "Ya jugaste tus cartas"
	if encounter.plays_left > 0:
		_plays.text = "Podés jugar %d %s" % [encounter.plays_left, "carta" if encounter.plays_left == 1 else "cartas"]
	_listen.disabled = not InfectionModule.can_listen.handle(_explorer_id, gift)
	_listen.visible = InfectionModule.has_spoken.handle(_explorer_id)
	_listen.text = "«%s»" % PlantVoice.offer(_infection)
	if _infection < InfectionRepository.MAXIMUM:
		_listen.text += "\nTe da la carta %s\n-%d de vida, para siempre" % [gift.display_name, InfectionRepository.HEALTH_COST]
	_actions.show()
	_set_swapping(false)


func _let_see_ally(encounter: EncounterData) -> void:
	var ally := encounter.ally
	var panel := _panels[ally.id]
	var against := ThreatText.against(encounter, ally)
	panel.box.show_note("Perdió su oportunidad" if ally.lost_move and against == "" else against, Ink.FAINT)
	panel.box.show_statuses(_describe(ally.statuses, StatusText.on_animal))
	_ally.take_pose(&"scared" if ally.lost_move else StringName(ally.next_move.animation + FighterView.READY))


func _set_swapping(is_swapping: bool) -> void:
	var encounter := EncountersModule.get_encounter.handle()
	_is_swapping = is_swapping
	_picking = null
	_set_choosable([])
	_swap.disabled = not encounter.can_swap()
	_swap.text = "Elegí cuál dejar" if is_swapping else "Cambiar una carta"
	_hand.open(func(card: CardData) -> bool: return is_swapping or encounter.can_play(card))


func _describe(statuses: StatusSet, describe: Callable) -> Dictionary[StatusType, String]:
	var lines: Dictionary[StatusType, String] = {}
	for type in statuses.types():
		lines[type] = describe.call(type, statuses.amount_of(type))
	return lines


func _loot(type: AnimalType) -> String:
	var parts: Array[String] = []
	for resource in type.loot:
		parts.append("%d %s" % [type.loot[resource], resource.display_name.to_lower()])
	return " y ".join(parts)


func _health(actor_id: int) -> int:
	return HealthModule.get_health.handle(actor_id)


func _say(text: String) -> void:
	_message_label.text = text
	_message.show()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


## Un número que salta de quien lo recibió.
func _pop(text: String, fighter: FighterView, color: Color) -> void:
	var label := Ink.write(text, &"Number", color)
	label.z_index = 10
	add_child(label)
	label.position = fighter.body_position() - global_position + Vector2(-label.get_minimum_size().x / 2, -230)
	label.position.y = maxf(label.position.y, 60)   # que no se salga por arriba
	var tween := label.create_tween()
	tween.tween_property(label, "position:y", label.position.y - 46, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_interval(0.4)
	tween.tween_property(label, "modulate:a", 0.0, 0.25)
	tween.tween_callback(label.queue_free)


# Cuanto más duele, más tiembla
func _shake(damage: int) -> void:
	var home := _scenery.position
	var tween := _scenery.create_tween()
	for i in 5:
		var push := Vector2(damage * (1 if i % 2 == 0 else -1), damage * 0.4) * (1 - i / 5.0)
		tween.tween_property(_scenery, "position", home + push, 0.04)
	tween.tween_property(_scenery, "position", home, 0.04)
