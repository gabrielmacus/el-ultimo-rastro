class_name CampView
extends Control
## La tecla de acampar entra al campamento si está cerca; si no, mantenerla lo arma ahí. Adentro el juego queda en pausa y
## se elige qué fabricar o arreglar, y si descansar o dormir.

const NOTICE_SECONDS := 2.0
const PITCH_SECONDS := 2.0
const GESTURE := &"pick_up"   # armarlo y prender el fuego: agachado, con las manos en el piso
const GESTURE_SECONDS := 1.0
const STILL := 0.3   # metros: alejarse más que esto cancela el armado

@export var explorer: PlayerView
@export var type: CampType
## Lo que se ofrece, en este orden.
@export var recipes: Array[RecipeType] = []

var _pitched := 0.0   # segundos que se lleva armando
var _is_pitching := false
var _pitching_at: Vector2

@onready var _panel: PanelContainer = $Panel
@onready var _title: Label = $Panel/Rows/Title
@onready var _options: VBoxContainer = $Panel/Rows/Options
@onready var _fire: Button = $Panel/Rows/Fire
@onready var _rest: Button = $Panel/Rows/Rest
@onready var _sleep: Button = $Panel/Rows/Sleep
@onready var _leave: Button = $Panel/Rows/Leave
@onready var _notice: Label = $Notice
@onready var _pitching: Label = $Pitching
@onready var _bar: ProgressBar = $Pitching/Bar


func _ready() -> void:
	_panel.hide()
	_notice.hide()
	_pitching.hide()
	_pitching.text = "Armando el campamento  (%s)" % GameTime.duration(type.pitch_minutes)
	_bar.max_value = PITCH_SECONDS
	for button: Button in [_fire, _rest, _sleep, _leave] as Array[Button]:
		TouchControls.fit(button)
	if TouchControls.is_used():
		_leave.get_parent().add_theme_constant_override("separation", 6)
	_leave.text = "Salir" + TouchControls.key("  [C]")
	_fire.pressed.connect(func() -> void:
		CampModule.light_fire.handle()
		_crouch_once()
		_refresh())
	_rest.pressed.connect(func() -> void:
		CampModule.rest.handle()
		_refresh())
	_sleep.pressed.connect(func() -> void: CampModule.sleep.handle())
	_leave.pressed.connect(func() -> void: CampModule.leave_camp.handle())
	EventBus.subscribe(CampEnteredEvent, _on_entered)
	EventBus.subscribe(CampLeftEvent, _on_left)


func _exit_tree() -> void:
	get_tree().paused = false
	EventBus.unsubscribe(CampEnteredEvent, _on_entered)
	EventBus.unsubscribe(CampLeftEvent, _on_left)


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("camp"):
		return
	if CampModule.is_camping.handle():
		CampModule.leave_camp.handle()
		return
	# En pausa sin estar acampando: hay un encuentro
	if get_tree().paused:
		return
	var position_now := _where()
	if CampModule.is_near_camp.handle(position_now):
		CampModule.enter_camp.handle(position_now)
	elif CampModule.can_pitch.handle(explorer.explorer_id, position_now):
		_is_pitching = true
		_pitched = 0
		_pitching_at = position_now
	else:
		_show_notice()


# Soltar la tecla o alejarse cancela, sin gastar nada
func _process(delta: float) -> void:
	if _is_pitching:
		_is_pitching = not get_tree().paused and Input.is_action_pressed("camp") \
			and _where().distance_to(_pitching_at) <= STILL
		_pitched += delta
		explorer.work_ahead(GESTURE, fmod(_pitched / GESTURE_SECONDS, 1))
		if not _is_pitching or _pitched >= PITCH_SECONDS:
			explorer.stop_working()
	if _is_pitching and _pitched >= PITCH_SECONDS:
		_is_pitching = false
		CampModule.pitch_camp.handle(explorer.explorer_id, _pitching_at, type)
	_pitching.visible = _is_pitching
	_bar.value = _pitched


func _crouch_once() -> void:
	var tween := create_tween()
	tween.tween_method(_crouch, 0.0, 1.0, GESTURE_SECONDS)
	tween.tween_callback(explorer.stop_working)


func _crouch(progress: float) -> void:
	explorer.work_ahead(GESTURE, progress)


func _where() -> Vector2:
	return IsoProjection.to_world(explorer.global_position)


func _on_entered(_event: CampEnteredEvent) -> void:
	get_tree().paused = true
	_refresh()
	_panel.show()


func _on_left(_event: CampLeftEvent) -> void:
	get_tree().paused = false
	_panel.hide()


func _refresh() -> void:
	var camp := CampModule.get_camp.handle()
	_title.text = "Campamento" if camp.has_fire else "Campamento sin fuego"
	_fire.visible = not camp.has_fire
	_fire.disabled = not GatheringModule.has_resources.handle(camp.type.fire_cost)
	_fire.text = "Encender fogata hasta el amanecer  (%s)" % _list(camp.type.fire_cost)
	_rest.text = "%s  (+%d energía)" % ["Vendarte la pierna y descansar 1 hora" if ActorsModule.get_condition.is_lame(explorer.explorer_id) \
		else "Descansar 1 hora", camp.energy_from_resting()]
	_sleep.disabled = not CampModule.can_sleep.handle()
	_sleep.text = "Dormir: recién cuando atardece" if _sleep.disabled \
		else "Dormir hasta mañana  (+%d energía)" % camp.energy_from_sleeping()
	_show_options()


func _show_options() -> void:
	for option in _options.get_children():
		_options.remove_child(option)
		option.queue_free()
	_show_repairs(true)
	_show_meals()
	_show_brews()
	for recipe in recipes:
		_add_option(
			"%s: %s  (%s)" % [
				recipe.card.display_name, CardText.effect(recipe.card).to_lower().replace("\n", ", "),
				_list(recipe.ingredients)],
			CardText.under(recipe.card, CardsModule.knows_rule.handle(explorer.explorer_id, recipe.card)),
			GatheringModule.has_resources.handle(recipe.ingredients),
			CardsModule.craft_card.handle.bind(explorer.explorer_id, recipe))
	_show_repairs(false)


# Solo lo que lleva: sin nada para cocinar no hay renglón
func _show_meals() -> void:
	for item in CampModule.get_camp.handle().type.cooks:
		if not GatheringModule.has_resources.handle({item: 1}):
			continue
		_add_option(
			"Cocinar %s y comer: +%d vida, +%d energía  (%s)" % [
				item.display_name.to_lower(), item.health_when_cooked, item.energy_when_used,
				"1 " + item.display_name.to_lower() if CampModule.get_camp.handle().has_fire else "hace falta el fuego"],
			"",
			CampModule.cook.can(item),
			CampModule.cook.handle.bind(explorer.explorer_id, item))


# Solo lo que sabe preparar
func _show_brews() -> void:
	for brew in CampModule.get_camp.handle().type.brews:
		if LoreModule.knows.handle(explorer.explorer_id, brew.lore):
			_add_option(
				"Preparar %s  (%s)" % [brew.gives.display_name.to_lower(), _list(brew.ingredients)],
				"" if CampModule.get_camp.handle().has_fire else "Hace falta el fuego",
				CampModule.brew.can(explorer.explorer_id, brew),
				CampModule.brew.handle.bind(explorer.explorer_id, brew))


# Una por objeto, aunque dé varias cartas. Lo que hace falta arreglar va primero que nada
func _show_repairs(is_needed: bool) -> void:
	var seen: Array[WearData] = []
	for card in CardsModule.get_cards.handle(explorer.explorer_id):
		if card.type.repair_cost.is_empty() or card.wear in seen:
			continue
		seen.append(card.wear)
		if card.needs_repair() != is_needed:
			continue
		_add_option(
			"%s %s: %d de %d usos  (%s)" % [
				card.type.repair_name, card.type.display_name.to_lower(), card.uses_left, card.type.uses,
				_list(card.type.repair_cost)],
			"",
			CardsModule.can_repair.handle(card),
			CardsModule.repair_card.handle.bind(explorer.explorer_id, card))


func _add_option(text: String, hint: String, is_available: bool, action: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.tooltip_text = hint
	button.disabled = not is_available
	button.pressed.connect(func() -> void:
		action.call()
		_refresh())
	TouchControls.fit(button)
	_options.add_child(button)


func _list(ingredients: Dictionary[ResourceType, int]) -> String:
	var parts: Array[String] = []
	for resource in ingredients:
		parts.append("%d %s" % [ingredients[resource], resource.display_name.to_lower()])
	return " + ".join(parts)


func _show_notice() -> void:
	_notice.show()
	await get_tree().create_timer(NOTICE_SECONDS).timeout
	_notice.hide()
